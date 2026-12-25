"""Compresseur de la demo (remplace FilePack d'OSDK) : LZ a analyse optimale, longueurs en Elias-gamma.

Decompresse par Unpack (unpack.s), qui remplace file_unpack de la bibliotheque OSDK.

Format :
  2 octets : taille decompressee (poids faible, poids fort)
  puis une suite de jetons. Les bits de controle sont pris 8 par 8 dans des octets du flux, lus
  au moment ou il en faut (poids fort d'abord) ; les octets "en clair" (litteraux, bas des
  distances) suivent dans le flux la ou ils viennent.
    bit 0              : un litteral : 1 octet en clair, recopie tel quel
    bit 1              : une copie de ce qui a deja ete decompresse :
        gamma(h)       : h = (distance - 1) / 256 + 1
        1 octet        : (distance - 1) mod 256
        gamma(n)       : longueur = n + 1 (2 au minimum)
  gamma(n), n >= 1 : k bits a 0, puis les k+1 bits de n (le premier vaut toujours 1).
  La decompression s'arrete quand la taille annoncee est atteinte.

L'analyse optimale (programmation dynamique de la fin vers le debut) choisit, pour chaque
position, le decoupage en litteraux et copies qui coute le moins de bits jusqu'a la fin.

Usage : python tools/pack.py entree.bin sortie.s Etiquette [--coupure N]   (ecrit aussi sortie.pak)
        --coupure N : aucune copie ne chevauche la position N (decompression partielle : UnpackPart)
        python tools/pack.py --test entree.bin                 (compresse, verifie, affiche la taille)
"""
import os
import sys

MAX_CAND = 160          # distances examinees par position (les plus proches d'abord)
MAX_DIST = 0xFFFF


def gamma_bits(n):
    return 2 * n.bit_length() - 1


def match_len(data, i, j, limit):
    """Longueur commune de data[i:] et data[j:] (j < i, recouvrement permis), au plus limit."""
    lo, hi = 0, limit
    # recherche dichotomique sur l'egalite des tranches : chaque comparaison est faite en C
    while lo < hi:
        mid = (lo + hi + 1) // 2
        if data[i:i + mid] == data[j:j + mid]:
            lo = mid
        else:
            hi = mid - 1
    return lo


def find_matches(data):
    """Pour chaque position : liste de (longueur max, distance), distances croissantes, chaque
    entree plus longue que la precedente (une distance plus lointaine ne sert que si elle va
    plus loin)."""
    n = len(data)
    heads = {}
    out = []
    for i in range(n):
        cands = []
        if i + 1 < n:
            key = data[i:i + 2]
            lst = heads.get(key)
            if lst:
                best = 1
                for j in reversed(lst[-MAX_CAND:]):
                    d = i - j
                    if d > MAX_DIST:
                        break
                    if i + best >= n:
                        break
                    if data[j + best] != data[i + best]:
                        continue            # ne peut pas faire mieux que la meilleure deja trouvee
                    L = match_len(data, i, j, n - i)
                    if L > best:
                        cands.append((L, d))
                        best = L
                        if i + L >= n:
                            break
            heads.setdefault(key, []).append(i)
        out.append(cands)
    return out


def compress(data, cuts=()):
    """cuts : positions qu'aucune copie ne doit chevaucher (pour UnpackPart, qui s'arrete a l'une
    d'elles : la decompression partielle tombe alors juste)."""
    data = bytes(data)
    n = len(data)
    matches = find_matches(data)
    INF = 1 << 60
    cost = [INF] * (n + 1)
    choice = [None] * (n + 1)
    cost[n] = 0
    for i in range(n - 1, -1, -1):
        best = cost[i + 1] + 9
        ch = None
        prev = 1
        for L, d in matches[i]:
            obits = 1 + gamma_bits((d - 1) // 256 + 1) + 8
            # longueurs prev+1 .. L avec cette distance (les longues : quelques valeurs suffisent)
            lens = range(prev + 1, L + 1) if L - prev <= 48 else \
                list(range(prev + 1, prev + 33)) + list(range(L - 16, L + 1))
            for ln in lens:
                if any(i < cut < i + ln for cut in cuts):
                    break
                c = obits + gamma_bits(ln - 1) + cost[i + ln]
                if c < best:
                    best, ch = c, (ln, d)
            prev = L
        cost[i] = best
        choice[i] = ch
    # ecriture
    out = bytearray([n & 255, n >> 8])
    state = {"pos": None, "nb": 0}

    def bit(b):
        if state["nb"] == 0:
            state["pos"] = len(out)
            out.append(0)
            state["nb"] = 8
        state["nb"] -= 1
        if b:
            out[state["pos"]] |= 1 << state["nb"]

    def gamma(v):
        k = v.bit_length() - 1
        for _ in range(k):
            bit(0)
        for s in range(k, -1, -1):
            bit((v >> s) & 1)

    i = 0
    while i < n:
        ch = choice[i]
        if ch is None:
            bit(0)
            out.append(data[i])
            i += 1
        else:
            ln, d = ch
            bit(1)
            gamma((d - 1) // 256 + 1)
            out.append((d - 1) & 255)
            gamma(ln - 1)
            i += ln
    return bytes(out)


def decompress(src):
    """Decompresseur de reference (meme algorithme que unpack.s)."""
    n = src[0] | src[1] << 8
    p = 2
    st = {"bb": 0, "nb": 0}
    out = bytearray()

    def bit():
        nonlocal p
        if st["nb"] == 0:
            st["bb"] = src[p]
            p += 1
            st["nb"] = 8
        st["nb"] -= 1
        return (st["bb"] >> st["nb"]) & 1

    def gamma():
        k = 0
        while bit() == 0:
            k += 1
        v = 1
        for _ in range(k):
            v = v * 2 + bit()
        return v

    while len(out) < n:
        if bit() == 0:
            out.append(src[p])
            p += 1
        else:
            h = gamma()
            d = ((h - 1) << 8 | src[p]) + 1
            p += 1
            ln = gamma() + 1
            for _ in range(ln):
                out.append(out[-d])
    return bytes(out)


def write_s(packed, path, label, source):
    with open(path, "w", newline="\n") as f:
        f.write("; Fichier genere par tools/pack.py depuis %s - ne pas modifier a la main\n" % source)
        f.write("\t.text\n%s\t\t; %d octets compresses\n" % (label, len(packed)))
        for k in range(0, len(packed), 32):
            f.write("\t.byt " + ",".join("$%02X" % b for b in packed[k:k + 32]) + "\n")


def main():
    if sys.argv[1] == "--test":
        raw = open(sys.argv[2], "rb").read()
        packed = compress(raw)
        assert decompress(packed) == raw
        print("%s : %d -> %d octets" % (os.path.basename(sys.argv[2]), len(raw), len(packed)))
        return
    src, dst, label = sys.argv[1:4]
    cuts = [int(sys.argv[i + 1]) for i, a in enumerate(sys.argv) if a == "--coupure"]
    raw = open(src, "rb").read()
    packed = compress(raw, cuts)
    if decompress(packed) != raw:
        raise SystemExit("pack.py : erreur interne, la decompression ne redonne pas %s" % src)
    open(os.path.splitext(dst)[0] + ".pak", "wb").write(packed)
    write_s(packed, dst, label, os.path.basename(src))
    print("%s : %d -> %d octets (%s)" % (os.path.basename(src), len(raw), len(packed), label))


if __name__ == "__main__":
    main()
