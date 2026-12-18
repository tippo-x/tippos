#!/usr/bin/env python3
"""Réparation : on CASSE volontairement un TippOS installé, puis on regarde s'il se répare seul, sans terminal (aucune touche, aucun clic : la personne n'a rien à faire).
   reparation.py --disque tippos.raw --sortie captures --scenario a|c [--registre 10.0.2.2:5000/tippos:casse]
a : une mise à jour dont le bureau ne démarre pas (image :casse, servie par un registre sur l'hôte). Trois ouvertures de session ratées de suite → TippOS revient tout seul à la version d'avant, redémarre,
    le bureau s'ouvre ; la mise à jour automatique se met en pause ; Versions peut l'expliquer (« retour_auto »).
c : réglages du compte cassés (un fichier de ~/.config/plasma-workspace/env qui empêche Plasma de démarrer). Deux sessions ratées → les réglages sont rangés de côté, le bureau revient, Documents n'a pas bougé,
    et le retour à la version d'avant n'est PAS déclenché (la version, elle, est bonne).
Le disque vient de iso/tests/regard/disque.sh. Sort avec 0 seulement si le scénario réussit ; la raison est dans sortie/verdict.txt."""
import argparse, json, os, re, sys, time, traceback
ICI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, ICI)
from vm import VM, Echec, attendre
p = argparse.ArgumentParser(); p.add_argument("--disque", required=True); p.add_argument("--sortie", required=True); p.add_argument("--scenario", choices=["a", "c"], required=True); p.add_argument("--registre", default="10.0.2.2:5000/tippos:casse"); o = p.parse_args()
COMPTE, vm = "essai", VM("/tmp/reparation", o.sortie)
AUTO = "/etc/plasmalogin.conf.d/60-barriere.conf"; ETAT = "/var/lib/tippos/sante.json"; HOME = f"/home/{COMPTE}"
PREPARER = f"""systemctl disable --now uupd.timer 2>/dev/null; mkdir -p /etc/plasmalogin.conf.d /etc/tippos
useradd -m -G wheel -c 'Compte essai' {COMPTE} && head -c 24 /dev/urandom | base64 | sed 's/^/{COMPTE}:/' | chpasswd
install -d -o {COMPTE} -g {COMPTE} {HOME}/.local {HOME}/.local/state {HOME}/.local/state/tippos {HOME}/Documents; install -o {COMPTE} -g {COMPTE} /dev/null {HOME}/.local/state/tippos/bienvenue
echo important > {HOME}/Documents/lettre.txt; chown {COMPTE}:{COMPTE} {HOME}/Documents/lettre.txt
echo fr:oss > /etc/tippos/clavier; printf '[Autologin]\\nUser={COMPTE}\\nSession=plasma.desktop\\n' > {AUTO}; restorecon -R /etc/plasmalogin.conf.d /etc/tippos {HOME}; id {COMPTE}"""
def noter(t): print(t, flush=True); open(f"{o.sortie}/verdict.txt", "a").write(t + "\n")
def oui(c, d=8): return vm.sh(f"{{ {c}; }} >/dev/null 2>&1 && echo oui", d) == "oui"
def oublier(): vm.sh(f"loginctl terminate-user {COMPTE}; sleep 3; rm -f /run/user/$(id -u {COMPTE})/tippos-bureau-pret", 8)          # le gestionnaire de session du compte survit à une session ratée : sans cela, le témoin de la précédente ferait croire que le bureau est prêt
def pret(): return oui(f"test -e /run/user/$(id -u {COMPTE})/tippos-bureau-pret && pgrep -u {COMPTE} -x plasmashell")
def etat():
    try: return json.loads(vm.sh(f"cat {ETAT}", 10) or "{}")
    except ValueError: return {}
def systeme_pret():
    attendre(lambda: vm.sh("echo oui", 5) == "oui", 420, "le système ne répond pas (démarrage figé ou noyau en panne)", 3)
    attendre(lambda: (vm.sh("systemctl is-system-running", 8) or "") in ("running", "degraded"), 300, "le système n'atteint pas la fin du démarrage", 3)
    attendre(lambda: vm.sh("systemctl is-active plasmalogin", 8) == "active", 120, "l'écran de connexion ne démarre pas", 2)
def bureau(delai=300):
    attendre(lambda: pret() and not oui("pgrep -x ksplashqml"), delai, "le bureau n'arrive pas", 3)
    if not (oui("pgrep -x plasmashell") and oui("pgrep -x kwin_wayland")): raise Echec("plasmashell ou kwin_wayland absent")
def version(): return json.loads(vm.sh("/usr/libexec/tippos/versions etat", 60) or "{}")
def boot_id(): return vm.sh("cat /proc/sys/kernel/random/boot_id", 8)

def demarrage_sain():
    """Une version qui marche : session ouverte, bureau prêt, et la santé le sait (version « bonne »)."""
    vm.demarrer([(o.disque, "Disque")], ram="8G"); systeme_pret()
    if not oui("systemctl is-active tippos-sante.service tippos-sante.path"): raise Echec("la santé du démarrage n'est pas active dans cette image")
    print(vm.sh(PREPARER, 60), flush=True); vm.sh("systemctl restart plasmalogin", 60); bureau()
    attendre(lambda: etat().get("bon"), 60, "la santé n'a pas noté la version qui marche", 3)
    noter(f"1. version qui marche : bureau prêt, la santé la note bonne ({etat()['bon']})"); vm.capture("1-bureau-sain")

