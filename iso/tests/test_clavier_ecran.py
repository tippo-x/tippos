#!/usr/bin/env python3
"""Le clavier à l'écran reste sur les écrans tactiles, s'en va des autres PC, et ne touche jamais à la saisie japonaise."""
import os, subprocess, tempfile
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."); n = 0
def sur(x, quoi):
    global n; n += 1; assert x, quoi
with tempfile.TemporaryDirectory() as t:
    B = f"{t}/bin"; os.makedirs(B)
    # clavier à l'écran : fausses entrées du noyau, vrai programme
    s = open(f"{R}/system_files/usr/bin/tippos-clavier", encoding="utf-8").read().replace("/sys/class/input/input*", f"{t}/entrees/input*"); P = f"{t}/clavier.py"; open(P, "w", encoding="utf-8").write(s)
    open(f"{B}/kreadconfig6", "w").write(f"#!/bin/sh\ncat {t}/valeur 2>/dev/null\n"); open(f"{B}/kwriteconfig6", "w").write(f'#!/bin/sh\nfor x; do :; done; echo "ecrit:$x" > {t}/ecrit\n'); [os.chmod(f"{B}/{x}", 0o755) for x in ("kreadconfig6", "kwriteconfig6")]
    def alleger(valeur, entrees):
        subprocess.run(["rm", "-rf", f"{t}/entrees", f"{t}/ecrit"]); open(f"{t}/valeur", "w").write(valeur)
        for i, (p, m) in enumerate(entrees): d = f"{t}/entrees/input{i}/capabilities"; os.makedirs(d); open(f"{d}/../properties", "w").write(p); open(f"{d}/abs", "w").write(m)
        subprocess.run(["python3", "-B", P, "alleger"], check=True, env={**os.environ, "HOME": t, "PATH": f"{B}:{os.environ['PATH']}"}); return open(f"{t}/ecrit").read().strip() if os.path.exists(f"{t}/ecrit") else None
    KDE, FCITX = "/usr/share/applications/org.kde.plasma.keyboard.desktop", "/usr/share/applications/org.fcitx.Fcitx5.desktop"
    tactile, pave, souris = ("2", "273800000000003"), ("5", "2e0800000000003"), ("0", "0")
    sur(alleger("", [souris, pave]) == "ecrit:", "PC sans écran tactile : retiré"); sur(alleger(KDE, [pave]) == "ecrit:", "ancien compte : retiré"); sur(alleger("", [souris, tactile]) == f"ecrit:{KDE}", "écran tactile : gardé")
    sur(alleger(FCITX, [souris]) is None, "japonais : intact"); sur(alleger("", []) == "ecrit:", "aucune entrée")
print(f"clavier-ecran : {n} vérifications réussies")
