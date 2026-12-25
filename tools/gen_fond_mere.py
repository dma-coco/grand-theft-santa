"""Prepare le fond de la Mere Noel pour le coucher de soleil -> datas/fond_mere.bin

Pendant coucher_soleil (engine.s, r_sun), une ligne sur deux change de couleurs : le jaune (soleil)
et le magenta (ciel) deviennent rouges, le cyan (eau) devient bleu. Le moteur ne change que les
attributs, un par un, sans regarder les pixels : la couleur d'un attribut est lue telle quelle, ou
inversee (7 - couleur) si son bit 7 est a 1, puis remplacee d'apres SUNSET.

Mais une image quelconque ne s'y prete pas : une meme encre peut servir a l'eau en video normale et a
la robe en video inverse. Cet outil reecrit donc les octets des lignes concernees : l'image affichee
reste EXACTEMENT la meme (verifie), mais apres le coucher de soleil chaque pixel a la couleur voulue,
ou la plus proche possible. Le fichier de "images bin" n'est pas modifie.

Methode, ligne par ligne : programmation dynamique de gauche a droite. L'etat est (encre, papier)
avant et (encre, papier) apres le coucher de soleil ; pour chaque case on essaie tous les octets
qui affichent la bonne chose avant, et on garde le chemin qui a le moins de pixels faux apres, puis
le moins d'octets differents de l'image d'origine (pour la compression).

L'outil prepare aussi la fumee de la cigarette (commande fumee) -> datas/fumee_data.s. La 2e figure est
prise dans une copie retouchee de l'image complete (images bin/..._SPRITE.bin) : seuls les pixels du
cadre SMOKE_COLS x SMOKE_LINES comptent, les autres differences sont ignorees. On ne garde que l'EOR entre
les deux figures : le meme EOR passe de l'une a l'autre, quelle que soit la couleur du ciel. Le resultat
est verifie, avant et apres le coucher de soleil.

Usage : python tools/gen_fond_mere.py [--preview apercu.png]
"""
import itertools
import os
import sys
from multiprocessing import Pool

sys.path.insert(0, os.path.dirname(__file__))

ROOT = os.path.join(os.path.dirname(__file__), "..")
SRC = os.path.join(ROOT, "images bin", "FOND_MERE_ZA_O0_L0_40x200.bin")
DST = os.path.join(ROOT, "datas", "fond_mere.bin")
SUN_S = os.path.join(ROOT, "datas", "soleil_data.s")
SUN_FIXES = 21                   # corrections au plus (main.s : 3 octets chacune, en $97C0-$97FE)
FIX = 100                        # cout d'une correction (un pixel faux : 60 ou WRONG)
FIXES = {}                       # ligne -> [(colonne, valeur)]
SMOKE = os.path.join(ROOT, "images bin", "FOND_MERE_ZA_O0_L0_40X200_SPRITE.bin")
SMOKE_S = os.path.join(ROOT, "datas", "fumee_data.s")
SMOKE_COLS, SMOKE_LINES = (9, 10, 11), range(26, 60)     # cadre de la fumee dans l'image
SKY = 5                          # le ciel : magenta
SUNSET = {3: 1, 5: 1, 6: 4}      # couleur affichee avant -> apres (la meme regle que r_sun)
LINES = range(1, 182, 2)         # lignes traitees par coucher_soleil 153 7 181 : impaires, de 1 a 181
# couts : pixel d'une autre couleur (robe jaune...), pixel reste comme avant (moins visible), octet
# different de l'image d'origine, octet different de celui du dessus (la compression y gagne)
WRONG, KEPT, CHANGED, ABOVE, BEAM = 200, 40, 150, 10, 400


def sunset(b):
    """L'octet b apres le coucher de soleil (r_sun)."""
    if b & 0x40 or b & 0x08:
        return b
    m = 7 if b & 0x80 else 0
    c = (b & 7) ^ m
    return b & 0xF8 | SUNSET[c] ^ m if c in SUNSET else b


def step(b, ink, paper):
    """(encre, papier) apres l'octet b, et les 6 couleurs qu'il affiche."""
    m = 7 if b & 0x80 else 0
    if b & 0x40:
        return ink, paper, tuple((ink if b & 0x20 >> i else paper) ^ m for i in range(6))
    if b & 0x18 == 0:
        ink = b & 7
    elif b & 0x18 == 0x10:
        paper = b & 7
    return ink, paper, (paper ^ m,) * 6


def show(row):
    ink, paper, out = 7, 0, []
    for b in row:
        ink, paper, cell = step(b, ink, paper)
        out.append(cell)
    return out