BOOT = None          # identifiant du démarrage sur la mise à jour défectueuse (scénario a)
def echouer(n, delai=50):
    """La personne essaie de se connecter une fois de plus (ici : la connexion automatique est relancée) ; la session doit rater."""
    oublier(); vm.sh("systemctl restart plasmalogin", 60); time.sleep(delai)
    if pret():
        if BOOT and boot_id() != BOOT: noter(f"   essai {n} : le PC avait déjà redémarré tout seul (voir plus bas)"); return
        raise Echec("la casse n'a pas pris : le bureau s'est ouvert quand même")
    noter(f"   essai raté {n} (attendu) : échecs notés = {etat().get('echecs')}")

def scenario_a():
    demarrage_sain(); avant = version()["en_cours"]["empreinte"]; b0 = boot_id()
    hote = o.registre.split("/")[0]; vm.sh(f"mkdir -p /etc/containers/registries.conf.d; printf '[[registry]]\\nlocation=\"{hote}\"\\ninsecure=true\\n' > /etc/containers/registries.conf.d/essai.conf", 10)
    r = vm.sh(f"bootc switch --transport registry {o.registre} 2>&1 | tail -n 5", 1500) or ""; noter("2. mise à jour (volontairement défectueuse) installée : " + r.replace("\n", " | ")[-160:])
    if "casse" not in (vm.sh("bootc status | head -n 30", 30) or ""): raise Echec("la mise à jour défectueuse n'est pas prête")
    vm.sh("systemctl reboot", 5); attendre(lambda: (b := boot_id()) and b != b0, 420, "le PC ne redémarre pas sur la mise à jour", 5); systeme_pret()
    global BOOT; b1 = BOOT = boot_id(); v = version()
    if "casse" not in json.dumps(v["en_cours"]) and v["en_cours"]["empreinte"] == avant: raise Echec("le PC n'a pas démarré sur la mise à jour")
    noter("3. démarré sur la mise à jour défectueuse"); vm.capture("3-mise-a-jour-cassee")
    for n in range(1, 8):                                                  # la personne essaie de se connecter : à la 3e session ratée, la machine doit revenir seule en arrière
        if boot_id() != b1 or etat().get("retour_auto"): break
        echouer(n)
    noter("4. la santé a décidé : " + json.dumps({k: v for k, v in etat().items() if k in ("echecs", "comptes", "remis", "retour_auto")}))
    attendre(lambda: (b := boot_id()) and b != b1, 300, "le PC n'est pas revenu seul en arrière (pas de redémarrage)", 5); systeme_pret()
    v = version(); noter("5. redémarré : en cours = " + json.dumps(v["en_cours"])[:140])
    if v["en_cours"]["empreinte"] != avant: raise Echec("le PC n'est pas revenu à la version d'avant")
    if not v.get("retour_auto"): raise Echec("Versions ne saurait pas dire que le retour a été fait tout seul (retour_auto vide)")
    if not oui("test -e /var/lib/tippos/retour-le"): raise Echec("les mises à jour automatiques ne sont pas en pause : la nuit suivante réinstallerait la version cassée")
    bureau(); vm.capture("5-bureau-revenu"); noter("6. le bureau s'est rouvert sur la version d'avant, sans aucune touche ; mises à jour automatiques en pause")

def scenario_c():
    demarrage_sain(); b0 = boot_id()
    vm.sh(f"install -d -o {COMPTE} -g {COMPTE} {HOME}/.config/plasma-workspace/env; printf 'export QT_QPA_PLATFORM=inexistant\\n' > {HOME}/.config/plasma-workspace/env/zz-casse.sh; chown {COMPTE}:{COMPTE} {HOME}/.config/plasma-workspace/env/zz-casse.sh; restorecon -R {HOME}/.config", 10)
    noter("2. réglages du compte cassés (variable qui empêche Plasma de démarrer)")
    for n in range(1, 7):
        oublier(); vm.sh("systemctl restart plasmalogin", 60); time.sleep(50 if n == 1 else 45)
        if pret():
            if n == 1: raise Echec("la casse n'a pas pris : le bureau s'est ouvert quand même")
            break
        noter(f"   session ratée {n} (attendu) : {json.dumps({k: v for k, v in etat().items() if k in ('echecs', 'comptes', 'remis')})}"); vm.capture(f"2-rate-{n}")
    else: raise Echec("après 6 sessions, le bureau n'est toujours pas revenu")
    bureau(); noter("3. le bureau est revenu seul après la remise à zéro des réglages du compte"); vm.capture("3-bureau-revenu")
    if not oui(f"ls {HOME}/.local/share/tippos/reglages-avant/*/config/plasma-workspace/env/zz-casse.sh"): raise Echec("les anciens réglages ne sont pas gardés de côté")
    if vm.sh(f"cat {HOME}/Documents/lettre.txt", 8) != "important": raise Echec("un fichier de la personne a bougé")
    if boot_id() != b0 or etat().get("retour_auto"): raise Echec("retour à la version d'avant déclenché à tort : la version était bonne")
    noter("4. les anciens réglages sont gardés de côté, Documents n'a pas bougé, pas de retour à la version d'avant à tort")

try: {"a": scenario_a, "c": scenario_c}[o.scenario](); code = 0
except Exception as e:
    traceback.print_exc(); noter(f"ÉCHEC : {e}"); code = 1
    try: vm.capture("echec"); open(f"{o.sortie}/journal.txt", "w").write(vm.sh(f"cat {ETAT}; systemctl status tippos-sante --no-pager | tail -n 20; loginctl list-sessions; journalctl -b -u tippos-sante -u plasmalogin --no-pager | tail -n 120; ls -laR {HOME}/.config/plasma-workspace {HOME}/.local/share/tippos 2>&1 | head -n 40; journalctl -b _UID=$(id -u {COMPTE}) --no-pager | tail -n 60", 60) or "muet")
    except Exception: pass
noter("RÉUSSI" if code == 0 else "ÉCHEC")
vm.arreter(); sys.exit(code)
