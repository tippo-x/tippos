#!/usr/bin/env python3
"""Essai complet de TippOS : installer depuis l'ISO, redémarrer sans elle, se connecter, essayer le bureau et le code PIN.
  installer.py --iso TippOS-installation.iso --sortie captures [--image essai] [--clavier jp] [--voisin windows.raw]
Échoue si une étape échoue. Sans installation, écran de connexion ou bureau, l'essai s'arrête ; les autres contrôles se font tous."""
import argparse, json, os, random, re, subprocess, sys, time, traceback
from vm import VM, Echec, attendre

# Écrans de l'installateur en 1920x1080. Le bouton principal, en bas à droite, n'est bleu que si la page est complète.
FRANCAIS = 698, 587; PREMIER_DISQUE = 800, 390; NOM = 960, 380; MDP = 668, 521; MDP2 = 1250, 521; PRINCIPAL = 1463, 805
ZONE_PRINCIPAL = 1400, 785, 1530, 826; BLEUS = (0x4f, 0x7c, 0xff), (0x6a, 0x90, 0xff)
COMPTE = "testeur"                        # lettres au même endroit sur tous les claviers
T = "/run/tippos-installateur"
DISPOSITION = {"jp": ("jp", ""), "fr": ("fr", "oss")}
CHIFFRE = {"jp": "", "fr": "shift-"}      # sur un clavier AZERTY, les chiffres demandent Maj
DOCK = 1012, 1070; ICONE = 954, 1041; CARTE_PIN = 960, 400; ZONE_PIN = 820, 330, 1100, 470
# Touches dont le caractère dépend du clavier : si l'écran de connexion n'a pas le clavier choisi, le mot de passe est refusé
PIEGES = {"jp": ["bracket_left"], "fr": ["q", "w"]}

p = argparse.ArgumentParser(); p.add_argument("--iso", required=True); p.add_argument("--sortie", required=True); p.add_argument("--travail", default="/tmp/essais")
p.add_argument("--clavier", choices=PIEGES, default="fr"); p.add_argument("--voisin"); p.add_argument("--coupure", action="store_true", help="coupe Internet 4 min pendant le téléchargement"); p.add_argument("--image", default="latest"); p.add_argument("--titre", default="Essai")
p.add_argument("--complete", action="store_true", help="clé complète : rien ne doit être téléchargé. Avec --coupure, Internet est absent du début de l'installation jusqu'au bureau"); p.add_argument("--debit", type=int, default=0, help="vitesse de lecture de la clé, en Mo/s")
p.add_argument("--mise-a-jour", default="", help="à la fin, passer à cette étiquette (par exemple « latest ») et redémarrer dessus"); p.add_argument("--secure-boot", action="store_true", help="micrologiciel d'un PC du commerce : Secure Boot activé, clés Microsoft seules"); o = p.parse_args()

alea = random.SystemRandom(); secret = [alea.choice("bcdefghijklnoprstuvxy") for _ in range(12)]
for t in PIEGES[o.clavier]: secret.insert(alea.randrange(len(secret)), t)
def code():
    """Code PIN au hasard, sans suite ni répétition régulière, sous forme de touches."""
    while True:
        n = [alea.randrange(10) for _ in range(6)]
        if len({b - a for a, b in zip(n, n[1:])}) > 2: return [f"{CHIFFRE[o.clavier]}{x}" for x in n]
pin, faux = code(), code()
while faux == pin: faux = code()
VARIANTE = "tippos-amd"          # dans une machine virtuelle, l'installateur ne choisit que celle-là
vm = VM(o.travail, o.sortie, o.secure_boot); vm.debit_cle = o.debit; sans_reseau = o.complete and o.coupure; disque = f"{o.travail}/tippos.raw"; subprocess.run(["truncate", "-s", "64G", disque], check=True)
disques = [(disque, "DisqueVide")] + ([(o.voisin, "DisqueWindows")] if o.voisin else [])
etapes, constats = [], []

