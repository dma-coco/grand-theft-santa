"""Logos de l'ouverture -> datas/logos.s (tables) + datas/logos.bin

Un logo est un rectangle d'octets HIRES (fichier "images bin\\<NOM>_..._<L>x<H>.bin", L octets de
large, H lignes), converti pour un debut de ligne blanc sur noir. La demo le dessine opaque
(logos.s) : en fin de ligne, elle remet l'encre et le papier que le decor avait a cet endroit.

Les logos suivent les lettres (datas/letters.bin, tools/gen_letters.py) dans l'intro
(datas/intro.bin), compressee dans le programme et decompressee dans la copie de l'image ($7800)
a la premiere commande lettre ou logo. Pour effacer un logo, la demo recopie le decor depuis la
copie de l'image : un logo doit donc etre plus bas que la zone occupee par l'intro (INTRO_ROWS).

Pour ajouter un logo : mettre son fichier dans images bin et une ligne dans LOGOS.
Usage : python tools/gen_logos.py      (apres tools/gen_letters.py)
"""
import os
import re
import sys

sys.path.insert(0, os.path.dirname(__file__))
import memoire  # noqa: E402

ROOT = os.path.join(os.path.dirname(__file__), "..")
DST = os.path.join(ROOT, "datas", "logos.s")
BIN = os.path.join(ROOT, "datas", "logos.bin")
LETTERS_BIN = os.path.join(ROOT, "datas", "letters.bin")
INTRO_BUF = memoire.IMAGE_BUF

# nom dans le script -> fichier de "images bin"
LOGOS = [
    ("grand_theft", "GRAND_THEFT_ZB_O0_L0_31x52.bin"),
    ("santa", "SANTA_ZB_O0_L0_24x51.bin"),
]


# lignes redessinees : (logo, ligne) -> octets du debut de la ligne (le reste est vide).
# grand_theft, ligne 51 : le trait jaune sous le g y est fait en video inverse sur un papier bleu, qui
# reste jusqu'au bout de la ligne ; le logo santa pose par-dessus (masque) le laissait voir en ligne
# bleue. Meme trait, en encre jaune ordinaire.
REPAIRS = {("grand_theft", 51): [0x03, 0x41, 0x7F, 0x7F, 0x7C]}


def size_of(filename):
    m = re.search(r"_(\d+)x(\d+)\.bin$", filename)
    if not m:
        raise ValueError("%s : la taille <largeur>x<hauteur> manque a la fin du nom" % filename)
    return int(m.group(1)), int(m.group(2))


def logos():
    """{nom: (numero, largeur, hauteur)}"""
    return {name: (i,) + size_of(f) for i, (name, f) in enumerate(LOGOS)}


def intro_rows():
    """Lignes de la copie de l'image occupees par l'intro (lettres + logos) : 0 .. intro_rows() - 1."""
    total = os.path.getsize(LETTERS_BIN) + sum(w * h for _, w, h in logos().values())
    return (total + 39) // 40


def move_ink(row):
    """Les attributs d'encre places en tete de ligne, avant le premier pixel, sont regroupes juste
    avant ce pixel : avec un masque (logo ... masque), seules les cases du premier attribut au
    dernier octet non vide sont ecrites, le decor a gauche n'est pas abime."""
    p = next((i for i, b in enumerate(row) if b & 0x40 and b & 0xBF != 0x40), None)
    if not p:
        return row
    lead = row[:p]
    if any(b != 0x40 and (b & 0x40 or b & 0x98) for b in lead):
        return row                    # papier, autre attribut ou video inverse : on n'y touche pas
    ink = 7
    for b in lead:
        if b != 0x40:
            ink = b & 7
    return [0x40] * (p - 1) + [ink if ink != 7 else 0x40] + row[p:]


def main():
    base = INTRO_BUF + os.path.getsize(LETTERS_BIN)
    blob, addr, sizes = bytearray(), [], []
    for name, f in LOGOS:
        w, h = size_of(f)
        data = open(os.path.join(ROOT, "images bin", f), "rb").read()
        if len(data) != w * h:
            raise SystemExit("%s : %d octets au lieu de %d x %d" % (f, len(data), w, h))
        addr.append(base + len(blob))
        sizes.append((w, h))
        for y in range(h):
            row = list(data[y * w:(y + 1) * w])
            if (name, y) in REPAIRS:
                row = REPAIRS[name, y] + [0x40] * (w - len(REPAIRS[name, y]))
            blob += bytes(move_ink(row))
    open(BIN, "wb").write(blob)
    out = ["; Fichier genere par tools/gen_logos.py - ne pas modifier a la main",
           "\t.text",
           "#define LOGO_COUNT %d" % len(LOGOS),
           "; logos : " + ", ".join("%d %s %dx%d" % (i, n, w, h) for i, ((n, _), (w, h)) in enumerate(zip(LOGOS, sizes))),
           "; dessins : dans datas/logos.bin (%d octets), apres les lettres dans l'intro ($%04X)" % (len(blob), base),
           "LogoW\t.byt " + ",".join(str(w) for w, _ in sizes),
           "LogoH\t.byt " + ",".join(str(h) for _, h in sizes),
           "LogoDataLo\t.byt " + ",".join("<$%04X" % a for a in addr),
           "LogoDataHi\t.byt " + ",".join(">$%04X" % a for a in addr)]
    with open(DST, "w", newline="\n") as fo:
        fo.write("\n".join(out) + "\n")
    print("datas/logos.s : %s ; intro (lettres + logos) sur les lignes 0 a %d de la copie de l'image"
          % (", ".join("%s %dx%d" % (n, w, h) for (n, _), (w, h) in zip(LOGOS, sizes)), intro_rows() - 1))


if __name__ == "__main__":
    main()
