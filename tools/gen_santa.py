"""Extrait les figures du Pere Noel de images bin/SPRITE_PERE_MARCHE.bin -> datas/santa.s + santa.bin

Les figures (et les longueurs de lignes) vont dans datas/santa.bin, compresse dans le programme
(datas/santa_data.s) : le moteur le decompresse dans la copie de l'image
(ACTORS_BUF = $7800) a la premiere commande qui en a besoin. datas/santa.s ne garde que les tables,
avec les adresses des figures dans cette zone.

La planche est un ecran HIRES complet, en rangees de 80 lignes (toutes les figures font 80 lignes) :
  lignes 0-79   : marche 1, 2, 3 ; marche 4 (non utilisee) ; attaque au lance-flammes (+ flamme) ;
  lignes 80-159 : le Pere Noel de dos, marche 1 a 3 (non utilisees) ; 2e attaque (+ flamme).

Chaque figure est decoupee sur ses colonnes d'octets, puis encadree :
  - a gauche, 2 octets qui retablissent l'encre et le papier en vigueur a cet endroit de la planche
    (ou $40, transparent, si c'est deja blanc sur noir) ;
    (encre puis papier : seule la case papier prend la couleur du papier) ;
  - a droite, 2 octets qui remettent noir puis blanc pour la suite de la ligne (ou $40 si inutile).
Les attributs places apres le dernier octet de pixels d'une ligne appartiennent a la figure
suivante : ils sont ignores (sinon une case de couleur parasite apparait a droite).
A l'affichage, un octet $40 (pixels vides) est transparent : le decor reste visible.

Usage : python tools/gen_santa.py [--preview apercu.png]
"""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from hires2png import render  # noqa: E402
import memoire  # noqa: E402

ROOT = os.path.join(os.path.dirname(__file__), "..")
SRC = os.path.join(ROOT, "images bin", "SPRITE_PERE_MARCHE.bin")
DST = os.path.join(ROOT, "datas", "santa.s")
BIN = os.path.join(ROOT, "datas", "santa.bin")
ACTORS_BUF = memoire.IMAGE_BUF  # zone de decompression (la copie de l'image, IMAGE_BUF)

STRIP_W = 40
HEIGHT = 80                    # toutes les figures : 80 lignes, le bas des bottes en derniere ligne

# nom -> colonnes d'octets (premiere, derniere) et ligne du haut dans la planche
FRAMES = [
    ("WALK1", 1, 6, 0),          # colonne 0 : coin du cadre de la planche
    ("WALK2", 7, 12, 0),
    ("WALK3", 13, 18, 0),
    ("ATTACK", 26, 39, 0),       # pose et flamme
    ("ATTACK2", 18, 32, 80),     # 2e position du lance-flammes (2e rangee)
]


def state_before(data, y, col):
    ink, paper = 7, 0
    for c in range(col):
        b = data[y * STRIP_W + c]
        if not b & 0x40:
            if (b & 0x18) == 0x00:
                ink = b & 7
            elif (b & 0x18) == 0x10:
                paper = b & 7
    return ink, paper


def extract(data, first, last, top):
    rows = []
    for y in range(top, top + HEIGHT):
        line = data[y * STRIP_W:(y + 1) * STRIP_W]
        last_px = max([c for c in range(first, last + 1) if line[c] & 0x40 and line[c] & 0x3F or line[c] & 0xC0 == 0xC0],
                      default=first - 1)
        start = state_before(data, y, first)
        cells = [line[c] for c in range(first, last_px + 1)]

        # Debut de ligne : couleurs heritees de la figure precedente. On ne les pose que si elles
        # changent l'affichage, juste avant la premiere case qui en a besoin (a la place de cases
        # noires), sinon en tete ; les cases noires de toute facon deviennent vides (transparentes).
        run = []
        for b in cells:
            if is_attr(b):
                break
            run.append(b)
        j = len(run)
        for i, b in enumerate(run):
            if set(show(b, start)) == {0}:
                cells[i] = 0x40
            elif show(b, start) != show(b, (7, 0)):
                j = i
                break
        run = cells[:len(run)]
        ink, paper = start
        need = []
        if j < len(run) and any(show(b, (ink, 0)) != show(b, start) for b in run[j:]):
            need.append(0x10 | paper)
        if j < len(run) and any(show(b, (7, paper)) != show(b, start) for b in run[j:]):
            need.insert(0, ink)
        black = all(b == 0x40 for b in run[max(0, j - len(need)):j])
        if need and j >= len(need) and black:
            cells[j - len(need):j] = need
            prefix = [0x40, 0x40]
        elif need:
            prefix = [ink if ink != 7 else 0x40, (0x10 | paper) if paper != 0 else 0x40]
        else:
            prefix = [0x40, 0x40]

        # Fin : on remet blanc sur noir juste apres le dernier octet de pixels
        # (papier d'abord : un octet d'attribut s'affiche dans la couleur du papier)
        ink, paper = state_before(data, y, last_px + 1)
        reset = [v for v in (0x10 if paper != 0 else 0x40, 0x07 if ink != 7 else 0x40) if v != 0x40]
        row = prefix + cells + reset        # au plus pres du dessin (la bulle commence en colonne 22)
        row += [0x40] * (2 + (last - first + 1) + 2 - len(row))
        rows.append(row)
    return rows


