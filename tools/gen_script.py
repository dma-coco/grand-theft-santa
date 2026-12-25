"""Compile le script de la demo (demo.txt) -> datas/script.s, et les bulles -> datas/bubbles.s

Une ligne = une commande, les mots separes par des espaces, les textes entre guillemets.
# commence un commentaire. Les durees s'ecrivent en secondes ("2s", "1.5s") ou en images (50 = 1 s).
La liste des commandes est en tete de demo.txt.

Le resultat est une suite d'octets : un code de commande puis ses parametres, lue par
l'interpreteur engine.s (une commande "bloquante" a la fois : attente, marche, fonte, bulle...).
Equivalent C commente de l'interpreteur : doc/gestionnaire_script.c

Organisation de ce fichier :
  OP                : nom de commande -> code (meme ordre que FetchTable / RunTable dans engine.s)
  compile_line()    : une ligne de demo.txt -> la liste d'octets de la commande (et ses erreurs :
                      parametre manquant, nombre hors limites, nom inconnu...)
  check_buffer()    : suit le contenu de la zone $7800 au fil du script (image, Pere/Mere Noel,
                      lutins, intro) et refuse un script qui l'utiliserait apres l'avoir ecrasee
  compile_script()  : lit demo.txt ligne par ligne, ajoute "fin" si besoin
  pack_scroll()     : code les textes defilants sur 5 bits par caractere (lus par ScrGet, engine.s)
  main()            : ecrit datas/script.s, datas/bubbles.s, datas/songs.s, datas/fonts.s
                      (seules les polices utilisees sont gardees ; tous les morceaux le sont,
                      ceux du script d'abord)

Usage : python tools/gen_script.py [rom] [--script autre.txt]
"""
import os
import shlex
import sys

sys.path.insert(0, os.path.dirname(__file__))
import gen_bubbles  # noqa: E402
import gen_songs
import gen_logos
import gen_fonts
import gen_lutins  # noqa: E402

ROOT = os.path.join(os.path.dirname(__file__), "..")
DST = os.path.join(ROOT, "datas", "script.s")

# Images connues : nom dans le script -> etiquette des donnees compressees (fichier dans OSDKFILE)
IMAGES = {"fond_solo": "_FondSolo", "fond_mere": "_FondMere", "fond_ville": "_FondVille"}
# leurs fichiers dans "images bin" (pour calculer le sol des lutins : lutin_chute)
IMAGE_FILES = {"fond_solo": "FOND_SOLO.bin", "fond_mere": "FOND_MERE_ZA_O0_L0_40X200.bin",
               "fond_ville": "FOND_VILLE.bin"}

LETTERS = {"N": 0, "O": 1, "E": 2, "L": 3, "0": 4, "2": 5, "6": 6}     # ordre de tools/gen_letters.py
SANTA_POSES = {"marche1": 0, "marche2": 1, "marche3": 2, "attaque": 3, "attaque2": 4}  # ordre de tools/gen_santa.py
MERE_POSES = {"marche1": 0, "marche2": 1, "marche3": 2}                # ordre de tools/gen_mere.py
MODES = {"direct": 0, "haut": 1, "bas": 2, "gauche": 3, "droite": 4, "centre": 5, "store": 6, "rideau": 7}
ROW_MODES = (1, 2, 5, 6)          # vitesse par defaut : 4 lignes par image ; sinon 1 colonne
ONOFF = {"on": 1, "off": 0}

OP = {
    "fin": 0, "attendre": 1, "musique": 2, "psssh": 3, "ploc": 4, "neige": 5,
    "charger": 6, "encre_blanche": 7, "sol": 8, "afficher": 9, "cls": 10,
    "fondu_sortie": 11, "fondu_entree": 12, "lettre": 13, "fondre": 14,
    "santa": 15, "santa_marche": 16, "santa_cache": 17,
    "mere": 18, "mere_marche": 19, "mere_cache": 20, "bulle": 21, "morceau": 22,
    "paper": 23, "defilement": 24, "fumee": 25,     # (26 et 27 : libres)
    "lutin": 28, "lutin_course": 29, "lutin_saut": 30, "lutin_cache": 31,
    "objet": 28, "objet_course": 29, "objet_saut": 30, "objet_cache": 31,
    "police": 32, "logo": 33, "logo_cache": 34, "coucher_soleil": 35, "attendre_defilement": 36,
    "lutin_chute": 37, "musique_fin": 38,
    "lutin_bond": 30,          # (compile en plusieurs commandes)
}
SCROLL_NOW = {"text": None}        # texte defilant en cours (pour attendre_defilement)
LOGOS = gen_logos.logos()          # logos de l'ouverture : nom -> (numero, largeur, hauteur)
FONTS = gen_fonts.font_names()     # polices du dossier polices\
FONTS_USED = []                    # celles que le script appelle (datas/fonts.s)
FONT_STATE = {"chars": None}       # caracteres de la police en cours (None : celle de la ROM)


def plain_text(text):
    """Texte sans accents (bulles et texte defilant), en majuscules si la police en cours n'a pas
    de minuscules ; les caracteres que la police n'a pas sont pris dans celle de la ROM."""
    import unicodedata
    text = "".join(c for c in unicodedata.normalize("NFD", text) if not unicodedata.combining(c))
    text = text.replace("\u0153", "oe").replace("\u0152", "OE")
    chars = FONT_STATE["chars"]
    if chars is not None and "a" not in chars:
        text = text.upper()
    return text