class etape:
    """Une ligne du verdict : nom, réussite, durée. Un échec laisse une capture et arrête l'essai, sauf si `vital` est faux."""
    def __init__(s, nom, vital=True): s.nom, s.vital = nom, vital
    def __enter__(s): s.t = time.monotonic(); print(f"── {s.nom}", flush=True)
    def __exit__(s, t, e, __):
        etapes.append((s.nom, e is None, time.monotonic() - s.t, str(e or ""))); print(f"   {'réussi' if e is None else f'ÉCHEC : {e}'} ({etapes[-1][2]:.0f} s)", flush=True)
        if e is not None and not vm.eteinte():
            try: vm.capture("echec")
            except Echec: pass
            diagnostic()
            vm.discret = False
        return t is Echec and not s.vital and not vm.eteinte()

def diagnostic():
    """Au moment d'un échec : ce qui bloque, pas seulement ce qui est affiché."""
    for titre, c in (("travaux en attente", "cat /proc/cmdline; systemctl is-system-running; systemctl list-jobs --no-pager; systemctl --failed --no-pager --no-legend"),
                     ("services de l'affichage", "systemctl status --no-pager -n 15 plymouth-quit plymouth-quit-wait plymouth-start plasmalogin tippos-logo-fin systemd-user-sessions 2>&1 | cut -c1-220"),
                     ("sessions et programmes", "loginctl --no-pager; ps -eo pid,ppid,user,etimes,stat,wchan:20,args --sort=start_time | grep -vE '\\[.*\\]$' | cut -c1-200 | tail -n 70"),
                     ("journal", "journalctl -b --no-pager -o short-monotonic | grep -vE 'audit|kernel:' | cut -c1-260 | tail -n 160"),
                     ("plantages", "coredumpctl --no-pager 2>&1 | tail -n 10")):
        try: note(f"DIAGNOSTIC : {titre}", c, 40)
        except Exception as e: print(f"   diagnostic « {titre} » impossible : {e}", flush=True)

def bleu(): return vm.part(*ZONE_PRINCIPAL, BLEUS) > .4
def insister(x, y, delai, quoi):
    """Clique jusqu'à ce que la page soit complète (bouton principal bleu)."""
    fin = time.monotonic() + delai
    while time.monotonic() < fin:
        vm.clic(x, y)
        for _ in range(8):
            time.sleep(1)
            if bleu(): return
    raise Echec(f"{quoi} : le bouton principal n'est pas devenu actif")
def suivant(): vm.clic(*PRINCIPAL); time.sleep(2)

def note(titre, commande, delai=60):
    """Garde la sortie d'une commande dans bilan.txt (publié avec les captures)."""
    r = vm.sh(commande, delai)
    with open(f"{o.sortie}/bilan.txt", "a") as f: f.write(f"═══ {titre} ═══\n{r if r is not None else '(pas de réponse)'}\n\n")
    return r or ""

def voisin_intact():
    r = subprocess.run(["cmp", o.voisin, f"{o.voisin}.temoin"], capture_output=True, text=True)
    if r.returncode: raise Echec(f"le disque voisin a changé : {(r.stdout or r.stderr).strip()}")

# Toutes les 5 s pendant l'installation : heure, processeur, octets reçus, lus sur la clé, écrits sur le disque, temps de calcul d'ostree, de skopeo et de dracut
RELEVE = r"""cat > /tmp/releve.sh <<'FIN'
d=$(basename $(findmnt -no SOURCE /run/install/repo)); u() { cat /proc/[0-9]*/stat 2>/dev/null | grep -E "\(($1)\)" | awk '{s+=$14+$15+$16+$17} END {print s/100}'; }
echo "secondes utilisateur systeme inactif attente_disque recu_Mo cle_lu_Mo disque_ecrit_Mo ostree_s skopeo_s dracut_s"
while sleep 5; do echo $(cut -d' ' -f1 /proc/uptime) $(awk '/^cpu /{print ($2+$3)/100, $4/100, $5/100, $6/100}' /proc/stat) $(awk '/:/ && !/lo:/{s+=$2} END {print s/1e6}' /proc/net/dev) $(awk '{print $3*512/1e6}' /sys/class/block/$d/stat) $(awk '{print $7*512/1e6}' /sys/class/block/sda/stat) $(u ostree) $(u skopeo) $(u 'dracut|dracut-install|zstd'); done
FIN
bash /tmp/releve.sh > /tmp/releve.txt 2>&1 &"""
def durees():
    """Où est passé le temps : journal d'Anaconda (heures exactes) et relevé toutes les 5 s."""
    note("Durées : relevé toutes les 5 s", "cat /tmp/releve.txt")
    note("Durées : journal", r"journalctl --no-pager -o short-monotonic | grep -vE 'audit|kernel:' | grep -E 'Thread (Running|Done)|ostree|bootupctl|dracut|restorecon|setfiles|mkfs|mkinitrd|Running in chroot|scriptlet|anaconda.*(Starting|Completed|Executing)' | cut -c1-230 | tail -n 400")

