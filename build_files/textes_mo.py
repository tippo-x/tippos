"""Lire et réécrire les traductions d'un programme (.mo), pour changer un nom ou une phrase sans le recompiler."""
import gettext, os, struct
def catalogue(p):
    with open(p, "rb") as h: return dict(gettext.GNUTranslations(h)._catalog)
def ecrire_mo(p, c, PLURIELS={}):
    brut = {}
    for k, v in c.items():                                             # les pluriels sont rangés (texte, rang) : les regrouper
        if isinstance(k, tuple): brut.setdefault(k[0], {})[k[1]] = v
        else: brut[k] = v
    L = sorted(((k + ("\0" + PLURIELS.get(k, k) if isinstance(v, dict) else "")).encode(), ("\0".join(v[i] for i in sorted(v)) if isinstance(v, dict) else v).encode()) for k, v in brut.items())
    n = len(L); o = 28 + 16 * n; a, b, corps = [], [], b""
    for k, _ in L: a += [len(k), o + len(corps)]; corps += k + b"\0"
    for _, v in L: b += [len(v), o + len(corps)]; corps += v + b"\0"
    os.makedirs(os.path.dirname(p), exist_ok=True)
    open(p, "wb").write(struct.pack("<7I", 0x950412DE, 0, n, 28, 28 + 8 * n, 0, 0) + struct.pack(f"<{2*n}I", *a) + struct.pack(f"<{2*n}I", *b) + corps)
def pluriels(p):                                                       # le second texte anglais (« %d apps ») est perdu par gettext.py : le relire
    d = open(p, "rb").read(); n, o = struct.unpack_from("<2I", d, 8); r = {}
    for i in range(n):
        l, q = struct.unpack_from("<2I", d, o + 8 * i); k = d[q:q + l].decode()
        if "\0" in k: r[k.split("\0")[0]] = k.split("\0", 1)[1]
    return r