def recode(row, above):
    before = show(row)
    states = {(7, 0, 7, 0): (0, ())}
    for x, cell in enumerate(before):
        want = [SUNSET.get(c, c) for c in cell]
        flat = len(set(cell)) == 1
        new = {}
        for (i0, p0, i1, p1), (cost, done) in states.items():
            options = {row[x]}
            for m, inv in ((0, 0), (7, 0x80)):
                options.add(inv | 0x40 | sum(0x20 >> i for i, c in enumerate(cell) if c != p0 ^ m))
                if flat:
                    options.add(inv | 0x7F)
                    options.add(inv | 0x10 | cell[0] ^ m)
                    if cell[0] == p0 ^ m:
                        options.update(inv | c for c in range(8))
            for b in options:
                a = step(b, i0, p0)
                if a[2] != cell:
                    continue
                z = step(sunset(b), i1, p1)
                c = cost + (CHANGED if b != row[x] else 0) + (ABOVE if b != above[x] else 0)
                c += sum(KEPT if u == o else WRONG for u, v, o in zip(z[2], want, cell) if u != v)
                key = (a[0], a[1], z[0], z[1])
                if key not in new or c < new[key][0]:
                    new[key] = (c, done + (b,))
        states = dict(sorted(new.items(), key=lambda t: t[1][0])[:BEAM])
    return bytes(min(states.values())[1])


def encodings(cell, ink, paper):
    """Les octets qui affichent cell avec cette encre et ce papier (les pixels, ou un attribut)."""
    out, flat = set(), len(set(cell)) == 1
    for m, inv in ((0, 0), (7, 0x80)):
        out.add(inv | 0x40 | sum(0x20 >> i for i, c in enumerate(cell) if c != paper ^ m))
        if flat:
            out.add(inv | 0x7F)
            out.add(inv | 0x10 | cell[0] ^ m)
            if cell[0] == paper ^ m:
                out.update(inv | c for c in range(8))
    return out


def recode_fixed(row, above):
    """Comme recode, pour une ligne ou la regle seule laisse des pixels faux : quelques octets peuvent
    recevoir une valeur imposee apres la regle. Renvoie (ligne, [(colonne, valeur)])."""
    states = {(7, 0, 7, 0): (0, (), ())}
    for x, cell in enumerate(show(row)):
        want = tuple(SUNSET.get(c, c) for c in cell)
        new = {}
        for (i0, p0, i1, p1), (cost, done, fixes) in states.items():
            after = encodings(want, i1, p1)
            for b in encodings(cell, i0, p0) | {row[x]}:
                a = step(b, i0, p0)
                if a[2] != cell:
                    continue
                rule = sunset(b)
                for b1 in after | {rule}:
                    z = step(b1, i1, p1)
                    c = cost + (15 if b != row[x] else 0) + (1 if b != above[x] else 0)
                    c += FIX if b1 != rule else 0
                    c += sum(60 if u == o else WRONG for u, v, o in zip(z[2], want, cell) if u != v)
                    key = (a[0], a[1], z[0], z[1])
                    if key not in new or c < new[key][0]:
                        new[key] = (c, done + (b,), fixes + (((x, b1),) if b1 != rule else ()))
        states = dict(sorted(new.items(), key=lambda t: t[1][0])[:150])
    _, done, fixes = min(states.values())
    return bytes(done), list(fixes)


def finish(row, fixes):
    """La ligne apres le coucher de soleil : la regle, puis les corrections."""
    out = bytearray(sunset(b) for b in row)
    for x, b in fixes:
        out[x] = b
    return bytes(out)


def errors(row, end):
    """Pixels faux apres le coucher de soleil : (mauvaise couleur, pas change)"""
    trio = [(c, SUNSET.get(c, c), v) for a, b in zip(show(row), show(end)) for c, v in zip(a, b)]
    return sum(v not in (w, c) for c, w, v in trio), sum(v != w and v == c for c, w, v in trio)


def smoke_row(y, row, fig):
    """La ligne y avec la 2e figure (octets), ou None si l'encodage de row ne le permet pas."""
    done = [finish(row, FIXES.get(y, ())) if y in LINES else row, row]
    new = list(row)
    for x in SMOKE_COLS:
        for flip in range(256):
            b = row[x] ^ flip
            if b & row[x] & 0x40 and all(
                    show(d[:x] + bytes([b]) + d[x + 1:])[x]
                    == tuple(show(d)[4][0] if p == SKY else 7 for p in show(fig)[x]) for d in done):
                new[x] = b
                break
        else:
            return None
    return new


def same_display(row, sun):
    """Les variantes de la ligne qui s'affichent pareil (coucher de soleil compris, si sun) : un octet
    change, ou deux attributs d'encre, l'un avant la fumee et l'autre apres."""
    before, after = range(min(SMOKE_COLS)), range(max(SMOKE_COLS) + 1, 40)
    one = ([(x, b)] for x in range(max(SMOKE_COLS), -1, -1) for b in range(256))
    two = ([(u, row[u] & 0x80 | i), (v, row[v] & 0x80 | k)]
           for u in before for i in range(8) for v in after for k in range(8))
    for changes in itertools.chain(one, two):
        alt = bytearray(row)
        for x, b in changes:
            alt[x] = b
        if show(alt) == show(row) and (not sun or show(map(sunset, alt)) == show(map(sunset, row))):
            yield bytes(alt)