def installer():
    with etape("L'installateur s'ouvre"):
        vm.demarrer(disques, iso=o.iso); sans_reseau and vm.qmp("set_link", name="n0", up=False); insister(*FRANCAIS, 300, "choix de la langue"); vm.capture("clavier")
    with etape("Clavier, disque, compte"):
        if o.clavier == "jp": vm.touche("henkan"); time.sleep(2); vm.capture("clavier-japonais")
        suivant(); attendre(lambda: not bleu(), 20, "page du disque", 1); time.sleep(5); vm.capture("disques")
        insister(*PREMIER_DISQUE, 60, "choix du disque"); vm.capture("disque-choisi")
        suivant(); attendre(lambda: not bleu(), 20, "page du compte", 1)
        vm.clic(*NOM); time.sleep(.5); vm.taper(COMPTE); vm.discret = True          # si les champs ont bougé, le mot de passe pourrait finir dans le nom
        for c in (MDP, MDP2): vm.clic(*c); time.sleep(.5); vm.taper(secret)
        attendre(bleu, 10, "compte complet", 1); vm.discret = False; vm.capture("compte")
        suivant(); vm.capture("resume"); attendre(bleu, 10, "résumé complet", 1)
    with etape("Téléchargement et écriture du système"):
        suivant(); attendre(lambda: not bleu(), 30, "début de l'installation", 1); debut = vu = time.monotonic(); lien = "intact" if o.coupure and not o.complete else ""; vm.sh(RELEVE, 8)
        while not bleu():                 # la page de fin et la page d'erreur ont toutes deux un bouton bleu
            if time.monotonic() - debut > 3000: raise Echec("installation toujours en cours après 50 min")
            if time.monotonic() - vu > 120: vu = time.monotonic(); vm.capture(f"installation-{(vu - debut) / 60:.0f}min")
            t = time.monotonic() - debut          # l'installateur doit dire que la connexion est coupée, puis reprendre seul
            if lien == "intact" and t > 75: vm.qmp("set_link", name="n0", up=False); lien = "coupé"
            elif lien == "coupé" and t > 75 + 200: vm.capture("connexion-coupee"); lien = "annoncé"
            elif lien == "annoncé" and t > 75 + 240: vm.qmp("set_link", name="n0", up=True); lien = "rétabli"
            time.sleep(3)
        if lien and lien != "rétabli": raise Echec(f"installation arrêtée pendant la coupure d'Internet ({lien})")
        constats.append(f"étape « système » : {time.monotonic() - debut:.0f} s"); time.sleep(2); vm.capture("fin"); etat = vm.sh(f"ls {T}"); durees()
        note("Applis de la clé : copie", "cat /tmp/applis-cle.log 2>&1 | tail -n 30; ls /run/install/repo/ /run/install/repo/applis 2>&1 | head -n 30")
        note("Installateur", f"tail -n 40 {T}/anaconda.log; echo ...; tail -n 15 /tmp/packaging.log; echo ...; grep -v WARNING /tmp/tippos-installateur.log | tail -n 20; lsblk -o NAME,SIZE,MODEL,FSTYPE,LABEL; cat /proc/meminfo | head -3")
        if o.complete:
            r = int((vm.sh("awk '/:/ && !/lo:/{s+=$2} END {printf \"%d\", s/1e6}' /proc/net/dev") or "0").strip() or 0); constats.append(f"reçu par Internet pendant l'installation : {r} Mo")
            if r > 60: raise Echec(f"clé complète : {r} Mo ont pourtant été téléchargés")
        if etat is None: constats.append("le shell de contrôle ne répond pas dans l'installateur")
        elif "fini" not in etat.split(): raise Echec("l'installateur affiche une erreur (voir bilan.txt)")
    with etape("Redémarrage demandé par l'installateur"):
        for _ in range(24):               # une page de plus (Secure Boot) demande un clic de plus
            try: bleu() and vm.clic(*PRINCIPAL)
            except Echec: pass            # elle vient de s'éteindre
            for _ in range(10):
                if vm.eteinte(): return
                time.sleep(1)
        raise Echec("la machine n'a pas redémarré après 4 min")

