"""Verifie apres la compilation :
  - que le programme (code et donnees ; plus de pile C) finit avant la copie de l'image ($7800,
    utilisee par charger / afficher / fondu_entree). Lit build/symbols ;
  - que chaque tampon qui prend la place de donnees compressees devenues inutiles (SANTA_SAVE,
    MERE_SAVE, DECOR_FRAMES : voir main.s) y tient. Si une image change et se compresse mieux,
    la place peut devenir trop petite."""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import memoire  # noqa: E402

IMAGE_BUF = memoire.IMAGE_BUF
ROOT = os.path.join(os.path.dirname(__file__), "..")

sym = {}
for line in open(os.path.join(ROOT, "build", "symbols")):
    parts = line.split()
    if len(parts) == 2:
        sym[parts[1]] = int(parts[0], 16)
# le programme finit a _FinProgramme ; la suite (les polices, datas/fonts.s) est chargee dans la
# copie de l'image : elle ne sert qu'au debut et ne doit pas en depasser la fin
end = sym.get("_FinProgramme", sym.get("osdk_end"))
if end is None:
    print("check_mem : _FinProgramme / osdk_end introuvable dans build/symbols")
    sys.exit(1)
if sym.get("osdk_end", 0) > memoire.IMAGE_END:
    print("== ERREUR == les donnees du demarrage finissent en $%04X, apres la copie de l'image ($%04X)"
          % (sym["osdk_end"], memoire.IMAGE_END))
    sys.exit(1)
if end > IMAGE_BUF:
    print("== ERREUR == le programme finit en $%04X : il deborde sur la copie de l'image ($%04X)"
          % (end, IMAGE_BUF))
    sys.exit(1)
for buf, (data, need) in memoire.SAVE_IN.items():
    have = os.path.getsize(os.path.join(ROOT, "datas", data + ".pak"))
    if have < need:
        print("== ERREUR == %s (%d octets) doit prendre la place de datas/%s compresse, qui ne fait que "
              "%d octets" % (buf, need, data, have))
        sys.exit(1)
print("Memoire : programme jusqu'a $%04X, reste %d octets avant la copie de l'image ($%04X)"
      % (end, IMAGE_BUF - end, IMAGE_BUF))
