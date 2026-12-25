"""Extrait les lutins de images bin/SPRITES_LUTINS_ZA_O0_L0_40x200.bin -> datas/lutins.s + lutins.bin

La planche (ecran HIRES complet) a 4 rangees de 9 lutins. On prend la premiere rangee
(lignes 2 a 36) :
  RUN 1 a RUN 6 : les 6 premieres figures (course, tournees vers la droite) ;
  JUMP 1        : la chute des lutins sur decor (lutin_chute) ;
  RUN 1, JUMP 2 et JUMP 3 retournes en miroir (MIRRORED) : debout, en l'air et reception, tournes
                  vers la gauche, pour les lutins sur page noire (ecran 4, face au Pere Noel).
Et des objets : du bas de la planche (lignes 170 a 194), une piece, le 1er et le 3e cadeau ; de
la 2e planche (images bin/SPRITES_LUTINS.bin), le sucre d'orge, un cadeau vert et un cadeau rouge ;
et le traineau de face (images bin/SPRITES_TRAINEAU_FACE_..._15x89.bin), pour une page noire.
Chaque objet garde sa taille ; les lutins ont tous 9 x 35.

Chaque figure est decoupee comme celles du Pere Noel (tools/gen_santa.py), mais au plus juste : 2 octets a gauche qui
posent l'encre et le papier de la planche a cet endroit, 2 octets a droite qui remettent blanc sur
noir. Toutes les figures ont ensuite la meme largeur (completees par des octets vides) : le moteur
les dessine opaques sur la page noire, ce qui efface aussi l'ancienne figure.

Les figures vont dans datas/lutins.bin, compresse dans le programme (_LutinsData) : le moteur le
decompresse dans la copie de l'image ($7800) a la premiere commande lutin (les 7 premieres figures,
pour lutin_chute, a la place du Pere et de la Mere Noel compresses : voir main.s).

Usage : python tools/gen_lutins.py [--preview apercu.png]
"""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from hires2png import render  # noqa: E402
import memoire  # noqa: E402

ROOT = os.path.join(os.path.dirname(__file__), "..")
SRC = os.path.join(ROOT, "images bin", "SPRITES_LUTINS_ZA_O0_L0_40x200.bin")
DST = os.path.join(ROOT, "datas", "lutins.s")
BIN = os.path.join(ROOT, "datas", "lutins.bin")
BUF = memoire.IMAGE_BUF

TOP, BOTTOM = 2, 36
FRAMES = [
    ("RUN1", 1, 4), ("RUN2", 5, 8), ("RUN3", 9, 12), ("RUN4", 13, 16), ("RUN5", 17, 20),
    ("RUN6", 21, 25),
    ("JUMP1", 26, 30),
]
MIRRORED = [("RUN1", 1, 4), ("JUMP2", 31, 35), ("JUMP3", 36, 39)]    # retournees vers la gauche
ELF_LEFT = len(FRAMES)           # numero de la premiere figure retournee (debout)
SRC2 = os.path.join(ROOT, "images bin", "SPRITES_LUTINS.bin")          # 2e planche d'objets
SLEIGH = os.path.join(ROOT, "images bin", "SPRITES_TRAINEAU_FACE_ZB_O0_L0_15x89.bin")   # 15 x 89
# objets : nom (pour le script), colonnes, lignes du haut et du bas, planche (SRC, SRC2 ou SLEIGH)
# (en commentaire : objets que le script n'utilise pas, retires pour gagner 310 octets ; pour en
# reprendre un, enlever le # puis relancer osdk_makedata.bat et osdk_build.bat)
OBJECTS = [
    # ("sucre", 0, 3, 0, 26, SRC2),            # (le sucre d'orge de la 2e planche remplace le 1er)
    # ("piece", 10, 12, 173, 193, SRC),
    # ("cadeau1", 29, 31, 170, 194, SRC),
    # ("cadeau3", 36, 39, 170, 194, SRC),
    ("cadeau_vert", 27, 30, 2, 26, SRC2),    # 2e planche : cadeau vert a noeud rouge (n. 1)
    ("cadeau_rouge", 34, 37, 32, 57, SRC2),  # 2e planche : cadeau jaune a ruban rouge (n. 6)
    ("traineau", 0, 14, 0, 88, SLEIGH),      # traineau de face, pour une page noire
]
OBJ_FIRST = len(FRAMES) + len(MIRRORED)   # numero de la premiere figure d'objet


def cell_colors(b, ink, paper):
    """(ink, paper) apres la case b, et les couleurs affichees par la case."""
    inv = 7 if b & 0x80 else 0
    if not b & 0x40:                      # attribut : la case montre le papier
        if (b & 0x18) == 0x00:
            ink = b & 7
        elif (b & 0x18) == 0x10:
            paper = b & 7
        return ink, paper, {paper ^ inv}
    return ink, paper, {(ink if b & (0x20 >> i) else paper) ^ inv for i in range(6)}