def sessions(classe):
    """Sessions graphiques ouvertes de cette classe (« greeter » : écran de connexion ; « user » : bureau)."""
    r = vm.sh("for i in $(loginctl list-sessions --no-legend | awk '{print $1}'); do loginctl show-session $i -p Class -p Type -p State -p Name -p LockedHint --value | tr '\\n' ' '; echo; done", 10) or ""
    return [l for l in map(str.split, r.splitlines()) if classe in l and "active" in l and ("wayland" in l or "x11" in l)]

def dans_session(c, delai=30):
    """Commande lancée avec le compte de l'essai, dans sa session."""
    return vm.sh(f"u=$(id -u {COMPTE}); runuser -u {COMPTE} -- env XDG_RUNTIME_DIR=/run/user/$u DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$u/bus {c}", delai)
def ouverte(): return any(COMPTE in l for l in sessions("user"))
def verrouillee(): return any(COMPTE in l and "yes" in l for l in sessions("user"))
def bureau(): attendre(lambda: (vm.sh(f"pgrep -u {COMPTE} -x plasmashell", 10) or "").strip(), 180, "bureau (plasmashell)", 4)
def pam(titre): note(titre, "localectl; cat /etc/tippos/clavier; loginctl; journalctl -b --no-pager -o short-monotonic | grep -iE 'plasmalogin|kscreenlocker|pam_|tippos-pin|unix_chkpwd' | tail -n 50")
def connecter(touches, nom):
    """Ouvre la session depuis l'écran de connexion."""
    vm.clic(960, 700); time.sleep(3); vm.capture(f"connexion-{nom}"); vm.taper(touches); vm.touche("ret"); time.sleep(6); vm.capture(f"connexion-{nom}-envoyee")
    try: attendre(ouverte, 120, "session graphique", 4)
    except Echec: pam("Connexion refusée"); raise
def fermer():
    """Ferme la session comme le menu Démarrer, et attend le retour de l'écran de connexion."""
    dans_session("busctl --user call org.kde.Shutdown /Shutdown org.kde.Shutdown logout"); attendre(lambda: not ouverte() and sessions("greeter"), 90, "retour à l'écran de connexion", 3)
    attendre(lambda: vm.nuances() > 100, 60, "image à l'écran de connexion"); time.sleep(8)

