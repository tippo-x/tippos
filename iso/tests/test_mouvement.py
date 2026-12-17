#!/usr/bin/env python3
"""Une seule règle de mouvement (system_files/usr/share/kwin/effects/tippos_fenetres) : pas de durée écrite à la main ailleurs, pas de deuxième effet sur les mêmes fenêtres."""
import glob, os, re, sys
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."); fautes = []
lire = lambda f: open(f, encoding="utf-8").read()
r = lire(f"{R}/system_files/etc/xdg/kwinrc")
for e in ("scale", "fadingpopups", "slidingpopups", "slidingnotifications", "login", "logout", "maximize", "squash", "dialogparent"):
    if f"\n{e}Enabled=false" not in r: fautes.append(f"kwinrc : l'effet {e} referait le travail de tippos_fenetres")
for e in ("tippos_fenetres", "magiclamp"):
    if f"\n{e}Enabled=true" not in r: fautes.append(f"kwinrc : l'effet {e} n'est pas chargé")
js = lire(f"{R}/system_files/usr/share/kwin/effects/tippos_fenetres/contents/code/main.js")
if "const OUVERTURE = 200, FERMETURE = 120, GLISSEMENT = 8;" not in js: fautes.append("tippos_fenetres : la règle a changé ; l'aligner avec Systeme.entree / Systeme.sortie (applis) et Kirigami.Units")
# Boucles d'attente (500 ms et plus), rebond du Dock au lancement, secousse du mot de passe refusé : des gestes à part, pas des ouvertures
PERMIS = re.compile(r"decalage|property: \"scale\"; to: 1|icon\.height \* \.20|to: 0; duration: 260|PauseAnimation \{ duration: 90 \}")
for f in glob.glob(f"{R}/build_files/**/*.qml", recursive=True) + glob.glob(f"{R}/build_files/*.py") + glob.glob(f"{R}/system_files/**/*.qml", recursive=True):
    for n, l in enumerate(lire(f).split("\n"), 1):
        for d in re.findall(r"\bduration: (\d+)\b", l):
            if 1 < int(d) < 500 and not PERMIS.search(l): fautes.append(f"{os.path.relpath(f, R)}:{n} : durée écrite à la main ({d} ms)")
print("\n".join(fautes) or "mouvement : une seule règle partout"); sys.exit(bool(fautes))
