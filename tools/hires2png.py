"""Convertit un ecran HIRES Oric brut (8000 octets) en PNG pour le visualiser.
Usage : python tools/hires2png.py "images bin/X.bin" sortie.png [--grid]
--grid ajoute une grille tous les 6 pixels (octets) et 8 lignes pour reperer les positions.
"""
import sys
from PIL import Image, ImageDraw

PALETTE = [(0, 0, 0), (255, 0, 0), (0, 255, 0), (255, 255, 0),
           (0, 0, 255), (255, 0, 255), (0, 255, 255), (255, 255, 255)]


def render(data):
    img = Image.new("RGB", (240, 200))
    px = img.load()
    for y in range(200):
        ink, paper = 7, 0
        for col in range(40):
            b = data[y * 40 + col]
            inv = 7 if b & 0x80 else 0
            if b & 0x40:
                for i in range(6):
                    on = (b >> (5 - i)) & 1
                    px[col * 6 + i, y] = PALETTE[(ink if on else paper) ^ inv]
            else:
                if (b & 0x18) == 0x00:
                    ink = b & 7
                elif (b & 0x18) == 0x10:
                    paper = b & 7
                for i in range(6):
                    px[col * 6 + i, y] = PALETTE[paper ^ inv]
    return img


def main():
    data = open(sys.argv[1], "rb").read()
    img = render(data).resize((240 * 4, 200 * 4), Image.NEAREST)
    if "--grid" in sys.argv:
        d = ImageDraw.Draw(img)
        for c in range(0, 41):
            d.line([(c * 24, 0), (c * 24, 800)], fill=(80, 80, 80) if c % 5 else (200, 120, 0))
        for r in range(0, 201, 8):
            d.line([(0, r * 4), (960, r * 4)], fill=(80, 80, 80) if r % 40 else (200, 120, 0))
    img.save(sys.argv[2])


if __name__ == "__main__":
    main()
