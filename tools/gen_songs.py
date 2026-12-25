"""Rassemble les partitions du dossier musiques\\ -> datas/songs.s

Chaque fichier musiques\\<nom>.s est un morceau, appele <nom> dans le script (musique <nom>).
Il contient les lignes de la partition (.byt note_melodie, note_basse, duree ; fin par .byt 0,0,0)
et une ligne d'enveloppe :
    ; enveloppe <attaque melodie> <plancher melodie> <attaque basse> <plancher basse> <vitesse>
(volumes 0-15 ; une baisse de volume toutes les <vitesse> images). Sans cette ligne : 15 5 12 4 3.

Les noms de notes (N_A1 .. N_C6, N_xx, N_OFF) sont definis dans music.s. Les #define d'un morceau
(durees...) sont communs a tous : leur donner des noms differents d'un morceau a l'autre.
"""
import os
import re

ROOT = os.path.join(os.path.dirname(__file__), "..")
SRC = os.path.join(ROOT, "musiques")
DST = os.path.join(ROOT, "datas", "songs.s")
DEFAULT_ENVELOPE = [15, 5, 12, 4, 3]


def song_names():
    """Noms des morceaux, dans l'ordre de la table (ordre alphabetique)."""
    return sorted(f[:-2] for f in os.listdir(SRC) if f.endswith(".s") and re.fullmatch(r"\w+", f[:-2]))


def generate(used=None):
    """Ecrit datas/songs.s avec les morceaux used (ceux que le script appelle, dans cet ordre ;
    sans liste : tous ceux du dossier). Le morceau 0 est celui de "musique on" au demarrage."""
    names = song_names() if used is None else (list(used) or song_names()[:1])
    if not names:
        raise ValueError("aucun morceau dans le dossier musiques")
    envelopes, bodies = [], []
    for name in names:
        text = open(os.path.join(SRC, name + ".s"), encoding="latin-1").read()
        env = DEFAULT_ENVELOPE
        m = re.search(r"^;\s*enveloppe\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)", text, re.M)
        if m:
            env = [int(x) for x in m.groups()]
            if any(v > 15 for v in env[:4]) or not 1 <= env[4] <= 255:
                raise ValueError("musiques\\%s.s : enveloppe invalide %s" % (name, env))
        envelopes.append(env)
        bodies.append("\nSong_%s\t\t\t; musiques\\%s.s\n%s" % (name, name, text))

    out = ["; Fichier genere par tools/gen_songs.py a partir du dossier musiques\\ - ne pas modifier",
           "\t.text",
           "; morceaux : " + ", ".join("%d %s" % (i, n) for i, n in enumerate(names)),
           "MusicSongLo\t.byt " + ",".join("<Song_%s" % n for n in names),
           "MusicSongHi\t.byt " + ",".join(">Song_%s" % n for n in names)]
    for k, label in enumerate(["MusicAttA", "MusicFloorA", "MusicAttB", "MusicFloorB", "MusicSpeed"]):
        out.append("%s\t.byt %s" % (label, ",".join(str(e[k]) for e in envelopes)))
    with open(DST, "w", newline="\n") as f:
        f.write("\n".join(out) + "\n" + "\n".join(bodies) + "\n")
    print("datas/songs.s : %s" % ", ".join(names))
    return names


if __name__ == "__main__":
    generate()
