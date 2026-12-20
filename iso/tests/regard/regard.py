#!/usr/bin/env python3
"""Visite photographiée de TippOS : la vraie session, un compte neuf, tous les écrans courants.
  regard.py --disque tippos.raw --sortie captures [--image nom affiché] [--fin heure limite, en secondes Unix]
Le disque vient de disque.sh : l'image publiée, sans aucun ajout. Le compte, la langue et l'ouverture automatique sont posés au démarrage, par le shell de
contrôle de essais/vm.py. Une capture manquée n'arrête pas les autres ; elle est marquée sur la planche et la visite finit en échec."""
import argparse, base64, json, os, re, subprocess, sys, time, traceback
ICI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(ICI, "../../../essais")); os.environ["PATH"] = f"{ICI}/machine:{os.environ['PATH']}"
import numpy as np
from PIL import Image
from vm import VM, Echec, attendre, LARGEUR, HAUTEUR
from planche import planche

p = argparse.ArgumentParser(); p.add_argument("--disque", required=True); p.add_argument("--sortie", required=True); p.add_argument("--image", default="TippOS"); p.add_argument("--fin", type=float, default=time.time() + 1800); o = p.parse_args()
COMPTE, REPOS = "essai", (330, 620)                          # où la souris attend : un coin vide du bureau
vm = VM("/tmp/regard", o.sortie); vues, constats, debut = [], [], time.monotonic()

# ─── Dans la machine ───
# Liste des fenêtres, y compris les panneaux et les menus, demandée à KWin par un petit script ; la réponse passe par le journal.
FENETRES_JS = """console.error("REGARD-MARQUE " + JSON.stringify(workspace.windowList().filter(w => !w.deleted && !w.minimized).map(w => [String(w.internalId), String(w.resourceClass), String(w.caption), Math.round(w.x), Math.round(w.y), Math.round(w.width), Math.round(w.height)])))"""
FENETRES_SH = r"""m=$1; f=/tmp/regard-$m.js; sed "s/MARQUE/$m/" /var/tmp/regard/fenetres.js > $f
n=$(busctl --user call org.kde.KWin /Scripting org.kde.kwin.Scripting loadScript ss $f regard-$m | cut -d' ' -f2); busctl --user call org.kde.KWin /Scripting/Script$n org.kde.kwin.Script run >/dev/null
busctl --user call org.kde.KWin /Scripting org.kde.kwin.Scripting unloadScript s regard-$m >/dev/null; rm -f $f"""
PREPARER = f"""systemctl stop uupd.timer tippos-maj-notif.timer 2>/dev/null
mkdir -p /var/tmp/regard /etc/plasmalogin.conf.d /etc/tippos; chmod 755 /var/tmp/regard
hostnamectl hostname tippos; useradd -m -G wheel -c 'Compte essai' {COMPTE} && head -c 24 /dev/urandom | base64 | sed 's/^/{COMPTE}:/' | chpasswd
echo fr:oss > /etc/tippos/clavier; ln -sf ../usr/share/zoneinfo/Europe/Paris /etc/localtime; localectl set-locale LANG=fr_FR.UTF-8
printf '[Autologin]\\nUser={COMPTE}\\nSession=plasma.desktop\\n' > /etc/plasmalogin.conf.d/60-regard.conf; restorecon -R /etc/plasmalogin.conf.d /etc/tippos /etc/localtime; id {COMPTE}"""

# Bluetooth est rangé sous la flèche de la zone d'icônes : un raccourci posé pour la visite ouvre son panneau. Plasma le relit à son démarrage.
RACCOURCI = r"""import os, re
p = os.path.expanduser("~/.config/plasma-org.kde.plasma.desktop-appletsrc"); t = open(p).read()
for g in re.findall(r"(?m)^(\[Containments\]\[\d+\](?:\[Applets\]\[\d+\])+)\n(?:(?!\[).*\n)*?plugin=org\.kde\.plasma\.bluetooth$", t): t += f"\n{g}[Shortcuts]\nglobal=Meta+Shift+F7\n"; print("raccourci Bluetooth :", g)
open(p, "w").write(t)"""