def extract(data, first, last, top=TOP, bottom=BOTTOM):
    """Decoupe exacte pour une page noire (encre 7, papier 0 a gauche de la figure) :
    2 octets d'attributs qui retrouvent les couleurs de la planche, les cases de la figure jusqu'a
    la derniere case visible (pixels ou case d'attribut coloree, comme la ceinture en video inverse),
    puis 2 octets qui remettent papier noir et encre blanche."""
    rows = []
    for y in range(top, bottom + 1):
        line = data[y * 40:(y + 1) * 40]
        ink, paper = 7, 0
        for c in range(first):
            ink, paper, _ = cell_colors(line[c], ink, paper)
        start = (ink, paper)
        last_vis = first - 1
        for c in range(first, last + 1):
            ink, paper, shown = cell_colors(line[c], ink, paper)
            if shown != {0}:
                last_vis = c
        cells = list(line[first:last_vis + 1])
        want = show_row(cells, *start)
        rows.append(min((c for c in candidates(cells, *start) if show_row(c, 7, 0)[2:2 + len(cells)] == want),
                        key=lambda c: visible_cells(c, len(cells))))
    return rows


def show_row(cells, ink, paper):
    """Couleurs des 6 pixels de chaque case, en partant de (ink, paper)."""
    out = []
    for b in cells:
        inv = 7 if b & 0x80 else 0
        if not b & 0x40:
            ink, paper, _ = cell_colors(b, ink, paper)
            out.append((paper ^ inv,) * 6)
        else:
            out.append(tuple((ink if b & (0x20 >> i) else paper) ^ inv for i in range(6)))
    return out


def visible_cells(row, n):
    """Cases ajoutees (attributs du debut et de la fin) qui se voient : a eviter."""
    shown = show_row(row, 7, 0)
    return sum(1 for k in list(range(2)) + list(range(2 + n, len(row))) if set(shown[k]) != {0})


def finish(prefix, cells):
    """Ajoute les 2 octets de fin, qui remettent papier noir et encre blanche."""
    ink, paper = 7, 0
    for b in prefix + cells:
        ink, paper, _ = cell_colors(b, ink, paper)
    return prefix + cells + [0x10 if paper != 0 else 0x40, 0x07 if ink != 7 else 0x40]


def candidates(cells, ink, paper):
    """Encodages possibles d'une ligne de figure, a partir de la page noire (encre 7, papier 0)."""
    # 1) les attributs de la planche en tete ; la case du papier se voit : en video inverse si le
    #    papier est blanc (elle devient noire) ou si la figure commence en video inverse
    for inv in (0, 0x80):
        yield finish([ink if ink != 7 else 0x40, (0x10 | paper | inv) if paper != 0 else 0x40], cells)
    # 2) la ligne commence par des octets en video inverse sur un papier colore : on les reecrit
    #    en video normale (encre = papier inverse, papier noir), sans case de papier visible
    n = 0
    while n < len(cells) and cells[n] & 0xC0 == 0xC0:
        n += 1
    if n and paper != 0 and (ink ^ 7) == 0:
        body = [0x40 | (~b & 0x3F) for b in cells[:n]] + cells[n:]
        yield finish([paper ^ 7, 0x40], body)


def tight(row):
    """Colle l'attribut d'encre juste avant la premiere case dessinee, meme si l'encre est blanche.
    Sur une page noire l'affichage est le meme (verifie). Sur un decor (lutin_chute) : le lutin garde
    ses couleurs quelle que soit l'encre du decor a sa gauche (visages cyan sinon), et l'attribut
    n'est plus pose loin de lui, sur le decor voisin (l'enseigne). Une ligne qui commence par un
    papier colore, ou sans case libre avant le dessin, reste telle quelle."""
    want = show_row(row, 7, 0)
    drawn = [i for i, w in enumerate(want) if any(w)]
    if not drawn:
        return [0x40] * len(row)
    first, last = drawn[0], drawn[-1]
    ink, paper = 7, 0
    for b in row[:first]:
        ink, paper, _ = cell_colors(b, ink, paper)
    if paper != 0 or first == 0 or not row[first] & 0x40:
        return row
    out = [0x40] * (first - 1) + [ink] + row[first:last + 1]
    for b in row[first:last + 1]:
        ink, paper, _ = cell_colors(b, ink, paper)
    out += ([0x10] if paper != 0 else []) + ([0x07] if ink != 7 else [])
    if len(out) > len(row):
        return row
    out += [0x40] * (len(row) - len(out))
    assert show_row(out, 7, 0) == want
    return out


def encode(want):
    """Octets qui affichent la ligne want (couleurs des 6 pixels de chaque case) sur une page noire
    (encre 7, papier 0 a gauche, et retablis a la fin), avec le moins d'attributs possible. Si c'est
    impossible (un attribut occupe une case entiere), l'encodage le plus proche."""
    best = {(7, 0): (0, ())}                     # etat (encre, papier) -> (cout, octets)
    for t in want:
        new = {}

        def put(state, cost, b, row):
            shown = show_row([b], *state)[0]
            cost += sum(1000 if s and v else 1500 for s, v in zip(shown, t) if s != v)
            if state not in new or new[state][0] > cost:
                new[state] = (cost, row + (b,))
        for (ink, paper), (cost, row) in best.items():
            for m, inv in ((0, 0), (7, 0x80)):
                c = cost + (3 if inv else 0)
                bits = sum(0x20 >> i for i, v in enumerate(t) if v != paper ^ m and (v == ink ^ m or v))
                put((ink, paper), c, inv | 0x40 | bits, row)
                for i in range(8):
                    put((i, paper), c + 10, inv | i, row)
                    put((ink, i), c + 10, inv | 0x10 | i, row)
        best = new
    return list(best[(7, 0)][1])


