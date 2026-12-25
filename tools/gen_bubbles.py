"""Genere datas/bubbles.s : les bulles de texte (cadre en 9 caracteres, fonte grasse, textes)

Une bulle est un rectangle de caracteres (6 x 8 pixels, un octet de large) :
  - le cadre utilise 9 caracteres : 4 coins, 4 cotes, et une pointe (dessinee aussi en miroir
    pour viser a droite) ;
  - l'interieur est vide (noir) et recoit le texte, une ligne de caracteres par ligne de texte ;
  - la pointe se place sous le bord du bas, dans une colonne au choix.
La fonte est celle de la ROM Atmos (jeu de caracteres 6x8 en $FC78), passee en gras. Elle est mise une fois pour toutes dans le jeu de caracteres de l'ecran
($9800, FontInit dans bubble.s) : les bulles et le texte defilant utilisent la meme police.
  - caracteres 32 a 126 : ceux de la ROM, passes en gras par FontInit au demarrage, puis
    eventuellement ceux d'une police du dossier "polices" (commande police, tools/gen_fonts.py).
Les textes sont sans accents (tools/gen_script.py les enleve).

Donnees d'une bulle (datas/bubbles.s) : colonne, ligne, largeur, hauteur (du texte, en caracteres),
colonne et sens de la pointe, ligne de depart du texte (centrage vertical), puis le texte :
pour chaque ligne, son decalage (centrage horizontal), les codes des caracteres, $FF ; $FE a la fin.

Usage : appele par tools/gen_script.py avec les bulles du script.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from hires2png import render  # noqa: E402

ROOT = os.path.join(os.path.dirname(__file__), "..")
DST = os.path.join(ROOT, "datas", "bubbles.s")

SAVE1_SIZE = 1024         # sauvegarde du decor sous la bulle : $9C00-$9FFF (BUBBLE_SAVE, bubble.s)...
SAVE2_SIZE = 736          # ...puis la suite en $9400, fin de la copie de l'image (BUBBLE_SAVE2)
NO_TAIL = 255

ROM_FONT = 0xFC78 - 0xC000   # caractere 32 (espace)


def tile(*rows):
    return [int(r.replace("#", "1").replace(".", "0"), 2) for r in rows]


# Les 9 caracteres du cadre (6 x 8 pixels, '#' = pixel allume), dans l'ordre de bubble.s
TILES = {
    "vide": tile(*["......"] * 8),
    "coin_hg": tile("..####", ".#....", "#.....", "#.....", "#.....", "#.....", "#.....", "#....."),
    "haut": tile("######", *["......"] * 7),
    "coin_hd": tile("####..", "....#.", ".....#", ".....#", ".....#", ".....#", ".....#", ".....#"),
    "gauche": tile(*["#....."] * 8),
    "droite": tile(*[".....#"] * 8),
    "coin_bg": tile("#.....", "#.....", "#.....", "#.....", "#.....", "#.....", ".#....", "..####"),
    "bas": tile(*["......"] * 7, "######"),
    "coin_bd": tile(".....#", ".....#", ".....#", ".....#", ".....#", ".....#", "....#.", "####.."),
    "pointe": tile("#...#.", "#..#..", "#..#..", "#.#...", "#.#...", "##....", "#.....", "......"),
}
TILE_ORDER = ["vide", "coin_hg", "haut", "coin_hd", "gauche", "droite", "coin_bg", "bas", "coin_bd",
              "pointe"]


def mirror(rows):
    return [int(format(r, "06b")[::-1], 2) for r in rows]


def load_font(rom_path):
    rom = open(rom_path, "rb").read()

    def glyph(ch):
        o = ROM_FONT + (ord(ch) - 32) * 8
        return [b & 0x3F for b in rom[o:o + 8]]

    def accent(base, row0, row1):
        g = glyph(base)
        g[0], g[1] = row0, row1
        return g

    font = {}
    for c in range(32, 127):
        font[chr(c)] = glyph(chr(c))
    font["é"] = accent("e", 0b000100, 0b001000)
    font["è"] = accent("e", 0b010000, 0b001000)
    font["ê"] = accent("e", 0b001000, 0b010100)
    font["ë"] = accent("e", 0b010100, 0b000000)
    font["à"] = accent("a", 0b010000, 0b001000)
    font["â"] = accent("a", 0b001000, 0b010100)
    font["ô"] = accent("o", 0b001000, 0b010100)
    font["û"] = accent("u", 0b001000, 0b010100)
    font["ù"] = accent("u", 0b010000, 0b001000)
    font["î"] = accent("i", 0b001000, 0b010100)
    font["ï"] = accent("i", 0b010100, 0b000000)
    font["ç"] = glyph("c")[:6] + [0b000100, 0b001000]
    return font


def code(ch):
    return ord(ch)


def bold(g):
    # epaissit vers la gauche si la colonne de gauche est libre (on garde l'espace entre les lettres),
    # sinon vers la droite
    if not any(b & 0x20 for b in g):
        return [b | (b << 1) for b in g]
    return [b | (b >> 1) for b in g]


def wrap(text, width, height):
    """Coupe le texte en lignes de width caracteres au plus ; erreur s'il en faut plus que height."""
    lines = []
    for para in text.split("\n"):
        line = ""
        for word in para.split(" "):
            cand = word if not line else line + " " + word
            if len(cand) <= width:
                line = cand
            else:
                lines.append(line)
                line = word
        lines.append(line)
    if len(lines) > height or any(len(x) > width for x in lines):
        raise ValueError("texte trop long pour une bulle de %d x %d : %s" % (width, height, " / ".join(lines)))
    return lines