def poser(chemin, texte): vm.sh(f"echo {base64.b64encode(texte.encode()).decode()} | base64 -d > {chemin}; chmod 755 {chemin}")
def dans_session(c, delai=30): return vm.sh(f"u=$(id -u {COMPTE}); runuser -u {COMPTE} -- env XDG_RUNTIME_DIR=/run/user/$u DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$u/bus WAYLAND_DISPLAY=wayland-0 {c}", delai)
def lancer(c): return dans_session(f"systemd-run --user --collect --quiet {c}")
def fenetres():
    """{identifiant: (classe, titre, x, y, largeur, hauteur)}"""
    m = f"{time.monotonic_ns():x}"
    r = dans_session(f"bash /var/tmp/regard/fenetres.sh {m}", 15); t = vm.sh(f"for i in 1 2 3 4 5 6 7 8 9 10; do journalctl -b --no-pager -o cat -n 400 | grep -a -m1 'REGARD-{m} ' && break; sleep .2; done", 15) or ""
    if not (g := re.search(r"REGARD-\w+ (\[.*\])", t)): raise Echec(f"KWin ne donne pas la liste des fenêtres ({(r or '')[:120]})")
    return {w[0]: tuple(w[1:]) for w in json.loads(g[1])}
def etat_session():
    r = vm.sh(f"for i in $(loginctl list-sessions --no-legend | awk '$3 == \"{COMPTE}\" {{print $1}}'); do loginctl show-session $i -p Type -p Class -p State -p LockedHint --value | tr '\\n' ' '; echo; done", 10) or ""
    return next((l for l in map(str.split, r.splitlines()) if "wayland" in l and "user" in l), [])
def verrouillee(): return "yes" in etat_session()

# ─── Écran ───
def ecran():
    l, a, b = vm.pixels()
    if (l, a) != (LARGEUR, HAUTEUR): raise Echec(f"l'écran fait {l}x{a} au lieu de {LARGEUR}x{HAUTEUR}")
    return np.frombuffer(b, np.uint8).reshape(a, l, 3)
def ecart(a, b): return float((np.abs(a.astype(np.int16) - b).max(2) > 10).mean())          # part des pixels qui ont changé
def calme(delai=15, tours=4, marge=.0004):
    """Attend la fin des animations : plusieurs images de suite identiques. Rend la dernière, même si l'écran bouge encore (barre de progression…)."""
    fin, n, a = time.monotonic() + delai, 0, ecran()
    while n < tours and time.monotonic() < fin:
        time.sleep(.2); b = ecran(); n = n + 1 if ecart(a, b) < marge else 0; a = b
    return a