def mirror(row):
    """La ligne de figure retournee : elle regarde vers la gauche."""
    return encode([cell[::-1] for cell in show_row(row, 7, 0)][::-1])


def pad(rows, width):
    return [r + [0x40] * (width - len(r)) for r in rows]


def sheet(path):
    """Une planche (ecran de 8000 octets) ; le traineau, un rectangle de 15 x 89, est pose a
    gauche d'un ecran vide pour etre decoupe de la meme facon."""
    data = open(path, "rb").read()
    if len(data) == 8000:
        return data
    w, h = 15, len(data) // 15
    screen = bytearray([0x40] * 8000)
    for y in range(h):
        screen[y * 40:y * 40 + w] = data[y * w:(y + 1) * w]
    return bytes(screen)


def extract_all(data):
    """Les figures des lutins (toutes de la meme largeur) puis les objets (chacun sa largeur)."""
    frames = [extract(data, a, b) for _, a, b in FRAMES + MIRRORED]
    width = max(len(r) for f in frames for r in f)
    frames = [[tight(r) if k < ELF_LEFT else mirror(r) for r in pad(f, width)] for k, f in enumerate(frames)]
    for _, a, b, top, bottom, src in OBJECTS:
        f = extract(sheet(src), a, b, top, bottom)
        f = pad(f, max(len(r) for r in f))
        new = [encode(show_row(r, 7, 0)) for r in f]     # meme affichage, se compresse mieux
        frames.append([n if show_row(n, 7, 0) == show_row(r, 7, 0) else r for n, r in zip(new, f)])
    return frames, width


def main():
    data = open(SRC, "rb").read()
    frames, width = extract_all(data)
    height = BOTTOM - TOP + 1
    blob, addr = bytearray(), []
    for f in frames:
        addr.append(BUF + len(blob))
        for r in f:
            blob += bytes(r)
    if BUF + len(blob) > memoire.BUBBLE_SAVE2:
        raise SystemExit("gen_lutins : les figures (%d octets) depassent la place prevue dans la copie de "
                         "l'image ($%04X-$%04X)" % (len(blob), BUF, memoire.BUBBLE_SAVE2 - 1))
    open(BIN, "wb").write(blob)
    out = ["; Fichier genere par tools/gen_lutins.py depuis images bin/SPRITES_LUTINS_ZA_O0_L0_40x200.bin",
           "; Ne pas modifier a la main.",
           "\t.text",
           "#define ELF_HEIGHT %d" % height,
           "#define ELF_WIDTH %d" % width,
           "#define OBJ_FIRST %d" % OBJ_FIRST,
           "; figures : dans datas/lutins.bin (%d octets), decompresse en $%04X" % (len(blob), BUF),
           "; 0-5 = RUN 1-6, 6 = JUMP 1, vers la gauche : 7 = RUN 1, 8 = JUMP 2, 9 = JUMP 3, puis les objets : "
           + ", ".join("%d = %s" % (OBJ_FIRST + i, o[0]) for i, o in enumerate(OBJECTS)),
           "ElfFrameLo\n\t.byt " + ",".join("<$%04X" % a for a in addr),
           "ElfFrameHi\n\t.byt " + ",".join(">$%04X" % a for a in addr),
           "ElfFrameW\n\t.byt " + ",".join(str(len(f[0])) for f in frames),
           "ElfFrameH\n\t.byt " + ",".join(str(len(f)) for f in frames)]
    with open(DST, "w", newline="\n") as f:
        f.write("\n".join(out) + "\n")
    print("datas/lutins.s : %d figures de lutin %dx%d, objets %s (%d octets)" % (
        OBJ_FIRST, width, height,
        ", ".join("%s %dx%d" % (o[0], len(f[0]), len(f)) for o, f in zip(OBJECTS, frames[OBJ_FIRST:])), len(blob)))
    if "--preview" in sys.argv:
        from PIL import Image
        screen = bytearray([0x40] * 8000)
        x, y, line_h = 0, 2, 0                   # les figures cote a cote, a la ligne si besoin
        for f in frames:
            w, h = len(f[0]), len(f)
            if x + w > 40:
                x, y, line_h = 0, y + line_h + 3, 0
            if y + h > 200:
                break
            for dy, r in enumerate(f):
                screen[(y + dy) * 40 + x:(y + dy) * 40 + x + w] = bytes(r)
            x, line_h = x + w + 1, max(line_h, h)
        render(bytes(screen)).crop((0, 0, 240, 200)).resize((960, 800), Image.NEAREST).save(
            sys.argv[sys.argv.index("--preview") + 1])


if __name__ == "__main__":
    main()
