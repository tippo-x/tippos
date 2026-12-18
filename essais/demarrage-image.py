#!/usr/bin/env python3
"""Barrière de publication : l'image démarre-t-elle vraiment ?   demarrage-image.py --disque tippos.raw --sortie captures --mode bureau|texte
Le disque vient de iso/tests/regard/disque.sh (l'image telle quelle, rien d'ajouté). Un compte jetable est posé par le shell de contrôle de essais/vm.py.
bureau : démarrage, ouverture de session automatique du compte, bureau Plasma prêt (marqueur de TippOS, plus de logo de démarrage, session active).
texte  : pour les images NVIDIA, qu'on ne peut pas essayer sans carte : le système atteint multi-user.target, l'écran de connexion est actif, aucun service
         essentiel en échec. Le bureau d'une carte NVIDIA n'est PAS essayé.
Sort avec le code 0 seulement si tout est bon ; sinon 1, avec la raison dans sortie/verdict.txt."""
import argparse, os, sys, time, traceback
ICI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, ICI)
from vm import VM, Echec, attendre
p = argparse.ArgumentParser(); p.add_argument("--disque", required=True); p.add_argument("--sortie", required=True); p.add_argument("--mode", choices=["bureau", "texte"], default="bureau"); o = p.parse_args()
COMPTE, vm = "essai", VM("/tmp/demarrage-image", o.sortie)
AUTO = "/etc/plasmalogin.conf.d/60-barriere.conf"
PREPARER = f"""systemctl disable --now uupd.timer 2>/dev/null; mkdir -p /etc/plasmalogin.conf.d /etc/tippos
useradd -m -G wheel -c 'Compte essai' {COMPTE} && head -c 24 /dev/urandom | base64 | sed 's/^/{COMPTE}:/' | chpasswd
install -d -o {COMPTE} -g {COMPTE} /home/{COMPTE}/.local /home/{COMPTE}/.local/state /home/{COMPTE}/.local/state/tippos; install -o {COMPTE} -g {COMPTE} /dev/null /home/{COMPTE}/.local/state/tippos/bienvenue
echo fr:oss > /etc/tippos/clavier; printf '[Autologin]\\nUser={COMPTE}\\nSession=plasma.desktop\\n' > {AUTO}; restorecon -R /etc/plasmalogin.conf.d /etc/tippos /home/{COMPTE}; id {COMPTE}"""
def noter(t): print(t, flush=True); open(f"{o.sortie}/verdict.txt", "a").write(t + "\n")
def oui(c, d=8): return vm.sh(f"{{ {c}; }} >/dev/null 2>&1 && echo oui", d) == "oui"          # vm.sh rend aussi les erreurs : « ls » raté n'est pas un texte vide
def actif(u): return vm.sh(f"systemctl is-active {u}", 8) == "active"
def systeme_pret():
    attendre(lambda: vm.sh("echo oui", 5) == "oui", 420, "le système ne répond pas (démarrage figé ou noyau en panne)", 3)
    attendre(lambda: (vm.sh("systemctl is-system-running", 8) or "") in ("running", "degraded"), 300, "le système n'atteint pas la fin du démarrage", 3)
    attendre(lambda: actif("multi-user.target"), 60, "multi-user.target inactif", 2)
    attendre(lambda: actif("plasmalogin"), 120, "l'écran de connexion (plasmalogin) ne démarre pas", 2)
    noter("système démarré, écran de connexion actif : " + (vm.sh("systemctl is-system-running; systemctl --failed --no-legend --no-pager | cut -c1-120", 15) or "?").replace("\n", " | "))
def bureau():
    print(vm.sh(PREPARER, 60), flush=True); vm.sh("systemctl restart plasmalogin", 60)
    uid = attendre(lambda: vm.sh(f"id -u {COMPTE}", 8), 30, "compte absent")
    attendre(lambda: oui(f"test -e /run/user/{uid}/tippos-bureau-pret") and not oui("pgrep -x ksplashqml"), 300, "la session s'ouvre mais le bureau n'arrive pas", 3)
    if not oui(f"loginctl list-sessions --no-legend | grep -qw {COMPTE}"): raise Echec("aucune session ouverte pour le compte")
    if not (oui("pgrep -x plasmashell") and oui("pgrep -x kwin_wayland")): raise Echec("plasmashell ou kwin_wayland absent")
    time.sleep(10); vm.capture("bureau"); noter("bureau Plasma prêt, session ouverte (connexion automatique du compte d'essai)")
def tout():
    vm.demarrer([(o.disque, "Disque")], ram="8G"); systeme_pret()
    if o.mode == "bureau": bureau()
    else: vm.capture("connexion"); noter("mode texte : le bureau d'une image NVIDIA n'est pas essayé sans carte")
try: tout(); code = 0
except Exception as e:
    traceback.print_exc(); noter(f"ÉCHEC : {e}"); code = 1
    try: vm.capture("echec"); open(f"{o.sortie}/journal.txt", "w").write(vm.sh("systemctl --failed --no-pager; journalctl -b -p warning --no-pager | tail -n 150", 60) or "muet")
    except Exception: pass
vm.arreter(); sys.exit(code)