OBJECTS = {o[0]: (gen_lutins.OBJ_FIRST + i, o[4] - o[3] + 1) for i, o in enumerate(gen_lutins.OBJECTS)}
ELF_HEIGHT = gen_lutins.BOTTOM - gen_lutins.TOP + 1
ELVES = {}            # lutin -> ligne du haut (pour verifier les sauts)
ELF_COL = {}          # lutin -> colonne (pour lutin_bond)
JUMPS = []            # tables de saut (datas/script.s : JumpTable_n), une par (hauteur, duree)


def jump_table(height, duration):
    """Hauteur au-dessus du sol a chaque image (parabole) et figure : 0 en l'air
    (JUMP 2), 1 en redescendant (JUMP 3), tournees vers la gauche ; octet = hauteur | figure << 6, 255 a la fin."""
    out = []
    for t in range(1, duration):
        h = round(4 * height * t * (duration - t) / duration ** 2)
        fig = 1 if t > duration * 0.7 else 0
        out.append(h | fig << 6)
    return out + [255]


def rise_table(rise, height, duration):
    """Debut d'un bond (lutin_bond) : la montee de <rise> lignes qui finit a la vitesse ou commence
    jump_table(height, duration), pour que les deux arcs se suivent sans a-coup (meme pesanteur)."""
    g, v = 8 * height / duration ** 2, 4 * height / duration
    total = ((v * v + 2 * g * rise) ** 0.5 - v) / g
    n = max(1, round(total))
    out = []
    for t in range(1, n + 1):
        left = total * (n - t) / n
        out.append(max(0, round(rise - v * left - g * left * left / 2)))
    return out + [rise, 255]


def add_jump(table):
    if table not in JUMPS:
        JUMPS.append(table)
    return JUMPS.index(table)


GROUNDS = []          # tables du sol des lutins sur decor (datas/script.s : GroundTable_n)
SMOKE = {"on": False}  # la fumee de la Mere Noel bouge (commande fumee)
LOADED = {"image": None, "used": False}   # derniere image chargee ; copie de l'image deja utilisee
ELF_FEET = (3, 4, 5)  # colonnes de la figure d'un lutin ou sont ses pieds (bas des figures RUN)
DECOR_TOP = 40        # lignes des lutins sur decor decalees de 40 (lutins.s)


def ground_table(image):
    """Sol des lutins sur decor pour une image : pour chaque colonne -8..39 du lutin, sa ligne du haut
    (+ DECOR_TOP) quand ses pieds touchent le premier octet different de $40 (vide) de l'image,
    255 s'il n'y a pas de sol sous ses pieds. Un octet isole (entoure de $40) n'est pas du sol."""
    data = open(os.path.join(ROOT, "images bin", IMAGE_FILES[image]), "rb").read()

    def solid(x, y):
        if data[y * 40 + x] == 0x40:
            return False
        return any(data[yy * 40 + xx] != 0x40
                   for yy in range(max(0, y - 1), min(200, y + 2))
                   for xx in range(max(0, x - 1), min(40, x + 2)) if (xx, yy) != (x, y))
    top = [next((y for y in range(200) if solid(x, y)), None) for x in range(40)]
    out = []
    for c in range(-8, 40):
        feet = [top[c + f] for f in ELF_FEET if 0 <= c + f < 40 and top[c + f] is not None]
        out.append(min(254, min(feet) - ELF_HEIGHT + DECOR_TOP) if feet else 255)
    return out


SCROLLS = []          # textes de defilement du script (datas/script.s : ScrollText_n)
SONGS_USED = []       # morceaux appeles par le script, dans l'ordre (les autres du dossier suivent)
SONGS = {n: i for i, n in enumerate(gen_songs.song_names())}   # morceaux du dossier musiques\


class ScriptError(Exception):
    pass


def frames(tok):
    try:
        n = round(float(tok[:-1]) * 50) if tok.endswith("s") else int(tok)
    except ValueError:
        raise ScriptError("duree invalide : %r (exemples : 2s, 1.5s, 75)" % tok)
    if not 1 <= n <= 65535:
        raise ScriptError("duree hors limites : %r" % tok)
    return n


def number(tok, lo, hi, what):
    try:
        n = int(tok)
    except ValueError:
        raise ScriptError("%s attendu(e), trouve %r" % (what, tok))
    if not lo <= n <= hi:
        raise ScriptError("%s hors limites (%d a %d) : %d" % (what, lo, hi, n))
    return n


def choice(tok, table, what):
    if tok not in table:
        raise ScriptError("%s inconnu(e) : %r (possibles : %s)" % (what, tok, ", ".join(table)))
    return table[tok]