def check(b):
    """Verifie la place d'une bulle a l'ecran ; renvoie un message d'erreur ou None."""
    cols = b["width"] + 2
    rows = 8 * (b["height"] + 2) + (8 if b["tail"] != NO_TAIL else 0)
    if b["col"] + cols > 40:
        return "la bulle depasse le bord droit (colonne %d + %d > 40)" % (b["col"], cols)
    if b["row"] + rows > 200:
        return "la bulle depasse le bas de l'ecran (ligne %d + %d > 200)" % (b["row"], rows)
    if b["tail"] != NO_TAIL and not b["col"] <= b["tail"] < b["col"] + cols:
        return "la pointe (colonne %d) doit etre sous la bulle (colonnes %d a %d)" % (
            b["tail"], b["col"], b["col"] + cols - 1)
    # la sauvegarde remplit $9C00-$9FFF ligne par ligne, puis continue dans BubbleSave2
    rest = rows - min(rows, SAVE1_SIZE // cols)
    if rest * cols > SAVE2_SIZE:
        return "bulle trop grande pour la sauvegarde du decor (%d octets au plus)" % (
            SAVE1_SIZE // cols * cols + SAVE2_SIZE)
    return None


def asm_comment(s):
    return s.encode("ascii", "replace").decode().replace(";", ",").replace("'", " ").replace('"', " ")


def generate(bubbles, rom_path, preview=None):
    """Ecrit datas/bubbles.s. bubbles = liste de dict : text, col, row, width, height, tail, tail_right."""
    font = load_font(rom_path)
    used = sorted({ch for b in bubbles for ch in b["text"] if ch != "\n"} | {" "})
    missing = [ch for ch in used if not 32 <= ord(ch) <= 126]
    if missing:
        raise ValueError("caracteres sans dessin dans la fonte : %s" % " ".join(missing))

    out = ["; Fichier genere par tools/gen_bubbles.py (cadre en 9 caracteres, fonte de la ROM en gras)",
           "; Ne pas modifier a la main.",
           "\t.text",
           "#define BUBBLE_COUNT %d" % len(bubbles),
           "",
           "; cadre : vide, coins et cotes, pointe vers la gauche, pointe vers la droite (8 octets chacun)",
           "BubbleTiles"]
    for name in TILE_ORDER:
        out.append("\t.byt " + ",".join("$%02X" % (0x40 | r) for r in TILES[name]) + "\t; " + name)
    out.append("\t.byt " + ",".join("$%02X" % (0x40 | r) for r in mirror(TILES["pointe"])) + "\t; pointe en miroir")
    out.append("")
    out.append("")
    out.append("BubbleDataLo")
    out.append("\t.byt " + (",".join("<BubbleData_%d" % i for i in range(len(bubbles))) or "0"))
    out.append("BubbleDataHi")
    out.append("\t.byt " + (",".join(">BubbleData_%d" % i for i in range(len(bubbles))) or "0"))

    for i, b in enumerate(bubbles):
        lines = wrap(b["text"], b["width"], b["height"])
        vofs = (b["height"] - len(lines)) // 2
        out.append("")
        out.append("BubbleData_%d\t\t; %s" % (i, asm_comment(" / ".join(lines))))
        out.append("\t.byt %d,%d,%d,%d,%d,%d,%d\t; colonne, ligne, largeur, hauteur, pointe, a droite, 1re ligne"
                   % (b["col"], b["row"], b["width"], b["height"], b["tail"], 1 if b["tail_right"] else 0, vofs))
        for line in lines:
            codes = [str((b["width"] - len(line)) // 2)] + [str(code(ch)) for ch in line] + ["$FF"]
            out.append("\t.byt " + ",".join(codes))
        out.append("\t.byt $FE")

    with open(DST, "w", newline="\n") as f:
        f.write("\n".join(out) + "\n")
    print("datas/bubbles.s : %d bulle(s)" % len(bubbles))

    if preview:
        from PIL import Image
        base = bytearray(open(os.path.join(ROOT, "images bin", "FOND_SOLO.bin"), "rb").read())
        for y in range(100, 200):
            if base[y * 40] == 0:
                base[y * 40] = 7
        tiles = [TILES[n] for n in TILE_ORDER] + [mirror(TILES["pointe"])]
        for i, b in enumerate(bubbles):
            screen = bytearray(base)

            def put(c, r, rows, transparent=False):
                for k in range(8):
                    if not (transparent and rows[k] == 0):
                        screen[(r + k) * 40 + c] = 0x40 | rows[k]
            cw, chh = b["width"] + 2, b["height"] + 2
            for r in range(chh):
                for c in range(cw):
                    t = (1 if c == 0 else 3 if c == cw - 1 else 2) if r == 0 else \
                        (6 if c == 0 else 8 if c == cw - 1 else 7) if r == chh - 1 else \
                        (4 if c == 0 else 5 if c == cw - 1 else 0)
                    put(b["col"] + c, b["row"] + 8 * r, tiles[t])
            if b["tail"] != NO_TAIL:
                put(b["tail"], b["row"] + 8 * chh, tiles[10 if b["tail_right"] else 9], True)
            lines = wrap(b["text"], b["width"], b["height"])
            vofs = (b["height"] - len(lines)) // 2
            for n, line in enumerate(lines):
                for j, c in enumerate(line):
                    put(b["col"] + 1 + (b["width"] - len(line)) // 2 + j, b["row"] + 8 * (1 + vofs + n),
                        bold(font[c]))
            render(bytes(screen)).resize((960, 800), Image.NEAREST).save(preview.replace(".png", "_%d.png" % i))