# ─── Captures ───
class Regard:
    """Une série : même langue, même thème. `base` est le bureau au repos, auquel on revient entre deux captures."""
    def __init__(s, serie, dossier): s.serie, s.dossier, s.n, s.base, s.vide = serie, dossier, 0, None, {}; os.makedirs(f"{o.sortie}/{dossier}", exist_ok=True)
    def reposer(s):
        """Revient au bureau : ferme menus et fenêtres, et le vérifie."""
        vm.souris(*REPOS); dans_session("systemctl --user stop 'regard-*' 2>/dev/null")
        for essai in range(4):
            f = fenetres(); reste = set(f) - set(s.vide)
            if not reste: break
            if essai: vm.touche("esc")
            time.sleep(1)
        else: constats.append(f"{s.serie} : encore ouvert après la fermeture : {', '.join(sorted({f[i][0] or '?' for i in reste}))}"); s.vide = f
        return calme()
    def garder(s, nom, image):
        s.n += 1; f = f"{s.dossier}/{s.n:02d}-{nom}.png"; Image.fromarray(image).save(f"{o.sortie}/{f}"); return f
    def voir(s, nom, titre, action, fermer=None, fenetre=None, change=.004, delai=25, image=None):
        """Une capture. action : ouvre l'écran. fenetre : largeur et hauteur minimales de la fenêtre attendue (classe en option).
        change : part de l'écran qui doit avoir changé, sinon rien ne s'est ouvert. image : remplace l'attente du calme."""
        t = time.monotonic(); fichier, raison = None, ""
        try:
            if vm.eteinte(): raise Echec("la machine s'est arrêtée")
            if time.time() > o.fin: raise Echec("plus assez de temps")
            action()
            if fenetre:
                l, h, classe = (*fenetre, "")[:3]; arrivees = lambda: [w for i, w in fenetres().items() if i not in s.vide and w[4] >= l and w[5] >= h and classe in w[0].lower()]
                attendre(arrivees, delai, "aucune fenêtre ne s'est ouverte", .3)
            elif not image: attendre(lambda: ecart(s.base, ecran()) >= change, delai, "rien n'a changé à l'écran", .3)
            i = image() if image else calme()
            if (e := ecart(s.base, i)) < change: raise Echec(f"l'écran est resté presque pareil ({e:.2%})")
            if len(np.unique(i[::9, ::9].reshape(-1, 3), axis=0)) < 40: raise Echec("l'écran est vide")
            fichier = s.garder(nom, i)
        except Echec as e:
            raison = str(e)
            try: f = s.garder(f"{nom}-MANQUEE", ecran()); detail = json.dumps(list(fenetres().values()), ensure_ascii=False) if not verrouillee() else "verrouillé"; print(f"   vu : {f} ; {detail}", flush=True)
            except Echec: pass
        vues.append((s.serie, titre, fichier, raison)); print(f"── {s.serie}, {titre} : {'réussie' if fichier else f'MANQUÉE, {raison}'} ({time.monotonic() - t:.0f} s)", flush=True)
        try:
            if fermer: fermer()
            s.reposer()
        except Echec as e: print(f"   retour au bureau : {e}", flush=True)
    def bureau(s):
        try:
            s.vide = fenetres(); s.base = s.reposer()
            for _ in range(6):          # plasmashell vient peut-être de se relancer : le bureau est encore noir
                if len(np.unique(s.base[::9, ::9].reshape(-1, 3), axis=0)) >= 100: break
                time.sleep(5); s.vide = fenetres(); s.base = s.reposer()
        except Echec as e: vues.append((s.serie, "Bureau", None, str(e))); s.base = np.zeros((HAUTEUR, LARGEUR, 3), np.uint8); return
        bords = [w for w in s.vide.values() if w[4] > 300 and (w[3] <= 4 or w[3] + w[5] >= HAUTEUR - 20) and w[5] < 200]
        vide = len(np.unique(s.base[::9, ::9].reshape(-1, 3), axis=0)) < 100; f = s.garder("bureau", s.base)
        raison = "l'écran est vide" if vide else "la barre ou le Dock manque" if len(bords) < 2 else ""
        vues.append((s.serie, "Bureau", None if raison else f, raison)); print(f"── {s.serie}, Bureau : {raison or 'réussie'} ; {json.dumps(list(s.vide.values()), ensure_ascii=False)}", flush=True)
    def appli(s, nom, titre, commande, classe): s.voir(nom, titre, lambda: lancer(f"--unit=regard-{nom} {commande}"), fenetre=(400, 300, classe), delai=45)
    def icones(s):
        """Milieu des icônes de la barre, de droite à gauche, trouvées sur l'image du bureau : heure, centre de contrôle, flèche, son, réseau, batterie."""
        z = s.base[8:27, LARGEUR // 2:].astype(np.int16); fond = np.median(z, 0); x = np.flatnonzero((np.abs(z - fond).max(2) > 60).any(0)) + LARGEUR // 2
        g = np.split(x, np.flatnonzero(np.diff(x) > 12) + 1); return [int(i[0] + i[-1]) // 2 for i in g if len(i)][::-1]
    def panneau(s, nom, titre, rang):
        def ouvrir():
            x = s.icones()
            if len(x) <= rang: raise Echec(f"icône absente de la barre ({len(x)} trouvées : {x})")
            vm.clic(x[rang], 17); vm.souris(*REPOS)          # sinon l'infobulle de l'icône cache le haut du panneau
        s.voir(nom, titre, ouvrir, fenetre=(180, 60), delai=12)
    def menu(s): s.voir("menu", "Menu", lambda: vm.touche("meta_l"), fenetre=(300, 300))
    def reglages(s):
        s.appli("reglages", "Réglages", "systemsettings", "systemsettings")
        def parcours():           # une catégorie, la recherche, une page (fenêtre centrée de la machine d'essai) ; chaque étape garde son image
            lancer("--unit=regard-reglages2 systemsettings")
            attendre(lambda: [w for w in fenetres().values() if w[4] >= 400 and w[5] >= 300 and "systemsettings" in w[0].lower()], 45, "Réglages ne s'ouvre pas", .3); time.sleep(2)
            dans_session("pkill -f io.github.kolunmi.Bazaar; true"); time.sleep(1); vm.clic(960, 196); time.sleep(4)          # la Boutique d'arrière-plan ne doit pas prendre les clics
            for nom, titre, geste in (("reglages-categorie", "Réglages : un groupe", lambda: vm.clic(583, 365)),
                                      ("reglages-recherche", "Réglages : recherche", lambda: (vm.clic(583, 249), [vm.touche(c) for c in "son"])),
                                      ("reglages-page", "Réglages : une page", lambda: vm.clic(583, 300))):
                geste(); time.sleep(2.5); vues.append((s.serie, titre, s.garder(nom, calme()), ""))
        s.voir("reglages-parcours", "Réglages : parcours", parcours, fenetre=(400, 300, "systemsettings"), delai=45)

def evenement(*e): vm.qmp("input-send-event", events=list(e))
def clic_droit(x, y):
    vm.souris(x, y); time.sleep(.3)
    for bas in (True, False): evenement({"type": "btn", "data": {"down": bas, "button": "right"}}); time.sleep(.08)
def appuyer(k, bas): evenement({"type": "key", "data": {"down": bas, "key": {"type": "qcode", "data": k}}}); time.sleep(.08)
def bulle(base, duree=3):
    """Pour ce qui s'efface tout seul : photographie en rafale et garde l'image la plus remplie."""
    fin, mieux = time.monotonic() + duree, (0, base)
    while time.monotonic() < fin: i = ecran(); mieux = max(mieux, (ecart(base, i), i), key=lambda x: x[0])
    return mieux[1]
def alt_tab(): appuyer("alt", True); vm.touche("tab")
def lacher(): vm.touche("esc"); appuyer("alt", False)

def visite(serie, dossier):          # les touches sont données par leur place sur un clavier américain : le compte est en AZERTY, Win+A est donc « q »
    dans_session("wpctl set-volume @DEFAULT_AUDIO_SINK@ 40%"); s = Regard(serie, dossier); s.bureau(); s.menu()
    s.voir("controle", "Centre de contrôle", lambda: vm.touche("meta_l", "q"), fenetre=(250, 250))
    s.voir("calendrier", "Calendrier", lambda: vm.clic(LARGEUR - 45, 17), fenetre=(250, 250))
    def bluetooth():
        vm.touche("meta_l", "shift", "f7")
        try: attendre(lambda: set(fenetres()) - set(s.vide), 6, "raccourci", .3)
        except Echec: constats.append(f"{serie} : panneau Bluetooth montré dans une fenêtre à part, son raccourci n'a pas répondu"); lancer("--unit=regard-bt plasmawindowed org.kde.plasma.bluetooth")
    print(f"   icônes de la barre : {s.icones()}", flush=True)
    for n, t, r in (("reseau", "Panneau Réseau", 4), ("son", "Panneau Son", 3), ("batterie", "Panneau Batterie", 5), ("masquees", "Icônes sous la flèche", 2)): s.panneau(n, t, r)
    s.voir("bluetooth", "Panneau Bluetooth", bluetooth, fenetre=(220, 120), delai=20)
    def copier():
        for t in ("sudo rpm-ostree status", "明日の打ち合わせは午後六時十五分からです。", "Rendez-vous jeudi à 14 h devant la gare, quai numéro 3.", "https://tippo-x.github.io/tippos"):
            dans_session(f"busctl --user call org.kde.klipper /klipper org.kde.klipper.klipper setClipboardContents s '{t}'"); time.sleep(.3)
        vm.souris(900, 420); time.sleep(.3); vm.touche("meta_l", "v")
    s.voir("presse-papiers", "Presse-papiers (Win+V)", copier, fenetre=(220, 150))
    s.voir("notification", "Notification", lambda: lancer("notify-send -a TippOS -i tippos -t 9000 -h boolean:transient:true 'Tout est prêt' 'Ton bureau est à jour. Rien à faire de ton côté.'"), fenetre=(200, 50), fermer=lambda: attendre(lambda: not set(fenetres()) - set(s.vide), 20, "la notification reste", 1))
    s.voir("volume", "Volume", lambda: vm.touche("volumeup"), image=lambda: bulle(s.base), change=.001)
    s.voir("clic-droit", "Clic droit du bureau", lambda: clic_droit(700, 420), fenetre=(120, 100))
    s.voir("menu-t", "Menu du T", lambda: vm.touche("meta_l", "x"), fenetre=(150, 100))
    s.appli("fichiers", "Fichiers", "dolphin", "dolphin"); s.reglages(); s.appli("jeux", "Jeux (appli TippOS)", "tippos-jeux", "jeux")
    def a_plusieurs(action, quoi):
        for n, c in (("fichiers", "dolphin"), ("reglages", "systemsettings"), ("jeux", "tippos-jeux")): lancer(f"--unit=regard-{n} {c}"); attendre(lambda: any(c.split("-")[-1] in w[0].lower() for w in fenetres().values()), 45, f"{c} ne s'ouvre pas", .5)
        ouvert = calme(); action(); attendre(lambda: ecart(ouvert, ecran()) > .01, 10, f"{quoi} ne montre rien", .2)
    s.voir("alt-tab", "Alt+Tab", lambda: a_plusieurs(alt_tab, "Alt+Tab"), fermer=lacher)
    s.voir("vue", "Vue d'ensemble", lambda: a_plusieurs(lambda: vm.touche("meta_l", "z"), "Win+W"), fermer=lambda: vm.touche("esc"))
    def verrou(): vm.touche("meta_l", "l"); attendre(verrouillee, 20, "pas de verrouillage", .5)
    def saisie(): verrou(); a = calme(); vm.clic(960, 700); attendre(lambda: ecart(a, ecran()) > .002, 15, "le champ du mot de passe ne vient pas", .2)
    def ouvrir(): vm.sh("loginctl unlock-sessions"); attendre(lambda: not verrouillee(), 20, "la session reste verrouillée", .5); time.sleep(1)
    s.voir("verrouillage", "Verrouillage", verrou, fermer=ouvrir, change=.01)
    s.voir("verrouillage-saisie", "Verrouillage, mot de passe", saisie, fermer=ouvrir, change=.01)
    s.voir("quitter", "Écran pour quitter", lambda: dans_session("busctl --user call org.kde.LogoutPrompt /LogoutPrompt org.kde.LogoutPrompt promptAll"), fermer=lambda: vm.touche("esc"), change=.05)

# ─── Déroulement ───
def bureau_pret(langue, delai=240):
    """Session ouverte dans la bonne langue, barre et Dock posés, écran d'attente parti."""
    attendre(etat_session, delai, "ouverture de la session", 2)
    attendre(lambda: int(re.sub(r"\D", "", dans_session("timeout 5 qdbus-qt6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript 'print(panels().length)'", 10) or "") or 0) >= 2, delai, "barre et Dock", 2)
    attendre(lambda: not vm.sh("pgrep -x ksplashqml", 10), delai, "fin de l'écran d'attente", 1)
    # plasmashell peut être en train de se relancer (pgrep vide) : on attend qu'il existe ET qu'il ait la bonne langue
    lu = [""]
    def langue_prete():
        lu[0] = vm.sh("p=$(pgrep -x plasmashell | head -1); [ -n \"$p\" ] && tr '\\0' '\\n' < /proc/$p/environ 2>/dev/null | grep ^LANG", 10) or ""
        return f"LANG={langue}" in lu[0]
    try: attendre(langue_prete, 90, f"session en {langue}", 2)
    except Echec: raise Echec(f"la session devait être en {langue} : {lu[0] or 'plasmashell absent ou sans LANG'} (vu après 90 s d'attente)")
def apparence(a):
    dans_session(f"systemd-run --user --wait --collect --quiet /usr/libexec/tippos/apparence {a}", 60); time.sleep(3); calme(30)
def note(titre, commande, delai=60):
    with open(f"{o.sortie}/systeme.txt", "a") as f: f.write(f"═══ {titre} ═══\n{vm.sh(commande, delai) or '(rien)'}\n\n")

def tout():
    os.makedirs("/tmp/regard", exist_ok=True)
    if subprocess.run(["iasl", "-p", "/tmp/regard/batterie", f"{ICI}/batterie.dsl"], capture_output=True).returncode == 0: os.environ["REGARD_ACPI"] = "/tmp/regard/batterie.aml"
    else: constats.append("pas de batterie simulée : iasl a refusé batterie.dsl")
    vm.demarrer([(o.disque, "Disque")], ram="10G"); attendre(lambda: vm.sh("echo oui", 5) == "oui", 240, "démarrage du système")
    attendre(lambda: vm.sh("systemctl is-active plasmalogin", 5) == "active", 240, "écran de connexion"); print(vm.sh(PREPARER, 60), flush=True)
    poser("/var/tmp/regard/bluetooth.py", open(f"{ICI}/bluetooth.py", encoding="utf-8").read()); vm.sh("systemd-run --quiet --unit=regard-bluetooth python3 /var/tmp/regard/bluetooth.py")
    poser("/var/tmp/regard/fenetres.js", FENETRES_JS); poser("/var/tmp/regard/fenetres.sh", FENETRES_SH); vm.sh("systemctl restart plasmalogin", 60); bureau_pret("fr_FR")
    print(f"   bureau prêt après {time.monotonic() - debut:.0f} s", flush=True)
    s = Regard("Premier démarrage", "accueil"); s.base = np.zeros((HAUTEUR, LARGEUR, 3), np.uint8); s.vide = {i: w for i, w in fenetres().items() if w[0] == "plasmashell"}
    s.voir("bienvenue", "Bienvenue", lambda: attendre(lambda: vm.sh("pgrep -f bin/tippos-bienvenue", 5), 90, "l'assistant ne s'ouvre pas", 1), fenetre=(500, 400, "bienvenue"), delai=40, fermer=lambda: vm.sh("pkill -f tippos-bienvenue; sleep 2"))
    # Les applis de base s'installent toutes seules au premier démarrage : sans attendre, le menu changerait d'une capture à l'autre
    try: attendre(lambda: vm.sh("cat /var/lib/tippos/applis", 5) in ("1", "2", "3"), min(420, max(1, o.fin - time.time() - 600)), "applis de base", 3)
    except Echec as e: constats.append(f"{e} : le menu et le Dock peuvent être incomplets")
    print(f"   applis de base prêtes après {time.monotonic() - debut:.0f} s", flush=True)
    poser("/var/tmp/regard/raccourci.py", RACCOURCI); dans_session("systemctl --user stop plasma-plasmashell"); print("  ", dans_session("HOME=/home/essai python3 /var/tmp/regard/raccourci.py"), flush=True); dans_session("systemctl --user start plasma-plasmashell"); bureau_pret("fr_FR"); calme(30)
    print("   batterie :", vm.sh("ls /sys/class/power_supply | tr '\\n' ' '"), "; Bluetooth :", vm.sh("bluetoothctl list; bluetoothctl devices"), flush=True)
    serie("Français, sombre", lambda t: (apparence("sombre"), visite(t, "sombre"))); serie("Français, clair", lambda t: (apparence("clair"), visite(t, "clair"))); serie("Japonais, sombre", japonais)
def serie(titre, faire):
    """Une série qui ne peut pas commencer n'empêche pas les suivantes."""
    try: faire(titre)
    except Echec as e: vues.append((titre, "Toute la série", None, str(e))); print(f"── {titre} : MANQUÉE, {e}", flush=True)
def japonais(titre):
    # La machine redémarre : la langue est lue à l'allumage, une simple reconnexion gardait le français
    apparence("sombre"); avant = vm.sh("cat /proc/sys/kernel/random/boot_id"); print("   japonais :", vm.sh(f"""localectl set-locale LANG=ja_JP.UTF-8; cat /etc/locale.conf; locale -a | grep -ci '^ja'; grep -rs LANG /home/{COMPTE}/.config/plasma-localerc /home/{COMPTE}/.config/environment.d /etc/environment /etc/xdg/plasma-localerc /var/lib/AccountsService/users
        echo LANG=ja_JP.UTF-8 > /etc/locale.conf; runuser -u {COMPTE} -- env HOME=/home/{COMPTE} kwriteconfig6 --file plasma-localerc --group Formats --key LANG ja_JP.UTF-8; sync"""), flush=True); vm.envoyer("systemctl reboot")
    attendre(lambda: (b := vm.sh("cat /proc/sys/kernel/random/boot_id", 5)) and b != avant, 240, "redémarrage"); bureau_pret("ja_JP"); calme(30)
    s = Regard(titre, "japonais"); s.bureau(); s.menu(); s.reglages()

def principal():
    try: tout()
    except Echec as e: constats.append(f"visite interrompue : {e}")
    except Exception: traceback.print_exc(); constats.append("visite interrompue : erreur du pilote, voir le journal")
    try:
        if not vm.eteinte():
            note("Disques (essai menage2)", "lsblk -o NAME,TYPE,FSTYPE,LABEL,MOUNTPOINTS,PARTTYPE; findmnt -o TARGET,SOURCE,FSTYPE; udisksctl dump | grep -E '^/org|HintIgnore|HintAuto|HintName|Id:|IdLabel|MountPoints' | head -80", 60)
            open(f"{o.sortie}/systeme.txt", "a").write("═══ Solid ═══\n" + (dans_session("solid-hardware6 list details | grep -E 'udi =|StorageVolume|Block.device|Volume.mountPoint|fsType|label|Drive.driveType|ignored' | head -120", 40) or "(rien)") + "\n\n")
            note("Image", "bootc status; rpm -q plasma-workspace kwin qt6-qtbase mesa-dri-drivers; uname -r"); r = dans_session("qdbus-qt6 org.kde.KWin /KWin org.kde.KWin.supportInformation", 20) or ""
            open(f"{o.sortie}/systeme.txt", "a").write("═══ KWin ═══\n" + r + "\n"); rendu = re.search(r"OpenGL renderer string: (.*)", r)
            effets = [e for e in ("glass", "blur", "magiclamp", "tippos_fenetres") if "true" in (dans_session(f"busctl --user call org.kde.KWin /Effects org.kde.kwin.Effects isEffectLoaded s {e}", 10) or "")]
            constats.append(f"rendu : {rendu[1] if rendu else 'sans OpenGL'} ; effets chargés : {', '.join(effets) or 'aucun'}")
            note("Programmes plantés", "coredumpctl --no-pager --no-legend list"); note("Erreurs du bureau", f"journalctl -b --no-pager -o short-monotonic _UID=$(id -u {COMPTE}) -p warning | grep -v REGARD | tail -n 200"); note("Applis installées", "flatpak list --app; grep -rh browser /etc/xdg/mimeapps.list /usr/share/applications/*mimeapps.list; runuser -u essai -- env HOME=/home/essai XDG_CURRENT_DESKTOP=KDE xdg-settings get default-web-browser; systemctl status tippos-applis --no-pager | head -20; df -h /var; free -m")
            vm.capture("dernier-ecran") if not vues or constats and "interrompue" in constats[0] else None
    except Echec as e: constats.append(str(e))
    finally:
        if not vm.eteinte(): vm.p.kill()

    PREVUES = 1 + 2 * 22 + 3; bonnes = sum(bool(v[2]) for v in vues); complet = bonnes == PREVUES
    titre = f"{o.image} : {bonnes} captures sur {PREVUES}" + ("" if complet else ", À REGARDER")
    if vues: planche(o.sortie, vues, titre, f"{o.sortie}/planche.jpg")
    l = [f"## {titre}", "", "| Série | Écran | Résultat |", "|---|---|---|"] + [f"| {s} | {n} | {'réussie' if f else f'**manquée** : {r}'} |" for s, n, f, r in vues if not f]
    if complet: l = l[:1]
    l += ["", *[f"- {c}" for c in constats], f"- durée de la visite : {(time.monotonic() - debut) / 60:.0f} min", "- les images sont dans l'artefact « regard » ; commencer par planche.jpg"]
    t = vm.propre("\n".join(l)) + "\n"; open(f"{o.sortie}/verdict.md", "w").write(t); print("\n" + t)
    if (r := os.environ.get("GITHUB_STEP_SUMMARY")): open(r, "a").write(t)
    for s, n, f, r in vues:
        if not f: print(f"::error title=Capture manquée::{s}, {n} : {r}")
    sys.exit(0 if complet else 1)
if __name__ == "__main__": principal()
