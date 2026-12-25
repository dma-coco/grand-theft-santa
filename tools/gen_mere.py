"""Extrait la Mere Noel qui marche de images bin/SPRITE_MERE_MARCHE_ZA_O0_L0_40x200.bin -> datas/mere.s + mere.bin

Les figures vont dans datas/mere.bin, compresse a part (datas/mere_data.s) et decompresse dans la copie de
l'image quand la Mere Noel bouge
(voir tools/gen_santa.py : lancer gen_santa.py avant). datas/mere.s ne garde que les tables.

La planche (ecran HIRES complet) contient en haut les figures en robe longue :
  MARCHE 1, 2, 3 (colonnes 0-6, 7-12, 13-19, lignes 3 a 83), tournees vers la droite.
On les retourne en miroir pour qu'elle marche vers la gauche :
  - un octet de pixels : on inverse l'ordre de ses 6 pixels (le bit 7, inversion video, est garde) ;
  - un attribut : il doit maintenant donner, pour les cases a sa droite, la couleur qu'avaient
    les cases a sa gauche dans la planche. Entre deux attributs la couleur est constante, et un
    attribut ne change qu'une chose (encre ou papier) : on le remplace par l'attribut qui remet
    la valeur d'avant.
Chaque ligne est encadree comme pour le Pere Noel : a gauche 2 octets qui posent l'encre et le
papier du debut de ligne (ou $40, transparent), a droite 2 octets qui remettent blanc sur noir.

Usage : python tools/gen_mere.py [--preview apercu.png]
"""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from hires2png import render  # noqa: E402
import memoire  # noqa: E402

ROOT = os.path.join(os.path.dirname(__file__), "..")
SRC = os.path.join(ROOT, "images bin", "SPRITE_MERE_MARCHE_ZA_O0_L0_40x200.bin")
DST = os.path.join(ROOT, "datas", "mere.s")
BIN = os.path.join(ROOT, "datas", "mere.bin")
ACTORS_BUF = memoire.IMAGE_BUF
ACTORS_END = memoire.MERE_SAVE   # (la fin de la copie recoit la sauvegarde de la Mere Noel)

TOP, BOTTOM = 3, 83
HEIGHT = BOTTOM - TOP + 1
FRAMES = [
    ("WALK1", 0, 6),
    ("WALK2", 7, 12),
    ("WALK3", 13, 19),
]


def is_attr(b):
    return not b & 0x40


def apply(state, b):
    ink, paper = state
    if is_attr(b):
        if (b & 0x18) == 0x00:
            ink = b & 7
        elif (b & 0x18) == 0x10:
            paper = b & 7
    return ink, paper


def show(b, state):
    """Couleurs des 6 pixels d'un octet de pixels, avec l'encre et le papier donnes."""
    ink, paper = state
    if b & 0x80:
        ink, paper = 7 - ink, 7 - paper
    return tuple(ink if b & (0x20 >> i) else paper for i in range(6))


def mirror_bits(b):
    r = 0
    for i in range(6):
        if b & (1 << i):
            r |= 0x20 >> i
    return (b & 0xC0) | r


