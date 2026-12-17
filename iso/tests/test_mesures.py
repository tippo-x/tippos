#!/usr/bin/env python3
"""Une seule définition des rayons, du verre et des liserés (build_files/mesures.py) : kwinrc, darklyrc et le QML doivent dire la même chose."""
import glob, os, re, shutil, subprocess, sys, tempfile
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."); sys.path.insert(0, f"{R}/build_files"); sys.dont_write_bytecode = True
import mesures as M
fautes = []; lire = lambda f: open(f"{R}/{f}", encoding="utf-8").read()
def vaut(f, cle, v):
    for n in re.findall(rf"(?m)^{cle}=(.*)$", lire(f)) or ["absent"]:
        if n != str(v): fautes.append(f"{f} : {cle}={n}, attendu {v}")
K, D = "system_files/etc/xdg/kwinrc", "system_files/etc/xdg/darklyrc"
for cle, v in (("TopCornerRadius", M.FENETRE), ("BottomCornerRadius", M.FENETRE), ("MenuCornerRadius", M.MENU), ("DockCornerRadius", M.DOCK)): vaut(K, cle, v)
for cle, v in (("CornerRadius", M.MENU), ("ToolBarOpacity", M.VERRE), ("MenuBarOpacity", M.VERRE), ("TabBarOpacity", M.VERRE), ("DolphinSidebarOpacity", M.VERRE), ("DolphinViewOpacity", M.VUE), ("DrawHighlight", "false")): vaut(D, cle, v)
if "OtherCornerRadius" in lire(D): fautes.append(f"{D} : OtherCornerRadius est plafonné à 8 par KDE, le rayon vient de mesures.py")
FOND = f'color: "transparent"; background: Rectangle {{ color: Qt.alpha(systeme.window, .{M.VERRE}) }}'
for f in glob.glob(f"{R}/build_files/applis/*/Main.qml") + [f"{R}/build_files/bienvenue/Main.qml"]:
    if FOND not in open(f, encoding="utf-8").read(): fautes.append(f"{os.path.relpath(f, R)} : le fond de la fenêtre n'est pas celui de la barre de titre ({FOND})")
if f"radius: {M.FENETRE} *" not in lire("build_files/vue.py"): fautes.append("vue.py : arrondi des vignettes différent de celui des fenêtres")
# Sans mesures.py, l'image garderait les coins de KDE : il doit être copié dans l'étape « composants », et son absence doit se dire, jamais passer en silence
etape = lire("Containerfile").split("AS composants", 1)[1].split("RUN bash /ctx/composants.sh")[0]
if "build_files/mesures.py" not in etape: fautes.append("Containerfile : mesures.py n'est pas copié dans l'étape « composants »")
C = lire("build_files/composants.sh")
for s in ("boutons-fenetre.py", "verre.py"):
    if not re.search(rf'python3 /ctx/{s} "\$PWD" \|\| alerte "', C): fautes.append(f"composants.sh : un échec de {s} ne donne plus d'avertissement")
    with tempfile.TemporaryDirectory() as d:
        shutil.copy(f"{R}/build_files/{s}", d); r = subprocess.run([sys.executable, "-B", f"{d}/{s}", d], capture_output=True, text=True, encoding="utf-8", env={**os.environ, "PYTHONUTF8": "1"})
        if r.returncode == 0 or "::warning" not in r.stdout or "mesures.py" not in r.stdout: fautes.append(f"{s} : l'absence de mesures.py passe en silence")
# Panneaux : une pièce livrée sans celle dont elle se sert, et le panneau ne s'ouvre plus du tout (vu avec le presse-papiers)
p = lire("build_files/panneaux.py"); pieces = dict(re.findall(r'P\["(Tip\w+)"\] = \'\'\'(.*?)\'\'\'', p, re.S))
for liste in re.findall(r'(?:BASE|noms) = "(Tip[^"]+)"', p):
    for n in liste.split():
        for m in set(re.findall(r"\b(Tip[A-Z]\w+) \{", pieces.get(n, ""))) - set(liste.split()): fautes.append(f"panneaux.py : {n} se sert de {m}, absent de la même liste")
# Une application : l'apostrophe droite trahit un texte non relu
for f in glob.glob(f"{R}/build_files/applis/**/*.qml", recursive=True):
    for n, l in enumerate(open(f, encoding="utf-8"), 1):
        if not l.lstrip().startswith("//") and re.search(r'"[^"]*[a-zà-ÿ]\'[a-zà-ÿ][^"]*"', l): fautes.append(f"{os.path.relpath(f, R)}:{n} : apostrophe droite dans un texte")
print("\n".join(fautes) or "mesures : une seule définition partout"); sys.exit(bool(fautes))