def compile_line(words, bubbles, images):
    cmd, args = words[0], words[1:]
    if cmd in ("charger", "lettre", "logo", "santa", "santa_marche", "mere", "mere_marche", "fondre",
               "lutin", "objet", "lutin_chute"):
        LOADED["used"] = True                    # (apres cette commande : voir "police")
    if cmd not in OP or cmd == "morceau":
        raise ScriptError("commande inconnue : %r" % cmd)
    code = [OP[cmd]]

    def need(n_min, n_max=None):
        if not n_min <= len(args) <= (n_max if n_max is not None else n_min):
            raise ScriptError("%s : mauvais nombre de parametres (%d)" % (cmd, len(args)))

    if SMOKE["on"] and cmd in ("charger", "afficher", "cls", "fondu_sortie", "fondu_entree"):
        raise ScriptError("%s : mettre \"fumee off\" avant, sinon la fumee se dessinerait sur l'ecran "
                          "suivant" % cmd)
    if cmd in ("fin", "ploc", "santa_cache", "mere_cache"):
        need(0)
    elif cmd in ("lutin", "objet"):
        # lutin <n> <colonne> <ligne>  |  objet <n> <objet> <colonne> <ligne> : ligne = celle du bas
        if cmd == "lutin":
            need(3)
            frame, height = gen_lutins.ELF_LEFT, ELF_HEIGHT
        else:
            need(4)
            frame, height = choice(args.pop(1), OBJECTS, "objet")
        n = number(args[0], 0, 7, "numero (0 a 7, communs aux lutins et aux objets)")
        col = number(args[1], -8, 39, "colonne")
        row = number(args[2], height - 1, 199, "ligne du bas") - (height - 1)
        ELVES[n], ELF_COL[n] = row, col
        code += [n, col & 255, row, frame]
    elif cmd == "lutin_bond":
        # lutin_bond <n> <colonne> <ligne> [hauteur] : le lutin saute jusqu'a un endroit plus haut.
        # Pas de code de plus dans la demo : la commande devient saut (montee sur place), attendre,
        # lutin (la meme place, mais son sol est maintenant celui d'arrivee), saut + course, attendre.
        need(3, 4)
        n = number(args[0], 0, 7, "numero (0 a 7)")
        if ELVES.get(n) is None:
            raise ScriptError("lutin_bond : le lutin %d n'a pas ete place (commande lutin)" % n)
        col = number(args[1], -8, 39, "colonne")
        row = number(args[2], ELF_HEIGHT - 1, 199, "ligne des pieds") - (ELF_HEIGHT - 1)
        height = number(args[3], 1, 63, "hauteur (lignes)") if len(args) > 3 else 20
        rise = ELVES[n] - row
        if not 0 <= rise <= 63:
            raise ScriptError("lutin_bond : l'arrivee doit etre 0 a 63 lignes plus haut que le depart "
                              "(ici %d)" % rise)
        if height > row:
            raise ScriptError("lutin_bond : le lutin %d sortirait par le haut de l'ecran (hauteur %d au plus)"
                              % (n, row))
        dist, duration = abs(col - ELF_COL[n]), 32
        if dist > duration - 2:
            raise ScriptError("lutin_bond : trop loin (30 colonnes au plus)")
        code = []
        if rise > 3:                             # (moins : le decalage ne se voit pas, pas de montee)
            up = rise_table(rise, height, duration)
            code += [OP["lutin_saut"], n, add_jump(up), OP["attendre"], len(up) - 2, 0]
        if rise:
            code += [OP["lutin"], n, ELF_COL[n] & 255, row, gen_lutins.ELF_LEFT]
        code += [OP["lutin_saut"], n, add_jump(jump_table(height, duration))]
        if dist:
            code += [OP["lutin_course"], n, col & 255, (duration - 2) // dist]
        code += [OP["attendre"], duration + 2, 0]
        ELVES[n], ELF_COL[n] = row, col
    elif cmd == "lutin_chute":
        # lutin_chute <n> <colonne> [vitesse] : sur l'image affichee, le lutin tombe du haut de
        # l'ecran a cette colonne, se pose sur le sol de l'image et court vers la droite en le
        # suivant, jusqu'a sortir de l'ecran
        need(2, 3)
        n = number(args[0], 0, 2, "numero (0 a 2 : trois lutins au plus sur un decor)")
        col = number(args[1], -8, 39, "colonne")
        speed = number(args[2], 1, 255, "vitesse (images par colonne)") if len(args) > 2 else 2
        if LOADED["image"] is None:
            raise ScriptError("lutin_chute : charger et afficher une image avant (son sol guide les lutins)")
        table = ground_table(LOADED["image"])
        if table[col + 8] == 255:
            raise ScriptError("lutin_chute : pas de sol sous la colonne %d, le lutin tomberait hors de "
                              "l'ecran" % col)
        if table not in GROUNDS:
            GROUNDS.append(table)
        ELVES[n] = None                          # avance tout seul : pas de course ni de saut
        code += [n, col & 255, speed, GROUNDS.index(table)]
    elif cmd.split("_")[0] in ("lutin", "objet"):
        need(1, 3)
        n = number(args[0], 0, 7, "numero (0 a 7)")
        if n not in ELVES:
            raise ScriptError("%s : le numero %d n'a pas ete place (commande lutin ou objet)" % (cmd, n))
        if ELVES[n] is None and cmd.split("_")[1] in ("course", "saut"):
            raise ScriptError("%s : le lutin %d tombe et court tout seul (lutin_chute)" % (cmd, n))
        code.append(n)
        cmd = "lutin_" + cmd.split("_")[1]
        if cmd == "lutin_course":
            need(2, 3)
            ELF_COL[n] = number(args[1], -8, 39, "colonne")
            code.append(ELF_COL[n] & 255)
            code.append(number(args[2], 1, 255, "vitesse (images par colonne)") if len(args) > 2 else 5)
        elif cmd == "lutin_saut":
            height = number(args[1], 1, 63, "hauteur (lignes)") if len(args) > 1 else 30
            duration = frames(args[2]) if len(args) > 2 else 32
            if not 4 <= duration <= 250:
                raise ScriptError("lutin_saut : duree de 4 a 250 images (5 s)")
            if height > ELVES[n]:
                raise ScriptError("lutin_saut : le lutin %d sortirait par le haut de l'ecran "
                                  "(hauteur %d au plus)" % (n, ELVES[n]))
            code.append(add_jump(jump_table(height, duration)))
        else:
            need(1)
            del ELVES[n]
    elif cmd == "attendre":
        need(1)
        n = frames(args[0])
        code += [n & 255, n >> 8]
    elif cmd == "coucher_soleil":
        # coucher_soleil <ligne de depart> [vitesse] [bas de l'eau] : une ligne sur deux, le jaune et le
        # magenta deviennent rouges, le cyan bleu : vers le haut, et vers le bas jusqu'au bas de l'eau
        # (l'image est preparee par gen_fond_mere.py, qui connait ces lignes : LINES)
        need(1, 3)
        code.append(number(args[0], 0, 199, "ligne de depart"))
        code.append(number(args[1], 1, 255, "vitesse (images par ligne)") if len(args) > 1 else 10)
        code.append(number(args[2], 0, 199, "derniere ligne de l'eau") if len(args) > 2 else 0)
    elif cmd == "attendre_defilement":
        # attendre_defilement [reste] : attend que le texte defilant n'ait plus que <reste> colonnes
        # a parcourir avant d'etre sorti de l'ecran
        need(0, 1)
        if SCROLL_NOW["text"] is None:
            raise ScriptError("attendre_defilement : pas de texte defilant en cours")
        rest = number(args[0], 0, 9999, "colonnes restantes") if args else 4
        pos = max(0, len(SCROLL_NOW["text"]) + 38 - rest)
        code += [pos & 255, pos >> 8]
    elif cmd == "logo":
        # logo <nom> <colonne|centre> <ligne du haut> [masque]
        need(3, 4)
        mask = 0
        if len(args) == 4:
            if args[3] != "masque":
                raise ScriptError("logo : 4e parametre possible : masque")
            mask = 1
            args = args[:3]
        n, w, h = choice(args[0], LOGOS, "logo")
        col = (40 - w) // 2 if args[1] == "centre" else number(args[1], 0, 40 - w, "colonne (ou centre)")
        # au-dessus de la ligne intro_rows() (96), le logo ne pourra pas etre efface par logo_cache
        # (la copie y contient l'intro) : il reste jusqu'au prochain ecran (check_buffer)
        row = number(args[2], 0, 200 - h, "ligne du haut")
        code += [n, col, row, mask]
    elif cmd == "logo_cache":
        need(1)
        code.append(choice(args[0], LOGOS, "logo")[0])
    elif cmd == "police" and args != ["rom"] and LOADED["used"]:
        raise ScriptError("police : les polices sont chargees dans la copie de l'image, deja ecrasee : "
                          "choisir la police au debut du script, avant le premier \"charger\"")
    elif cmd == "police":
        # police <nom> | police rom
        need(1)
        if args[0] == "rom":
            code.append(255)
            FONT_STATE["chars"] = None
        else:
            name = choice(args[0], {n: n for n in FONTS}, "police (dossier polices)")
            if name not in FONTS_USED:
                FONTS_USED.append(name)
            code.append(FONTS_USED.index(name))
            FONT_STATE["chars"] = gen_fonts.chars(name)
    elif cmd == "paper":
        need(1)
        code.append(number(args[0], 0, 7, "couleur (0 noir .. 7 blanc)"))
    elif cmd == "defilement":
        # defilement "<texte>" [vitesse] [encre]  |  defilement off
        if args == ["off"]:
            code += [255, 0, 0]
            SCROLL_NOW["text"] = None
        else:
            need(1, 3)
            # meme police que les bulles : sans accents
            text = plain_text(args[0])
            bad = sorted({c for c in text if not 32 <= ord(c) <= 126})
            if bad:
                raise ScriptError("defilement : caracteres absents du jeu de caracteres de l'Oric : %s"
                                  % " ".join(bad))
            speed = number(args[1], 1, 255, "vitesse (images par caractere)") if len(args) > 1 else 4
            ink = number(args[2], 1, 7, "encre (1 rouge .. 7 blanc)") if len(args) > 2 else 7
            SCROLLS.append(text)
            SCROLL_NOW["text"] = text
            code += [len(SCROLLS) - 1, speed, ink]
    elif cmd == "musique" and args == ["fin"]:
        # musique fin : la musique va jusqu'a la fin de la prochaine note longue (une ronde), s'arrete,
        # et le script attend ce moment (engine.s : f_mstop / r_mstop)
        code = [OP["musique_fin"]]
    elif cmd == "musique" and args and args[0] in SONGS:
        need(1)                                   # musique <morceau> : le morceau repart du debut
        if args[0] not in SONGS_USED:
            SONGS_USED.append(args[0])
        code = [OP["morceau"], SONGS_USED.index(args[0])]
    elif cmd == "fumee":
        # fumee <duree d'une figure> | off : la fumee de la cigarette, sur l'image fond_mere affichee
        need(1)
        SMOKE["on"] = args[0] != "off"
        if SMOKE["on"] and LOADED["image"] != "fond_mere":
            raise ScriptError("fumee : seulement sur l'image fond_mere, une fois affichee")
        code.append(number(str(frames(args[0])), 1, 255, "duree d'une figure (images, 5 s au plus)")
                    if SMOKE["on"] else 0)
    elif cmd in ("musique", "psssh", "neige"):
        need(1)
        code.append(choice(args[0], dict(ONOFF, **(SONGS if cmd == "musique" else {})), "valeur"))
    elif cmd == "charger" and args == ["noir"]:
        code.append(255)                         # charger noir : la copie est videe (engine.s)
        LOADED["image"] = None
    elif cmd == "charger":
        need(1)
        name = args[0]
        if name not in IMAGES:
            raise ScriptError("image inconnue : %r (connues : %s)" % (name, ", ".join(IMAGES)))
        if name not in images:
            images.append(name)
        code.append(images.index(name))
        LOADED["image"] = name
    elif cmd == "encre_blanche":
        need(1)
        code.append(number(args[0], 0, 199, "ligne"))
    elif cmd == "sol":
        # sol <ligne> <hauteur> [encre] : encre = couleur du sol (0-7), posee en colonne 0
        need(2, 3)
        row = number(args[0], 0, 199, "ligne")
        code += [row, number(args[1], 1, 200 - row, "hauteur"),
                 number(args[2], 0, 7, "encre (0 noir .. 7 blanc)") if len(args) > 2 else 255]
    elif cmd in ("afficher", "cls"):
        need(1, 2)
        mode = choice(args[0], MODES, "mode")
        speed = number(args[1], 1, 200, "vitesse") if len(args) > 1 else (4 if mode in ROW_MODES else 1)
        code += [mode, speed]
    elif cmd in ("fondu_sortie", "fondu_entree"):
        need(0, 1)
        code.append(number(args[0], 0, 250, "pause entre deux niveaux") if args else 0)
    elif cmd == "lettre":
        need(2)
        code += [choice(args[0], LETTERS, "lettre"), number(args[1], 0, 35, "colonne")]
    elif cmd == "fondre":
        need(2)
        col = number(args[0], 0, 35, "colonne")
        count = number(args[1], 1, 9, "nombre de lettres")
        if col + 4 * count > 40:
            raise ScriptError("fondre : les lettres depassent le bord droit")
        code += [col, count]
    elif cmd in ("santa", "mere"):
        need(2)
        poses = SANTA_POSES if cmd == "santa" else MERE_POSES
        code += [choice(args[0], poses, "pose"), number(args[1], 0, 39, "colonne")]
    elif cmd in ("santa_marche", "mere_marche"):
        need(2, 3)
        dest = number(args[0], 0, 39, "colonne d'arrivee")
        step = frames(args[1])
        if step > 255:
            raise ScriptError("%s : un pas dure au plus 255 images" % cmd)
        ploc = 0
        if len(args) == 3:
            if args[2] != "ploc":
                raise ScriptError("%s : 3e parametre possible : ploc" % cmd)
            ploc = 1
        code += [dest, step, ploc]
    elif cmd == "bulle":
        # bulle <colonne> <ligne> <largeur> <hauteur> <pointe> "<texte>" <lecture>
        need(7)
        b = dict(col=number(args[0], 0, 37, "colonne"),
                 row=number(args[1], 0, 175, "ligne"),
                 width=number(args[2], 1, 38, "largeur"),
                 height=number(args[3], 1, 20, "hauteur"),
                 text=plain_text(args[5].replace("\\n", "\n")))
        tail = args[4]
        b["tail_right"] = tail.endswith("d")
        if tail == "-":
            b["tail"] = gen_bubbles.NO_TAIL
        else:
            b["tail"] = number(tail.rstrip("gd"), 0, 39, "colonne de la pointe (ex. 22, 22g, 24d ou -)")
        problem = gen_bubbles.check(b)
        if problem:
            raise ScriptError("bulle : " + problem)
        try:
            gen_bubbles.wrap(b["text"], b["width"], b["height"])
        except ValueError as e:
            raise ScriptError("bulle : %s" % e)
        bubbles.append(b)
        n = frames(args[6])
        code += [len(bubbles) - 1, n & 255, n >> 8]
    return code


NEEDS_IMAGE = ("encre_blanche", "sol", "afficher", "fondu_entree")
DRAWS_ACTORS = ("santa", "santa_marche", "mere", "mere_marche")
DRAWS_ELVES = ("lutin", "lutin_course", "lutin_saut", "lutin_bond", "objet", "objet_course", "objet_saut")
DRAWS_INTRO = ("lettre", "logo")


def args_of(cmd, st):
    """Nom du logo d'une commande logo / logo_cache."""
    return st["args"][0]


def check_buffer(cmd, st):
    """La copie de l'image ($7800) recoit soit l'image (charger), soit les figures du Pere et de la
    Mere Noel, des lutins ou de l'intro (decompressees a leur premiere commande) : verifie que
    l'une ne gache pas l'autre.

    st["buf"] dit ce que contient la zone en ce point du script :
      "image"   : l'image chargee (st["shown"] : deja affichee ou non)
      "pere" / "mere" / "lutins" / "intro" : les sprites decompresses par engine.s (EnsureBlob) ;
      le Pere et la Mere Noel ont chacun leur bloc : celui qui n'y est pas reste immobile
      "abimee"  : l'image, mais une grande bulle a ecrit sa sauvegarde dans sa fin ($9400)
    st["santa"], st["mere"], st["logos"] : ce qui est a l'ecran et a besoin de la zone.
    st["decor"] : des lutins sur decor (lutin_chute) sont a l'ecran : la copie doit rester intacte,
    elle sert a redessiner le decor derriere eux.
    st["dead"] : donnees compressees dont la place a ete reprise par un tampon (main.s) : elles ne
    peuvent plus etre decompressees :
      fond_solo -> sauvegarde du Pere Noel, des sa premiere apparition
      fond_mere -> figures des lutins sur decor, des le premier lutin_chute
    st["fixed"] : logos places au-dessus de la ligne 96 : logo_cache ne peut pas les effacer.
    Un element deja dessine peut rester a l'ecran quand un autre prend la copie (Pere Noel puis
    lutins, logos puis Pere Noel) : il ne peut simplement plus etre redessine (ni efface, pour un
    logo) tant que la copie ne le contient plus."""
    # 1. une donnee dont la place a ete reprise ne peut plus servir
    need = None
    if cmd == "charger" and st["args"] and st["args"][0] in ("fond_solo", "fond_mere"):
        need = st["args"][0]
    elif (cmd in DRAWS_INTRO) and st["buf"] != "intro":
        need = "intro"
    elif (cmd in DRAWS_ACTORS or (cmd == "fondre" and st["santa"])) and st["buf"] not in ("pere", "mere"):
        need = "pere"
    if need in st["dead"]:
        raise ScriptError("%s : %s (voir main.s : les tampons qui prennent la place des donnees qui ne "
                          "servent plus)" % (cmd, {
                              "fond_solo": "l'image fond_solo compressee n'est plus disponible, sa place sert "
                                           "maintenant a la sauvegarde du decor sous le Pere Noel",
                              "fond_mere": "l'image fond_mere compressee n'est plus disponible, sa place sert "
                                           "maintenant aux figures des lutins sur decor"}[need]))
    if cmd in ("santa", "santa_marche"):
        st["dead"]["fond_solo"] = True
    elif cmd == "lutin_chute":
        st["dead"]["fond_mere"] = True
    # la sauvegarde de la Mere Noel est dans la fin de la copie ($9300) : rien ne doit l'ecraser
    if st["mere"] and cmd == "charger":
        raise ScriptError("charger : cacher la Mere Noel avant (sa sauvegarde du decor est dans la copie "
                          "de l'image), ou changer d'ecran (fondu_sortie, cls)")
    if cmd == "bulle":
        a = st["args"]
        big = (int(a[2]) + 2) * ((int(a[3]) + 2) * 8 + (0 if a[4] == "-" else 8)) > gen_bubbles.SAVE1_SIZE
        if big and st["mere"]:
            raise ScriptError("bulle : trop grande pendant que la Mere Noel est a l'ecran (la fin de sa "
                              "sauvegarde irait sur celle de la Mere Noel, en $9300) : la reduire a 1024 "
                              "octets, (largeur + 2) x (hauteur + 2 + pointe) x 8")
        if big and st["logos"] - st["fixed"]:
            raise ScriptError("bulle : trop grande pendant qu'un logo est affiche (logo_cache reprend le "
                              "decor dans la copie, que la sauvegarde de la bulle abimerait)")
    # 2. la copie de l'image
    if st["decor"] and (cmd in DRAWS_ACTORS or cmd in DRAWS_ELVES or cmd in DRAWS_INTRO
                        or cmd in ("bulle", "fondre")):
        raise ScriptError("%s : pas pendant que des lutins tombent sur le decor (lutin_chute) : ils "
                          "ont besoin de la copie de l'image intacte ; les laisser sortir et faire "
                          "\"cls\" ou \"afficher\" avant" % cmd)
    if cmd == "lutin_chute":
        if st["buf"] != "image" or not st["shown"]:
            raise ScriptError("lutin_chute : les lutins tombent sur l'image chargee, affichee, et dont la "
                              "copie est intacte : faire \"charger <image>\" puis \"afficher\" (ou "
                              "fondu_entree) juste avant")
        if st["santa"] or st["mere"]:
            raise ScriptError("lutin_chute : cacher le Pere et la Mere Noel avant")
        st["decor"] = True
    if cmd == "charger":
        st["buf"], st["shown"] = "image", False
    elif cmd in NEEDS_IMAGE:
        if st["buf"] in ("pere", "mere", "lutins", "intro", "abimee"):
            raise ScriptError("%s : la copie de l'image a ete remplacee par %s ; refaire "
                              "\"charger <image>\" avant" % (cmd, {"lutins": "les lutins", "intro": "les lettres et les logos",
                                                              "abimee": "la sauvegarde d'une bulle",
                                                              "pere": "les figures du Pere Noel",
                                                              "mere": "les figures de la Mere Noel"}[st["buf"]]))
        if cmd in ("afficher", "fondu_entree"):
            st["shown"] = True
    elif (cmd in DRAWS_ACTORS or (cmd == "fondre" and st["santa"]) or cmd in DRAWS_ELVES
          or cmd in DRAWS_INTRO):
        new = ("lutins" if cmd in DRAWS_ELVES else "intro" if cmd in DRAWS_INTRO
               else "mere" if cmd in ("mere", "mere_marche") else "pere")
        who = {"lutins": "les lutins", "intro": "les lettres et les logos",
               "pere": "les figures du Pere Noel", "mere": "les figures de la Mere Noel"}[new]
        if st["buf"] == "image" and not st["shown"]:
            raise ScriptError("%s : %s prennent la place de la copie de l'image ; afficher l'image "
                              "chargee avant (afficher ou fondu_entree)" % (cmd, who))
        if st["buf"] != new:
            # (ceux qui sont deja dessines peuvent rester, immobiles ; les lutins et les objets aussi,
            # s'ils n'ont ni couru ni saute et si une attente leur a laisse le temps d'etre dessines)
            busy = [w for w, on in (("des lutins", bool(ELVES) and new != "lutins"
                                     and (st["moving"] or not st["settled"])),) if on]
            if busy:
                raise ScriptError("%s : %s prennent la place de la copie de l'image, mais %s sont encore "
                                  "a l'ecran (les cacher avant ; ou, s'ils sont immobiles, attendre "
                                  "0.5s qu'ils soient dessines)" % (cmd, who, " et ".join(busy)))
        st["buf"] = new
    elif cmd == "logo_cache" and st["buf"] != "intro":
        raise ScriptError("logo_cache : la copie de l'image ne contient plus le decor ; cacher les logos "
                          "avant les commandes qui la remplacent")
    elif cmd == "logo_cache" and args_of(cmd, st) in st["fixed"]:
        raise ScriptError("logo_cache : ce logo est au-dessus de la ligne 96, la copie de l'image n'y a "
                          "pas le decor (elle contient l'intro) : il reste jusqu'au prochain ecran")
    elif cmd == "bulle":
        # la fin de la sauvegarde d'une grande bulle va dans la fin de la copie de l'image ($9400)
        if st["buf"] == "image":
            st["buf"] = "abimee"
    if cmd == "logo":
        st["logos"].add(args_of(cmd, st))
        if int(st["args"][2]) < gen_logos.intro_rows():
            st["fixed"].add(args_of(cmd, st))
    elif cmd == "logo_cache":
        st["logos"].discard(args_of(cmd, st))
    if cmd in DRAWS_ELVES or cmd in ("lutin_cache", "objet_cache"):
        st["settled"] = False
        if cmd.endswith(("_course", "_saut")):
            st["moving"] = True
    elif cmd == "bulle" or (cmd == "attendre" and frames(st["args"][0]) >= 25):
        st["settled"] = True
    if cmd in ("santa", "santa_marche"):
        st["santa"] = True
    elif cmd == "santa_cache":
        st["santa"] = False
    elif cmd in ("mere", "mere_marche"):
        st["mere"] = True
    elif cmd == "mere_cache":
        st["mere"] = False
    elif cmd in ("afficher", "cls", "fondu_sortie", "fondu_entree"):
        # l'ecran est redessine : le moteur oublie tout le monde (ScreenBegin)
        st["santa"] = st["mere"] = st["decor"] = st["moving"] = False
        st["logos"].clear()
        st["fixed"].clear()
        ELVES.clear()


def pack_scroll(texts):
    """Code les textes defilants sur 5 bits par caractere, lus par ScrGet (engine.s) :
    0 = fin, 1..30 = les 30 caracteres les plus frequents (table ScrollAlpha), 31 suivi de 7 bits =
    un autre caractere en clair. Les bits sont ranges poids fort d'abord.
    Retourne (alphabet, [octets de chaque texte])."""
    full = [t + " " * 38 for t in texts]
    count = {}
    for t in full:
        for c in t:
            count[c] = count.get(c, 0) + 1
    alpha = sorted(count, key=lambda c: (-count[c], c))[:30]
    packed = []
    for t in full:
        bits = []
        for c in t:
            if c in alpha:
                bits.append((alpha.index(c) + 1, 5))
            else:
                bits += [(31, 5), (ord(c), 7)]
        bits.append((0, 5))
        acc = "".join(format(v, "0%db" % n) for v, n in bits)
        acc += "0" * (-len(acc) % 8)
        packed.append([int(acc[k:k + 8], 2) for k in range(0, len(acc), 8)])
    return alpha, packed


def compile_script(path):
    """Compile tout demo.txt. Retourne (commandes, bulles, images, erreurs) ; chaque commande est
    (octets, numero de ligne, texte source), le texte est recopie en commentaire dans script.s.
    Toutes les erreurs sont collectees (pas d'arret a la premiere) pour les afficher ensemble."""
    out, bubbles, images, errors = [], [], [], []
    buf_state = {"buf": None, "shown": False, "santa": False, "mere": False, "logos": set(),
                 "decor": False, "dead": {}, "fixed": set(), "moving": False, "settled": True}
    del SCROLLS[:]
    del FONTS_USED[:]
    del SONGS_USED[:]
    SCROLL_NOW["text"] = None
    FONT_STATE["chars"] = None
    del JUMPS[:]
    del GROUNDS[:]
    LOADED["image"] = None
    LOADED["used"] = False
    ELVES.clear()
    for num, line in enumerate(open(path, encoding="utf-8"), 1):
        try:
            words = shlex.split(line, comments=True)
        except ValueError as e:
            errors.append("%s ligne %d : %s" % (os.path.basename(path), num, e))
            continue
        if not words:
            continue
        try:
            src = " ".join(w if " " not in w else "<texte>" for w in words)
            src = "".join(c for c in src if c not in "\"'#;\\")      # rien qui gene xa en commentaire
            out.append((compile_line(words, bubbles, images), num, src))
            buf_state["args"] = words[1:]
            check_buffer(words[0], buf_state)
        except ScriptError as e:
            errors.append("%s ligne %d : %s" % (os.path.basename(path), num, e))
    if not out or out[-1][0][0] != OP["fin"]:
        out.append(([OP["fin"]], 0, "fin (ajoutee)"))
    return out, bubbles, images, errors


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    script = os.path.join(ROOT, "demo.txt")
    if "--script" in sys.argv:
        script = sys.argv[sys.argv.index("--script") + 1]
        args.remove(script)
    rom_path = args[0] if args else os.path.join(os.environ.get("OSDK", ""), "Roms", "basic11b.rom")

    code, bubbles, images, errors = compile_script(script)
    if errors:
        print("\n".join(errors))
        sys.exit(1)
    lines = ["; Fichier genere par tools/gen_script.py depuis %s" % os.path.basename(script),
             "; Ne pas modifier a la main : modifier le script puis relancer la compilation.",
             "\t.text", "_Script"]
    size = 0
    for bytes_, num, src in code:
        lines.append("\t.byt %s\t\t; %d: %s" % (",".join(str(b) for b in bytes_), num,
                                               src.encode("ascii", "replace").decode()))
        size += len(bytes_)
    # textes de defilement : suivis de 38 espaces (le texte sort de l'ecran avant de recommencer),
    # codes sur 5 bits (voir pack_scroll)
    alpha, packed = pack_scroll(SCROLLS)
    lines.append("_ScrollTextLo\t.byt " + (",".join("<ScrollText_%d" % i for i in range(len(SCROLLS))) or "0"))
    lines.append("_ScrollTextHi\t.byt " + (",".join(">ScrollText_%d" % i for i in range(len(SCROLLS))) or "0"))
    lines.append("ScrollAlpha\t.byt " + (",".join(str(ord(c)) for c in alpha) or "0")
                 + "\t; caracteres des codes 1 a %d" % len(alpha))
    for i, data in enumerate(packed):
        lines.append("ScrollText_%d\t\t; %d caracteres -> %d octets"
                     % (i, len(SCROLLS[i]) + 38, len(data)))
        for k in range(0, len(data), 32):
            lines.append("\t.byt " + ",".join(str(b) for b in data[k:k + 32]))
    lines.append("_JumpLo\t.byt " + (",".join("<JumpTable_%d" % i for i in range(len(JUMPS))) or "0"))
    lines.append("_JumpHi\t.byt " + (",".join(">JumpTable_%d" % i for i in range(len(JUMPS))) or "0"))
    for i, table in enumerate(JUMPS):
        lines.append("JumpTable_%d" % i)
        for k in range(0, len(table), 32):
            lines.append("\t.byt " + ",".join(str(b) for b in table[k:k + 32]))
    lines.append("_GroundLo\t.byt " + (",".join("<GroundTable_%d" % i for i in range(len(GROUNDS))) or "0"))
    lines.append("_GroundHi\t.byt " + (",".join(">GroundTable_%d" % i for i in range(len(GROUNDS))) or "0"))
    for i, table in enumerate(GROUNDS):
        lines.append("GroundTable_%d\t\t; sol des lutins sur decor, colonnes -8 a 39" % i)
        for k in range(0, len(table), 24):
            lines.append("\t.byt " + ",".join(str(b) for b in table[k:k + 24]))
    lines.append("_ScriptImages")
    lines.append("\t.word " + (",".join(IMAGES[n] for n in images) if images else "0"))
    with open(DST, "w", newline="\n") as f:
        f.write("\n".join(lines) + "\n")
    print("datas/script.s : %d commandes, %d octets, %d bulle(s)" % (len(code), size, len(bubbles)))
    try:
        # tous les morceaux du dossier vont dans la demo : d'abord ceux que le script appelle, dans
        # l'ordre de leur premier appel (leurs numeros), puis les autres, prets pour la suite
        gen_songs.generate(SONGS_USED + [n for n in gen_songs.song_names() if n not in SONGS_USED])
        gen_fonts.generate(FONTS_USED)
        gen_bubbles.generate(bubbles, rom_path)
    except ValueError as e:
        print("%s : %s" % (os.path.basename(script), e))
        sys.exit(1)


if __name__ == "__main__":
    main()