def smoke(data):
    """EOR entre la fumee du fond et la 2e figure -> datas/fumee_data.s. Si une ligne de l'image (data,
    deja recodee) ne permet pas de dessiner du blanc a cet endroit, un ou deux octets en sont changes,
    sans changer l'affichage."""
    fig = open(SMOKE, "rb").read()
    delta = {}
    for y in SMOKE_LINES:
        row, want = bytes(data[y * 40:y * 40 + 40]), fig[y * 40:y * 40 + 40]
        new = smoke_row(y, row, want)
        if new is None:
            for alt in same_display(row, y in LINES):
                new = smoke_row(y, alt, want)
                if new:
                    print("  fumee : ligne %d, octets %s recodes (meme affichage)"
                          % (y, [x for x in range(40) if alt[x] != row[x]]))
                    row = alt
                    data[y * 40:y * 40 + 40] = row
                    break
            else:
                raise SystemExit("gen_fond_mere : fumee impossible ligne %d" % y)
        delta[y] = [new[x] ^ row[x] for x in SMOKE_COLS]
    used = [y for y in SMOKE_LINES if any(delta[y])]
    lines = range(used[0], used[-1] + 1)
    if any(delta[y][0] & 0xF8 or delta[y][2] & 0xC7 for y in lines):
        raise SystemExit("gen_fond_mere : la fumee est trop large (3 pixels au plus dans la 1re et la 3e colonne)")
    with open(SMOKE_S, "w", newline="\n") as f:
        f.write("; Fichier genere par tools/gen_fond_mere.py depuis images bin/%s\n" % os.path.basename(SMOKE)
                + "; Fumee : EOR entre les deux figures. Ne pas modifier a la main.\n\t.text\n"
                + "#define SMOKE_TOP %d\n#define SMOKE_COL %d\n#define SMOKE_HEIGHT %d\n"
                % (lines[0], SMOKE_COLS[0], len(lines))
                + "SmokeMid\t\t; colonne du milieu\n\t.byt %s\n" % ",".join("$%02X" % delta[y][1] for y in lines)
                + "SmokeSides\t\t; bits 0-2 : colonne de gauche, bits 3-5 : colonne de droite\n\t.byt %s\n"
                % ",".join("$%02X" % (delta[y][0] | delta[y][2]) for y in lines))
    print("datas/fumee_data.s : fumee, lignes %d a %d" % (lines[0], lines[-1]))


def main():
    data = bytearray(open(SRC, "rb").read())
    changed = 0
    after = bytearray(data)
    total = [0, 0]
    rows = {y: bytes(data[y * 40:y * 40 + 40]) for y in LINES}
    aboves = {y: bytes(data[y * 40 - 40:y * 40]) for y in LINES}
    coded = {y: recode(rows[y], aboves[y]) for y in LINES}
    hard = [y for y in LINES if any(errors(rows[y], finish(coded[y], ())))]
    with Pool(min(6, os.cpu_count() or 1)) as pool:
        for y, (new, fixes) in zip(hard, pool.starmap(recode_fixed, [(rows[y], aboves[y]) for y in hard])):
            coded[y] = new
            if fixes:
                FIXES[y] = fixes
    for y in LINES:
        row, new = rows[y], coded[y]
        if show(new) != show(row):
            raise SystemExit("gen_fond_mere : la ligne %d ne s'affiche plus pareil" % y)
        end = finish(new, FIXES.get(y, ()))
        total = [a + b for a, b in zip(total, errors(row, end))]
        changed += sum(u != v for u, v in zip(row, new))
        data[y * 40:y * 40 + 40] = new
        after[y * 40:y * 40 + 40] = end
    table = [(y, x, b) for y in sorted(FIXES) for x, b in FIXES[y]]
    if len(table) > SUN_FIXES:
        raise SystemExit("gen_fond_mere : %d corrections, %d au plus (augmenter FIX)" % (len(table), SUN_FIXES))
    count = len(table)
    table += [(0, 0, 0)] * (SUN_FIXES - count)       # (la ligne 0 n'est jamais traitee)
    with open(SUN_S, "w", newline="\n") as f:
        f.write("; Fichier genere par tools/gen_fond_mere.py - ne pas modifier a la main.\n"
                "; Corrections du coucher de soleil (SunLine, engine.s), copiees en SUN_FIX au demarrage.\n\t.text\n"
                "SunFixData\n" + "".join("\t.byt %s\t; %s\n" % (",".join(str(t[k]) for t in table), name)
                                        for k, name in enumerate(("lignes", "colonnes", "valeurs"))))
    smoke(data)
    open(DST, "wb").write(data)
    print("datas/fond_mere.bin : meme image, %d octets recodes ; apres le coucher de soleil, %d corrections, "
          "%d pixels de mauvaise couleur, %d inchanges" % (changed, count, total[0], total[1]))
    if "--preview" in sys.argv:
        from hires2png import render
        render(bytes(after)).convert("RGB").resize((960, 800), 0).save(sys.argv[sys.argv.index("--preview") + 1])


if __name__ == "__main__":
    main()
