#!/usr/bin/env python3
"""Ce que le lecteur d'écran dit en tabulant dans la barre, le menu, le Centre de contrôle et une appli TippOS.
  orca.py --disque tippos.raw --sortie captures [--image nom] [--fin heure]
Réutilise le pilote de regard.py. Deux témoins : le journal de débogage d'Orca (« SPEECH OUTPUT ») et un écouteur AT-SPI qui note chaque changement de focus
(rôle, nom), d'où Orca tire ses phrases."""
import sys, time, os
sys.argv = [sys.argv[0]] + sys.argv[1:]
from regard import *            # noqa : vm, dans_session, poser, bureau_pret, PREPARER, fenetres, o, constats…
ECOUTE = r"""import pyatspi, time, sys
f = open('/tmp/focus.txt', 'a')
def cb(e):
    if not e.detail1: return
    try:
        a = e.source; f.write("%.1f | %s | %r | app=%s\n" % (time.time() % 1000, a.getRoleName(), a.name, a.getApplication().name)); f.flush()
    except Exception as x: f.write("! %s\n" % x); f.flush()
pyatspi.Registry.registerEventListener(cb, "object:state-changed:focused")
pyatspi.Registry.start()
"""
def lire(nom): return vm.sh(f"cat /tmp/{nom} 2>/dev/null | tail -n 60", 10) or "(vide)"
def etape(titre, touches, fois=1, pause=1.2):
    out = []
    for i in range(fois):
        vm.touche(*touches); time.sleep(pause)
    return titre
def tout():
    os.makedirs("/tmp/regard", exist_ok=True)
    vm.demarrer([(o.disque, "Disque")], ram="10G"); attendre(lambda: vm.sh("echo oui", 5) == "oui", 240, "démarrage du système")
    attendre(lambda: vm.sh("systemctl is-active plasmalogin", 5) == "active", 240, "écran de connexion"); print(vm.sh(PREPARER, 60), flush=True)
    poser("/var/tmp/regard/fenetres.js", FENETRES_JS); poser("/var/tmp/regard/fenetres.sh", FENETRES_SH); vm.sh("systemctl restart plasmalogin", 60); bureau_pret("fr_FR")
    attendre(lambda: vm.sh("cat /var/lib/tippos/applis", 5) in ("1", "2", "3"), 400, "applis de base", 3)
    rapport = []
    def note(t, c=None):
        rapport.append(f"═══ {t} ═══\n{c if c is not None else ''}\n")
    note("paquets", vm.sh("rpm -q orca python3-pyatspi speech-dispatcher espeak-ng 2>&1; which orca spd-say", 20))
    poser("/var/tmp/regard/ecoute.py", ECOUTE)
    dans_session("gsettings set org.gnome.desktop.a11y.applications screen-reader-enabled true; kwriteconfig6 --file kdeglobals --group General --key AccessibilityEnabled true")
    lancer("--unit=regard-ecoute env QT_LINUX_ACCESSIBILITY_ALWAYS_ON=1 python3 /var/tmp/regard/ecoute.py")
    lancer("--unit=regard-orca orca --replace --debug-file=/tmp/orca-debug.txt"); time.sleep(12)
    note("orca vivant ?", vm.sh("pgrep -a orca | cut -c1-100", 10))
    def serie_(titre, actions):
        vm.sh("rm -f /tmp/focus.txt; : > /tmp/orca-debug.txt", 10); mark = 0
        for a in actions: a(); 
        note(titre, "focus :\n" + lire("focus.txt") + "\nparole (Orca) :\n" + (vm.sh("grep -a 'SPEECH OUTPUT\\|SPEECH:' /tmp/orca-debug.txt | tail -n 40 | cut -c1-200", 15) or "(rien)"))
        vm.capture(titre.split()[0].lower()) if hasattr(vm, "capture") else None
    T = lambda *k: (lambda: (vm.touche(*k), time.sleep(1.2)))
    try:
        serie_("barre : Meta+Alt+P puis Tab", [T("meta_l", "alt", "p")] + [T("tab")] * 8)
        vm.touche("esc"); time.sleep(1)
        serie_("dock : Meta+Alt+P deux fois, flèches, Tab", [T("meta_l", "alt", "p"), T("meta_l", "alt", "p")] + [T("right")] * 3 + [T("left")] + [T("tab")] * 2 + [T("esc")])
        vm.touche("esc"); time.sleep(1)
        serie_("reseau : barre, Tab, Entrée, Tab dans le panneau", [T("meta_l", "alt", "p"), T("tab"), T("tab"), T("ret")] + [T("tab")] * 6 + [T("esc")])
        vm.touche("esc"); time.sleep(1)
        serie_("son : barre, Tab, Entrée, Tab dans le panneau", [T("meta_l", "alt", "p")] + [T("tab")] * 3 + [T("ret")] + [T("tab")] * 5 + [T("esc")])
        vm.touche("esc"); time.sleep(1)
        serie_("icones masquees : barre, Tab, Entrée, flèches", [T("meta_l", "alt", "p")] + [T("tab")] * 4 + [T("ret")] + [T("right")] * 2 + [T("tab")] + [T("esc")])
        vm.touche("esc"); time.sleep(1)
        serie_("horloge : barre, Tab jusqu'à l'horloge", [T("meta_l", "alt", "p")] + [T("tab")] * 6)
        vm.touche("esc"); time.sleep(1)
        serie_("menu : Meta puis Tab", [T("meta_l")] + [T("tab")] * 6 + [T("esc")])
        serie_("controle : Meta+A puis Tab", [T("meta_l", "q")] + [T("tab")] * 8 + [T("esc")])
        lancer("--unit=regard-jeux tippos-jeux"); time.sleep(12)
        serie_("jeux : Tab", [T("tab")] * 6)
    except Exception as e: note("erreur", repr(e))
    open(f"{o.sortie}/orca.txt", "w").write("\n".join(rapport)); print("\n".join(rapport)[:6000], flush=True)
    try: vm.capture("fin")
    except Exception: pass
try: tout()
except Exception: import traceback; traceback.print_exc()
finally:
    if not vm.eteinte(): vm.p.kill()