def nouveautes():
    with etape("Clavier de la session", vital=False):
        r = note("Clavier", f"localectl; cat /etc/tippos/clavier; cat /home/{COMPTE}/.config/kxkbrc; cat /home/{COMPTE}/.config/fcitx5/profile 2>/dev/null")
        lire = lambda c: (re.search(rf"^{c}=(.*)$", r, re.M) or ["", ""])[1].strip(); vu = lire("LayoutList"), lire("VariantList")
        if vu != DISPOSITION[o.clavier]: raise Echec(f"la session est en {vu}, l'installateur en {DISPOSITION[o.clavier]}")
    with etape("Dock et loupe", vital=False):
        vm.sh("pkill tippos-bienvenu"); vm.souris(300, 500); time.sleep(3); vm.capture("dock"); avant = vm.pixels()
        # Comme une main : la souris arrive en glissant. Huit passages, car la loupe ratait parfois (2 essais sur 25 environ, jusqu'à la 1.5)
        l = []
        for k in range(8):
            for x in (60, 20, 0): vm.souris(ICONE[0] - x, ICONE[1]); time.sleep(.2)
            time.sleep(1.3)
            if not k: vm.capture("dock-loupe")
            l.append(vm.largeur_changee(avant, *DOCK)); vm.souris(300, 500); time.sleep(1.2)
        note("Dock", f"echo 'largeur changée sous la souris, 8 passages : {l}'")
        if min(l) < 150: raise Echec(f"la loupe du Dock a raté {sum(x < 150 for x in l)} passages sur 8 : {l}")          # une simple surbrillance touche une seule icône
    regle = False
    with etape("Choix d'un code PIN", vital=False):
        if vm.sh("test -x /usr/libexec/tippos/connexion && echo oui") != "oui": raise Echec("cette version de TippOS n'a pas de code PIN")
        r = dans_session("systemd-run --user --collect tippos-bienvenue --connexion"); attendre(lambda: vm.sh("pgrep tippos-bienvenu"), 20, f"page Connexion ({r})"); time.sleep(6); vm.capture("pin-page")
        vm.clic(*CARTE_PIN); time.sleep(2); vm.souris(300, 500); time.sleep(1); vm.capture("pin-choisi")
        # Rien n'est tapé tant que la carte « Code PIN » n'est pas entourée de bleu : ailleurs, le mot de passe partirait dans la recherche
        if vm.part(*ZONE_PIN, BLEUS) < .02: raise Echec("la carte « Code PIN » n'est pas choisie")
        vm.discret = True; vm.taper([*secret, "tab", *pin, "tab", *pin, "ret"])
        try: attendre(lambda: vm.sh(f"grep -c '\"pin\"' /var/lib/tippos/connexion/$(id -u {COMPTE}).json") == "1", 30, "enregistrement du PIN")
        except Echec: pam("PIN non enregistré"); raise
        vm.discret = False; time.sleep(1); vm.capture("pin-enregistre"); vm.sh("pkill tippos-bienvenu"); regle = True
    if regle:
        with etape("Verrouillage : mauvais PIN refusé, bon PIN accepté", vital=False):
            vm.touche("meta_l", "l"); attendre(verrouillee, 20, "verrouillage par Win+L"); time.sleep(4); vm.clic(960, 700); time.sleep(3); vm.capture("verrou")
            vm.taper(faux); vm.touche("ret"); time.sleep(2.5); vm.capture("verrou-mauvais-pin"); time.sleep(4)
            if not verrouillee(): raise Echec("un mauvais PIN ouvre la session")
            if vm.sh(f"grep -c '\"erreurs\": 1' /var/lib/tippos/connexion/$(id -u {COMPTE}).json") != "1": raise Echec("le mauvais PIN n'a pas été compté comme une erreur")
            vm.taper(pin); vm.touche("ret")
            try: attendre(lambda: ouverte() and not verrouillee(), 20, "ouverture avec le PIN")
            except Echec: pam("PIN refusé au verrouillage"); raise
            time.sleep(3); vm.capture("verrou-ouvert")
        with etape("Nouvelle connexion avec le PIN", vital=False): fermer(); connecter(pin, "pin"); bureau(); time.sleep(12); vm.capture("bureau-pin")
    with etape("Nouvelle connexion avec le mot de passe", vital=False): fermer(); connecter(secret, "mot-de-passe-2"); bureau(); time.sleep(12); vm.capture("bureau-mot-de-passe")