def is_attr(b):
    return not b & 0x40


def show(b, state):
    """Couleurs des 6 pixels d'un octet de pixels, avec l'encre et le papier donnes."""
    ink, paper = state
    if b & 0x80:
        ink, paper = 7 - ink, 7 - paper
    return tuple(ink if b & (0x20 >> i) else paper for i in range(6))


def write_s(frames):
    out = ["; Fichier genere par tools/gen_santa.py depuis images bin/SPRITE_PERE_MARCHE.bin",
           "; Ne pas modifier a la main.",
           "\t.text",
           "#define SANTA_HEIGHT %d" % HEIGHT,
           "#define SANTA_MAX_WIDTH %d" % max(len(r[0]) for r in frames), ""]
    for i, (name, _, _, _) in enumerate(FRAMES):
        out.append("#define SANTA_%s %d" % (name, i))
    out.append("")
    blob, len_addr, frame_addr = bytearray(), [], []
    for rows in frames:
        # longueur utile de chaque ligne : au-dela, le decor est garde tel quel, attributs compris
        # (sinon les cases vides du sprite effaceraient les couleurs des lettres)
        lens = [max([k + 1 for k, v in enumerate(r) if v != 0x40], default=0) for r in rows]
        len_addr.append(ACTORS_BUF + len(blob))
        blob += bytes(lens)
    for rows in frames:
        frame_addr.append(ACTORS_BUF + len(blob))
        for r in rows:
            blob += bytes(r)
    if ACTORS_BUF + len(blob) > memoire.MERE_SAVE:
        raise SystemExit("gen_santa : les figures (%d octets) depassent la place prevue dans la copie de "
                         "l'image ($%04X-$%04X, avant la sauvegarde de la Mere Noel)"
                         % (len(blob), ACTORS_BUF, memoire.MERE_SAVE - 1))
    open(BIN, "wb").write(blob)
    out.append("; figures et longueurs de lignes : dans datas/santa.bin (%d octets), decompresse en $%04X"
               % (len(blob), ACTORS_BUF))
    out.append("SantaWidth\n\t.byt " + ",".join(str(len(f[0])) for f in frames))
    out.append("SantaDataLo\n\t.byt " + ",".join("<$%04X" % a for a in frame_addr))
    out.append("SantaDataHi\n\t.byt " + ",".join(">$%04X" % a for a in frame_addr))
    out.append("SantaLenLo\n\t.byt " + ",".join("<$%04X" % a for a in len_addr))
    out.append("SantaLenHi\n\t.byt " + ",".join(">$%04X" % a for a in len_addr))
    os.makedirs(os.path.dirname(DST), exist_ok=True)
    with open(DST, "w", newline="\n") as f:
        f.write("\n".join(out) + "\n")


def preview(frames, path):
    from PIL import Image
    screen = bytearray([0x40] * 8000)
    for y in range(200):
        screen[y * 40] = 7
    places = [(0, 2), (13, 2), (26, 2), (0, 100), (20, 100)]    # (colonne, ligne) de chaque figure
    for (col, top), rows in zip(places, frames):
        for dy, r in enumerate(rows):
            for i, v in enumerate(r):
                if v != 0x40:
                    screen[(top + dy) * 40 + col + i] = v
    render(bytes(screen)).crop((0, 0, 240, 182)).resize((960, 728), Image.NEAREST).save(path)


def main():
    data = open(SRC, "rb").read()
    frames = [extract(data, a, b, t) for _, a, b, t in FRAMES]
    write_s(frames)
    print("datas/santa.s : %s" % ", ".join("%s %dx%d" % (n, len(f[0]), len(f)) for (n, _, _, _), f in zip(FRAMES, frames)))
    if "--preview" in sys.argv:
        preview(frames, sys.argv[sys.argv.index("--preview") + 1])


if __name__ == "__main__":
    main()
