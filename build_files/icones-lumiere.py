"""Donne aux icônes d'applis du thème Colloid (Firefox, Steam, Discord…) la forme et la lumière des icônes TippOS, pour qu'elles se ressemblent toutes côte à côte.
  icones-lumiere.py <dossier du thème>      Les dessins ne changent pas : même carré arrondi, rien ne dépasse, même arête claire et même ombre."""
import glob, os, re, sys
X, L, R = 3.5, 57, 15.39      # la tuile TippOS sur une grille de 64 ; R : 27 % du côté
def arete(e):                 # le croissant clair entre la tuile et la même tuile descendue de e
    a = f"a{R} {R} 0 0"; h = L - 2 * R
    return f"M{X} {X+R:.2f}{a} 1 {R} {-R}h{h:.2f}{a} 1 {R} {R}v{e}{a} 0 {-R} {-R}h{-h:.2f}{a} 0 {-R} {R}z"
OMBRE = "".join(f'<rect x="{X-d:.1f}" y="{X-d+1.7:.1f}" width="{L+2*d:.1f}" height="{L+2*d:.1f}" rx="{R+d:.2f}" fill-opacity="{o}"/>' for d, o in ((1.8, .05), (1, .06), (.2, .09)))
STEAM = """<defs><linearGradient id="tpn" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#2a3f66"/><stop offset="1" stop-color="#111c33"/></linearGradient>
<linearGradient id="tpb" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#2a7bd6"/><stop offset="1" stop-color="#1955aa"/></linearGradient><clipPath id="tpr"><circle cx="32" cy="32" r="20.5"/></clipPath></defs>
<rect width="64" height="64" fill="url(#tpn)"/><circle cx="32" cy="32" r="20.5" fill="url(#tpb)"/><g clip-path="url(#tpr)"><path transform="translate(7.43 6.26) scale(.78)" fill="#fff" d="@"/></g>"""
prets = []      # d'abord tout calculer, n'écrire qu'à la fin : jamais un thème à moitié refait
for f in glob.glob(f"{sys.argv[1]}/apps/scalable/*.svg"):
    if os.path.islink(f): continue
    s = open(f, encoding="utf-8", errors="replace").read()
    m = re.match(r"(.*?<svg\b[^>]*>)(.*)</svg>\s*$", s, re.S); r = re.search(r"<rect\b[^>]*>", s)
    if not m or not r or "tippos" in s: continue
    v = re.search(r'viewBox="0 0 ([\d.]+) ', m[1]); k = (float(v[1]) if v else 64) / 64
    nb = lambda c: float((re.search(rf'\b{c}="([\d.]+)"', r[0]) or [0, "0"])[1]) / k
    if not (55 < nb("width") < 57 and 55 < nb("height") < 57 and 3 < nb("x") < 5): continue      # seulement les icônes posées sur le carré arrondi de Colloid
    tete, corps = m[1], m[2]; i = re.match(r"\s*<image\b.*?/>", corps, re.S)
    if i: corps = corps[i.end():]                                                                # l'ombre en image de Colloid : remplacée par la nôtre
    if os.path.basename(f) == "steam.svg":                                                       # son dessin sortait de la tuile par la gauche : posé dans un rond, comme Chrome
        d = re.search(r'<path d="(M41 15\.5[^"]+)"', corps)
        if d: corps = STEAM.replace("@", d[1])
    t = f' transform="scale({k:.6f})"' if abs(k - 1) > 1e-6 else ""
    e = 57.4 / 56; c = 32 * k
    prets.append((f, f'''{tete}<g fill="#000014"{t}>{OMBRE}</g><defs><mask id="tipposm" maskUnits="userSpaceOnUse" x="0" y="0" width="{64*k:.3f}" height="{64*k:.3f}"><rect x="{X}" y="{X}" width="{L}" height="{L}" rx="{R}" fill="#fff"{t}/></mask></defs>
<g mask="url(#tipposm)"><g transform="translate({c:.4f} {c:.4f}) scale({e:.5f}) translate({-c:.4f} {-c:.4f})">{corps}</g></g><path d="{arete(1.2)}" fill="#fff" fill-opacity=".35"{t}/></svg>
'''))
if len(prets) < 500: sys.exit(f"seulement {len(prets)} icônes reconnues, thème laissé tel quel")
for f, s in prets: open(f, "w", encoding="utf-8").write(s)
print(f"{len(prets)} icônes mises à la lumière de TippOS")