def applis_de_base():
    """Premier démarrage : temps, octets reçus et contenu des applis de base (service tippos-applis). Avec la clé complète, elles doivent être là sans Internet."""
    with etape("Applis de base", vital=False):
        attendu = [l.strip() for l in (vm.sh("grep -vE '^\\s*(#|$)' /usr/share/tippos/applis.txt", 10) or "").splitlines() if l.strip()]
        ignore = {"com.google.Chrome"} if sans_reseau else set()          # Chrome télécharge son contenu chez Google : impossible sans Internet
        presentes = lambda: not [a for a in attendu if a not in ignore and a not in (vm.sh("flatpak list --system --columns=application", 20) or "").split()]
        try: attendre(lambda: presentes() if sans_reseau else (vm.sh("cat /var/lib/tippos/applis 2>/dev/null", 10) or "").strip() == "1", 420 if sans_reseau else 1800, "applis de base installées", 10); constats.append("applis de base : toutes présentes à " + (vm.sh("cut -d' ' -f1 /proc/uptime") or "?").strip() + " s après le démarrage")
        finally:
            r = note("Applis de base : service, réseau, contenu", "systemctl show tippos-applis -p ActiveState -p Result -p ExecMainStartTimestampMonotonic -p ExecMainExitTimestampMonotonic; echo uptime $(cut -d' ' -f1 /proc/uptime); "
                     "awk '/:/ && !/lo:/{s+=$2} END {printf \"recu_Mo %d\\n\", s/1e6}' /proc/net/dev; du -sm /var/lib/flatpak; ls -la /var/lib/tippos/ /var/lib/flatpak/sideload-repos 2>&1; df -m /var | tail -n 1; flatpak list --system --columns=application,size; systemctl cat tippos-applis 2>&1 | tail -n 12; ls -la /etc/tippos /etc/systemd/system/tippos-applis.service.d /var/lib/flatpak 2>&1; findmnt -n /var /var/lib/flatpak; journalctl -u tippos-applis -b --no-pager -o short-monotonic | grep -vE \"Pulled|Installed|Installing|libostree\" | cut -c1-220 | head -n 90; echo \"--- chaîne critique\"; systemd-analyze critical-chain tippos-applis.service --no-pager; echo \"--- instants (µs depuis le démarrage)\"; for u in network-online.target bazzite-flatpak-manager.service tippos-applis.service; do echo $u; systemctl show $u -p ActiveEnterTimestampMonotonic -p InactiveExitTimestampMonotonic -p ExecMainStartTimestampMonotonic -p ExecMainExitTimestampMonotonic -p NRestarts -p After -p Wants; done; echo \"--- bazzite-flatpak-manager\"; systemctl cat bazzite-flatpak-manager.service 2>&1 | head -n 30; journalctl -u bazzite-flatpak-manager -b --no-pager -o short-monotonic | cut -c1-200 | tail -n 25; echo \"--- dépôt Flatpak\"; du -sm /var/lib/flatpak/repo /var/lib/flatpak/runtime /var/lib/flatpak/app; flatpak list --system --all --columns=ref,origin,size; ostree refs --repo=/var/lib/flatpak/repo 2>&1 | wc -l; ls /var/lib/flatpak/repo/tmp /var/lib/flatpak/repo/state 2>&1 | head", 90)
            m = {k: int(v) for k, v in re.findall(r"ExecMain(Start|Exit)TimestampMonotonic=(\d+)", r)}
            if m.get("Start") and m.get("Exit"): constats.append(f"applis de base : {(m['Exit'] - m['Start']) / 1e6:.0f} s, démarrées à {m['Start'] / 1e6:.0f} s après le démarrage")
            if (x := re.search(r"tippos-applis.service\n(?:.*\n)*?InactiveExitTimestampMonotonic=(\d+)", r)) and x[1] != "0": constats.append(f"applis de base : service lancé à {int(x[1]) / 1e6:.0f} s après le démarrage (avant la copie depuis la clé)")
            for motif, f in ((r"recu_Mo (\d+)", "reçu par Internet depuis le démarrage"), (r"(\d+)\s+/var/lib/flatpak", "taille de /var/lib/flatpak")):
                if (x := re.search(motif, r)): constats.append(f"applis de base : {f} : {x[1]} Mo")
        manque = [a for a in attendu if a not in ignore and a not in (vm.sh("flatpak list --system --columns=application", 20) or "").split()]
        if manque and o.complete: raise Echec(f"clé complète : applis absentes au bureau sans Internet : {' '.join(manque)}")
        if manque: constats.append(f"applis absentes : {' '.join(manque)}")

