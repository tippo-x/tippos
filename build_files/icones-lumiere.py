"""Donne aux icônes d'applis du thème Colloid (Firefox, Steam, Discord…) la forme et la lumière des icônes TippOS, pour qu'elles se ressemblent toutes côte à côte.
  icones-lumiere.py <dossier du thème>      Les dessins ne changent pas : même forme de fond, rien ne dépasse, un reflet en haut et un liseré."""
import glob, math, os, re, sys
def ellipse(n, r, c=32, pas=96):
    q = []
    for i in range(pas):
        a = 2 * math.pi * i / pas; ca, sa = math.cos(a), math.sin(a)
        q.append((c + r * math.copysign(abs(ca) ** (2 / n), ca), c + r * math.copysign(abs(sa) ** (2 / n), sa)))
    return "M" + "L".join(f"{x:.2f},{y:.2f}" for x, y in q) + "Z"
FORME, DEDANS = ellipse(4.6, 28.5), ellipse(4.6, 28.0); faits = 0
for f in glob.glob(f"{sys.argv[1]}/apps/scalable/*.svg"):
    if os.path.islink(f): continue
    s = open(f, encoding="utf-8", errors="replace").read()
    m = re.match(r"(.*?<svg\b[^>]*>)(.*)</svg>\s*$", s, re.S); r = re.search(r"<rect\b[^>]*>", s)
    if not m or not r or "tippos" in s: continue
    v = re.search(r'viewBox="0 0 ([\d.]+) ', m[1]); k = (float(v[1]) if v else 64) / 64
    nb = lambda c: float((re.search(rf'\b{c}="([\d.]+)"', r[0]) or [0, "0"])[1]) / k
    if not (55 < nb("width") < 57 and 55 < nb("height") < 57 and 3 < nb("x") < 5): continue      # seulement les icônes posées sur le carré arrondi de Colloid
    tete, corps = m[1], m[2]; i = re.match(r"\s*<image\b.*?/>", corps, re.S); ombre, corps = (i[0], corps[i.end():]) if i else ("", corps)
    t = f' transform="scale({k:.6f})"' if abs(k - 1) > 1e-6 else ""
    e = 57.4 / 56; c = 32 * k
    open(f, "w", encoding="utf-8").write(f'''{tete}{ombre}<defs><mask id="tipposm" maskUnits="userSpaceOnUse" x="0" y="0" width="{64*k:.3f}" height="{64*k:.3f}"><path d="{FORME}" fill="#fff"{t}/></mask>
<linearGradient id="tipposr" x1="32" y1="3" x2="32" y2="61" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="#fff" stop-opacity=".75"/><stop offset=".35" stop-color="#fff" stop-opacity=".12"/><stop offset="1" stop-color="#fff" stop-opacity=".22"/></linearGradient>
<radialGradient id="tipposl" cx="32" cy="2" r="40" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="#fff" stop-opacity=".30"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient></defs>
<g mask="url(#tipposm)"><g transform="translate({c:.4f} {c:.4f}) scale({e:.5f}) translate({-c:.4f} {-c:.4f})">{corps}</g></g><g{t}><path d="{FORME}" fill="url(#tipposl)"/><path d="{DEDANS}" fill="none" stroke="url(#tipposr)" stroke-width="1.1"/></g></svg>
'''); faits += 1
print(f"{faits} icônes mises à la lumière de TippOS"); sys.exit(faits < 500)
