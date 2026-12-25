"""Extrait des lettres de images bin/SPRITES_FONTE.bin et genere datas/letters.s

Chaque lettre devient un bloc de 25 lignes x 5 octets :
  [attribut encre] [3 octets de pixels = 18 pixels] [attribut encre blanche]
L'attribut de gauche donne le degrade de couleur de la lettre (pris dans la colonne 0 de la planche),
celui de droite remet l'encre en blanc pour la suite de la ligne.
Les attributs places a l'interieur des lettres dans la planche (petits details de couleur) sont perdus :
seule la forme affichee est conservee.

On genere aussi, pour chaque lettre, son "profil haut" (18 octets) : la premiere ligne allumee
de chaque colonne de pixels, ou 255 si la colonne est vide. Il sert a poser la neige sur la lettre.

Usage : python tools/gen_letters.py [--preview apercu.png]
"""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from hires2png import render, PALETTE  # noqa: E402
import memoire  # noqa: E402

ROOT = os.path.join(os.path.dirname(__file__), "..")
SRC = os.path.join(ROOT, "images bin", "SPRITES_FONTE.bin")
DST = os.path.join(ROOT, "datas", "letters.s")
BIN = os.path.join(ROOT, "datas", "letters.bin")
INTRO_BUF = memoire.IMAGE_BUF   # les lettres puis les logos (tools/gen_logos.py) forment l'intro, compressee
                               # dans le programme et decompressee dans la copie de l'image

HEIGHT = 25
# Rangees de la planche : ligne du haut, et debut en x des 12 lettres
ROWS = {
    "AL": 13,   # A..L
    "MS": 44,   # M N O P ...
    "09": 103,  # 0..9
}
PITCH_X = [10, 28, 47, 66, 85, 104, 122, 141, 160, 178, 197, 216]
WIDTH_MAX = 15

# Lettres utilisees : nom -> (rangee, index dans la rangee)
GLYPHS = [
    ("N", "MS", 2),
    ("O", "MS", 3),
    ("E", "AL", 4),
    ("L", "AL", 11),
    ("0", "09", 0),
    ("2", "09", 2),
    ("6", "09", 6),
]


def line_ink(data, y):
    """Encre en debut de ligne : attributs des colonnes 0 et 1 de la planche."""
    ink = 7
    for c in (0, 1):
        b = data[y * 40 + c]
        if not b & 0x40 and (b & 0x18) == 0:
            ink = b & 7
    return ink


def extract(data, img, row, index):
    top = ROWS[row]
    x0 = PITCH_X[index]
    px = img.load()
    cols = [x for x in range(x0, x0 + WIDTH_MAX + 2)
            if any(px[x, y] != (0, 0, 0) for y in range(top, top + HEIGHT))]
    left, right = min(cols), max(cols)
    width = right - left + 1
    pad = (18 - width) // 2
    block, profile = [], [255] * 18
    for dy in range(HEIGHT):
        y = top + dy
        bits = [0] * 18
        for x in range(left, right + 1):
            if px[x, y] != (0, 0, 0):
                bits[pad + x - left] = 1
                if profile[pad + x - left] == 255:
                    profile[pad + x - left] = dy
        row_bytes = [line_ink(data, y)]
        for k in range(3):
            v = 0x40
            for i in range(6):
                v |= bits[k * 6 + i] << (5 - i)
            row_bytes.append(v)
        row_bytes.append(0x07)
        block.append(row_bytes)
    return block, profile


def write_s(glyphs):
    out = ["; Fichier genere par tools/gen_letters.py depuis images bin/SPRITES_FONTE.bin",
           "; Ne pas modifier a la main.",
           "\t.text",
           "#define LETTER_HEIGHT %d" % HEIGHT,
           "#define LETTER_BYTES %d" % (HEIGHT * 5), ""]
    for i, (name, _, _) in enumerate(GLYPHS):
        out.append("#define GLYPH_%s %d" % ("D" + name if name.isdigit() else name, i))
    out.append("")
    blob, data_addr, prof_addr = bytearray(), [], []
    for block, profile in glyphs:
        data_addr.append(INTRO_BUF + len(blob))
        for r in block:
            blob += bytes(r)
        prof_addr.append(INTRO_BUF + len(blob))
        blob += bytes(profile)
    open(BIN, "wb").write(blob)
    out.append("; dessins et profils : dans datas/letters.bin (%d octets), debut de l'intro en $%04X"
               % (len(blob), INTRO_BUF))
    out.append("GlyphDataLo\n\t.byt " + ",".join("<$%04X" % a for a in data_addr))
    out.append("GlyphDataHi\n\t.byt " + ",".join(">$%04X" % a for a in data_addr))
    out.append("GlyphProfLo\n\t.byt " + ",".join("<$%04X" % a for a in prof_addr))
    out.append("GlyphProfHi\n\t.byt " + ",".join(">$%04X" % a for a in prof_addr))
    os.makedirs(os.path.dirname(DST), exist_ok=True)
    with open(DST, "w", newline="\n") as f:
        f.write("\n".join(out) + "\n")


def preview(glyphs, path):
    """Simule l'affichage de NOEL 2026 a la ligne 173 (meme disposition que la demo)."""
    from PIL import Image
    screen = bytearray([0x40] * 8000)
    names = [g[0] for g in GLYPHS]
    for k, ch in enumerate("NOEL 2026"):
        if ch == " ":
            continue
        col = 2 + 4 * k
        block = glyphs[names.index(ch)][0]
        for dy, r in enumerate(block):
            for i, v in enumerate(r):
                screen[(173 + dy) * 40 + col + i] = v
    render(bytes(screen)).crop((0, 155, 240, 195)).resize((960, 160), Image.NEAREST).save(path)


def main():
    data = open(SRC, "rb").read()
    img = render(data)
    glyphs = [extract(data, img, row, idx) for _, row, idx in GLYPHS]
    write_s(glyphs)
    print("datas/letters.s : %d lettres" % len(glyphs))
    if "--preview" in sys.argv:
        preview(glyphs, sys.argv[sys.argv.index("--preview") + 1])


if __name__ == "__main__":
    main()