def utiliser():
    with etape("Écran de connexion"):
        vm.demarrer(disques); sans_reseau and vm.qmp("set_link", name="n0", up=False); debut = time.monotonic(); vues = [15, 40, 70, 120, 240, 480]          # secondes
        def pret():
            if vues and time.monotonic() - debut > vues[0]: vm.capture(f"demarrage-{vues.pop(0)}s")
            return sessions("greeter")
        attendre(pret, 420, "écran de connexion", 5)
        vm.qmp("query-status")            # relève les redémarrages survenus depuis la dernière capture
        if vm.redemarrages: constats.append(f"premier démarrage : la machine a redémarré {vm.redemarrages} fois avant l'écran de connexion")
        attendre(lambda: vm.nuances() > 100, 120, "image à l'écran de connexion"); time.sleep(12); vm.capture("connexion")
    with etape("Ouverture de la session"): connecter(secret, "mot-de-passe")
    with etape("Bureau"):
        bureau(); time.sleep(15); vm.capture("bureau"); time.sleep(45); vm.capture("bureau-1min")
        if vm.nuances() < 100: raise Echec("le bureau est ouvert mais l'écran est vide")
        for l in ("esc", "meta_l"): vm.touche(l); time.sleep(5)
        vm.capture("menu"); vm.touche("esc"); time.sleep(2)
    applis_de_base()
    if sans_reseau: vm.qmp("set_link", name="n0", up=True); time.sleep(15)          # comme une personne qui se connecte une fois le bureau ouvert
    nouveautes()
    with etape("Image installée", vital=False):
        r = vm.sh("bootc status --json 2>/dev/null") or "{}"; image = json.loads(r)["status"]["booted"]["image"]; print(f"   {image['image']['image']} {image['imageDigest']}", flush=True)
        if not image["image"]["image"].endswith(f":{o.image}"): raise Echec(f"c'est {image['image']['image']} qui est installée, pas la version « {o.image} »")
        v = vm.sh("cat /usr/share/tippos/variante; uname -r"); print(f"   {v}", flush=True)
        if (v or "?").split()[0] != VARIANTE or f"/{VARIANTE}:" not in image["image"]["image"]: raise Echec(f"variante {v} au lieu de {VARIANTE}")
    if o.secure_boot:
        with etape("Secure Boot actif, aucune clé ajoutée", vital=False):
            r = note("Secure Boot", "mokutil --sb-state; mokutil --list-enrolled --short; mokutil --list-new; cat /sys/kernel/security/lockdown; uname -r; systemctl status tippos-variante --no-pager | tail -n 5")
            if "SecureBoot enabled" not in r or "[integrity]" not in r: raise Echec("Secure Boot n'est pas actif dans le système installé")
            if "ogc" in r: raise Echec("le noyau de Bazzite tourne : Secure Boot l'aurait refusé")
            if "ublue" in r.lower(): raise Echec("une clé a été enregistrée dans le PC")
    if o.image in ("latest", "essai"):          # une image d'essai sans signature (étiquette de branche) ne peut pas être suivie « signée »
      with etape("Mises à jour signées", vital=False):
        r = note("Mise à jour : rien de neuf", "bootc upgrade --check; echo code $?; ostree refs --repo=/ostree/repo | grep -c ostree/container/blob; ostree refs --repo=/ostree/repo --list ostree/container/image; cat /ostree/deploy/*/deploy/*.origin", 120)
        if "code 0" not in r: raise Echec("bootc upgrade --check échoue")
        if f"docker://ghcr.io/tippo-x/" not in r.replace("ostree-image-signed:docker:", "docker:") or "oci:" in r.split("container-image-reference")[-1]: raise Echec("le système installé ne suit pas ghcr.io")
        if o.mise_a_jour:
            r = note("Mise à jour vers une autre version", f"i=$(bootc status --json | python3 -c 'import json,sys; print(json.load(sys.stdin)[\"status\"][\"booted\"][\"image\"][\"image\"][\"image\"].rsplit(\":\",1)[0])'); time bootc switch --enforce-container-sigpolicy $i:{o.mise_a_jour}; echo code $?; bootc status", 1500)
            if "code 0" not in r: raise Echec("la mise à jour échoue")
            if (m := re.search(r"layers needed: .*", r)): constats.append("mise à jour : " + m[0] + " ; " + (re.search(r"layers already present: .*", r) or [""])[0])
    with etape("État du système"):
        note("Système", "bootc status; uname -r; uptime; systemd-analyze; systemd-analyze blame | head -n 15; journalctl --list-boots --no-pager; timedatectl; free -m; df -h / /var /boot; lsblk -o NAME,SIZE,MODEL,FSTYPE,LABEL,MOUNTPOINTS")
        demarrage = note("Menu de démarrage du PC", "efibootmgr")
        if (m := re.search(r"BootCurrent: (\w+)", demarrage)) and (e := re.search(rf"Boot{m[1]}\*? (.+?)\t", demarrage)) and "TippOS" not in e[1]: constats.append(f"le PC annonce « {e[1]} » au lieu de TippOS dans son menu de démarrage")
        pannes = note("Services en panne", "systemctl --failed --no-legend --plain"); plantages = note("Programmes plantés", "coredumpctl --no-pager --no-legend list")
        note("Erreurs du journal", "journalctl -b -p err --no-pager -o short-monotonic | grep -vE 'Failed to resolve group|NameOwnerChanged|systemd-analyze' | tail -n 150"); note("Refus SELinux", "journalctl -b --no-pager -o cat _TRANSPORT=audit | grep denied | tail -n 40")
        note("Installation, fin de recette", "cat /var/log/tippos-installation.log")
        constats.extend(f"service en panne : {l.split()[0]}" for l in pannes.splitlines() if l.strip())
        constats.extend(sorted({f"programme planté : {m[1]}" for m in re.finditer(r"(/\S+)\s+\S+\s*$", plantages, re.M)}))
        time.sleep(60); vm.capture("bureau-fin")
        if not vm.arreter(): constats.append("le système ne s'éteint pas en 2 min")

