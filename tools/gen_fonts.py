"""Polices de caracteres du dossier polices\\ -> datas/fonts.s

Chaque fichier polices\\<nom>.s est une police, appelee <nom> dans le script (police <nom>).
Il contient 8 octets par caractere (.byt, 6 bits utiles : bit 5 = pixel de gauche), pour des
caracteres consecutifs a partir du premier, donne par une ligne :
    ; premier caractere <code>          (32 si la ligne manque)
Les etiquettes et commentaires sont ignores.

Au demarrage, le jeu de caracteres de l'ecran recoit la police de la ROM passee en gras
(FontInit, bubble.s). La commande "police <nom>" pose ensuite les caracteres de la police par-dessus
(les autres restent ceux de la ROM) ; "police rom" revient a la police de la ROM. Les bulles et le
texte defilant utilisent ce jeu de caracteres. Seules les polices appelees par le script sont gardees.
"""
import os
import re

ROOT = os.path.join(os.path.dirname(__file__), "..")
SRC = os.path.join(ROOT, "polices")
DST = os.path.join(ROOT, "datas", "fonts.s")


def font_names():
    if not os.path.isdir(SRC):
        return []
    return sorted(f[:-2] for f in os.listdir(SRC) if f.endswith(".s") and re.fullmatch(r"\w+", f[:-2]))


def load(name):
    """(premier caractere, octets) de polices\\<nom>.s"""
    text = open(os.path.join(SRC, name + ".s"), encoding="utf-8", errors="replace").read()
    m = re.search(r"^;\s*premier caractere\s+(\d+)", text, re.M)
    first = int(m.group(1)) if m else 32
    data = []
    for line in text.splitlines():
        code = line.split(";", 1)[0]
        m = re.match(r"\s*\.byt\s+(.*)", code)
        if not m:
            continue
        for tok in m.group(1).split(","):
            tok = tok.strip()
            data.append(int(tok[1:], 16) if tok.startswith("$") else int(tok, 0))
    if not data or len(data) % 8:
        raise ValueError("polices\\%s.s : %d octets, il en faut 8 par caractere" % (name, len(data)))
    if not 32 <= first or first + len(data) // 8 > 128:
        raise ValueError("polices\\%s.s : caracteres %d a %d hors de 32..127" % (name, first, first + len(data) // 8 - 1))
    if any(b > 0x3F for b in data):
        raise ValueError("polices\\%s.s : octets sur 6 bits seulement ($00 a $3F)" % name)
    return first, data


def chars(name):
    """Caracteres definis par la police."""
    first, data = load(name)
    return {chr(c) for c in range(first, first + len(data) // 8)}


def generate(used):
    """Ecrit datas/fonts.s avec les polices used (dans l'ordre : numero = position)."""
    out = ["; Fichier genere par tools/gen_fonts.py a partir du dossier polices\\ - ne pas modifier",
           "\t.text",
           "; Les polices ne servent qu'une fois, au debut (commande police : FontSelect les copie dans le",
           "; jeu de caracteres). Elles ne prennent donc pas de place dans le programme : ce fichier est le",
           "; dernier d'OSDKFILE avec demarrage.s, et des octets de bourrage le font commencer dans la copie de l'image",
           "; (IMAGE_BUF, $7800), libre au demarrage et ecrasee au premier \"charger\".",
           "; tools\\check_mem.py verifie que le programme finit avant (_FinProgramme).",
           "_FinProgramme",
           "\t.dsb IMAGE_BUF-*,0",
           "; polices : " + (", ".join("%d %s" % (i, n) for i, n in enumerate(used)) or "aucune"),
           "_FontLo\t.byt " + (",".join("<Font_%s" % n for n in used) or "0"),
           "_FontHi\t.byt " + (",".join(">Font_%s" % n for n in used) or "0")]
    firsts, counts = [], []
    for n in used:
        first, data = load(n)
        firsts.append(first)
        counts.append(len(data) // 8)
        out.append("Font_%s\t\t; polices\\%s.s, caracteres %d a %d" % (n, n, first, first + len(data) // 8 - 1))
        for k in range(0, len(data), 8):
            out.append("\t.byt " + ",".join("$%02X" % b for b in data[k:k + 8]))
    out.append("_FontFirst\t.byt " + (",".join(str(f) for f in firsts) or "0"))
    out.append("_FontCount\t.byt " + (",".join(str(c) for c in counts) or "0"))
    with open(DST, "w", newline="\n") as f:
        f.write("\n".join(out) + "\n")
    print("datas/fonts.s : %s" % (", ".join(used) or "aucune police (celle de la ROM)"))