def extract(data, first, last):
    rows = []
    for y in range(TOP, BOTTOM + 1):
        line = data[y * 40:y * 40 + 40]
        state = (7, 0)
        for c in range(first):
            state = apply(state, line[c])
        start = state
        # les attributs apres le dernier octet de pixels appartiennent a la figure suivante : ignores
        last_px = max([c for c in range(first, last + 1) if not is_attr(line[c]) and line[c] & 0xBF != 0x00],
                      default=first - 1)
        cells = []                       # (octet, etat avant, etat apres)
        for c in range(first, last + 1):
            b = line[c] if c <= last_px else 0x40
            after = apply(state, b)
            cells.append((b, state, after))
            state = after
        end = state

        out = []
        for b, before, after in reversed(cells):
            if not is_attr(b):
                out.append(mirror_bits(b))
            elif (b & 0x18) == 0x00:     # encre : on remet celle d'avant
                out.append((b & 0x80) | before[0])
            elif (b & 0x18) == 0x10:     # papier
                out.append((b & 0x80) | 0x10 | before[1])
            else:                        # autre attribut (jeu de caracteres...) : garde tel quel
                out.append(b)

        # debut de la ligne miroir = fin de la ligne d'origine ; on ne pose l'encre / le papier que s'ils
        # changent l'affichage des cases jusqu'au premier attribut (ex. octets inverses, noirs de toute facon)
        # Les attributs sont poses juste avant la premiere case qui en a besoin, a la place de cases
        # noires (comme dans la planche ou la case d'attribut colle au dessin), sinon en tete de ligne.
        paper_inv = 0                    # bit d'inversion du dernier attribut papier de la planche
        for c in range(0, last_px + 1):
            if is_attr(line[c]) and (line[c] & 0x18) == 0x10:
                paper_inv = line[c] & 0x80
        run = []
        for b in out:
            if is_attr(b):
                break
            run.append(b)
        j = len(run)                     # premiere case dont l'affichage depend de l'etat de depart
        for i, b in enumerate(run):
            if set(show(b, end)) == {0}:
                out[i] = 0x40            # case noire de toute facon : vide (transparente)
            elif show(b, end) != show(b, (7, 0)):
                j = i
                break
        run = out[:len(run)]
        ink, paper = end
        need = []
        if j < len(run) and any(show(b, (ink, 0)) != show(b, end) for b in run[j:]):
            need.append((0x10 | paper | paper_inv) if paper != 0 else 0x10)
        if j < len(run) and any(show(b, (7, paper)) != show(b, end) for b in run[j:]):
            need.insert(0, ink)
        black = all(set(show(b, end)) == {0} or b == 0x40 for b in run[max(0, j - len(need)):j])
        if need and j >= len(need) and black:
            out[j - len(need):j] = need
            prefix = [0x40, 0x40]
        elif need:
            prefix = [ink if ink != 7 else 0x40, (0x10 | paper | paper_inv) if paper != 0 else 0x40]
        else:
            prefix = [0x40, 0x40]
        row = prefix + out
        ink, paper = start               # fin de la ligne miroir = debut d'origine
        row += [0x10 if paper != 0 else 0x40, 0x07 if ink != 7 else 0x40]
        rows.append(row)
    return rows


def first_pixel_col(rows):
    return min(i for r in rows for i, v in enumerate(r) if v & 0x40 and v & 0x3F)


def write_s(frames):
    out = ["; Fichier genere par tools/gen_mere.py depuis images bin/SPRITE_MERE_MARCHE_ZA_O0_L0_40x200.bin",
           "; Figures retournees en miroir (elle marche vers la gauche). Ne pas modifier a la main.",
           "\t.text",
           "#define MERE_HEIGHT %d" % HEIGHT,
           "#define MERE_MAX_WIDTH %d" % max(len(f[0]) for f in frames), ""]
    base = ACTORS_BUF
    blob, addr = bytearray(), []
    for rows in frames:
        addr.append(base + len(blob))
        for r in rows:
            blob += bytes(r)
    if base + len(blob) > ACTORS_END:
        raise SystemExit("gen_mere : Pere + Mere Noel depassent la copie de l'image ($%04X > $%04X)"
                         % (base + len(blob), ACTORS_END))
    open(BIN, "wb").write(blob)
    out.append("; figures : dans datas/mere.bin (%d octets), decompresse en $%04X" % (len(blob), base))
    out.append("MereWidth\n\t.byt " + ",".join(str(len(f[0])) for f in frames))
    out.append("MereDataLo\n\t.byt " + ",".join("<$%04X" % a for a in addr))
    out.append("MereDataHi\n\t.byt " + ",".join(">$%04X" % a for a in addr))
    with open(DST, "w", newline="\n") as f:
        f.write("\n".join(out) + "\n")


def preview(frames, path):
    from PIL import Image
    screen = bytearray([0x40] * 8000)
    for y in range(200):
        screen[y * 40] = 7
    for k, rows in enumerate(frames):
        for dy, r in enumerate(rows):
            for i, v in enumerate(r):
                if v != 0x40:
                    screen[(2 + dy) * 40 + 1 + 13 * k + i] = v
    render(bytes(screen)).crop((0, 0, 240, 90)).resize((960, 360), Image.NEAREST).save(path)


def main():
    data = open(SRC, "rb").read()
    frames = [extract(data, a, b) for _, a, b in FRAMES]
    write_s(frames)
    print("datas/mere.s : %s" % ", ".join("%s %dx%d (pixels des la colonne %d)" % (n, len(f[0]), len(f), first_pixel_col(f))
                                         for (n, _, _), f in zip(FRAMES, frames)))
    if "--preview" in sys.argv:
        preview(frames, sys.argv[sys.argv.index("--preview") + 1])


if __name__ == "__main__":
    main()