def verdict():
    bon = bool(etapes) and all(e[1] for e in etapes); l = [f"## {o.titre} : {'réussi' if bon else 'ÉCHEC'}", "", "| Étape | Résultat | Durée |", "|---|---|---|"]
    l += [f"| {n} | {'réussi' if r else f'**échec** : {e}'} | {int(d) // 60} min {int(d) % 60:02d} s |" for n, r, d, e in etapes]
    if constats: l += ["", "À regarder (n'empêche pas la réussite) :", *[f"- {c}" for c in constats]]
    t = vm.propre("\n".join(l)) + "\n"; open(f"{o.sortie}/verdict.md", "w").write(t); print("\n" + t)
    if (r := os.environ.get("GITHUB_STEP_SUMMARY")): open(r, "a").write(t)
    return bon

try:
    installer()
    if o.voisin:
        with etape("Disque Windows identique après l'installation"): voisin_intact()
    utiliser()
    if o.mise_a_jour:
        with etape("Démarrage sur la version mise à jour"):
            vm.demarrer(disques); attendre(lambda: sessions("greeter"), 420, "écran de connexion", 5); attendre(lambda: vm.nuances() > 100, 120, "image à l'écran de connexion"); vm.capture("connexion-apres-mise-a-jour"); r = note("Après la mise à jour", "bootc status")
            if f":{o.mise_a_jour}" not in r.split("rollback")[0]: raise Echec("le PC n'a pas démarré sur la nouvelle version")
            vm.arreter()
    if o.voisin:
        with etape("Disque Windows identique après utilisation"): voisin_intact()
except Echec: pass                        # déjà noté par l'étape
except Exception: traceback.print_exc(); etapes.append(("Pilote de l'essai", False, 0, "erreur du pilote, voir le journal"))
finally:
    if not vm.eteinte(): vm.p.kill()
sys.exit(0 if verdict() else 1)
