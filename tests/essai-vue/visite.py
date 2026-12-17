"""TEMPORAIRE : la vue d'ensemble dans une vraie session, puis avec un QML cassé exprès."""
import base64, os, re, sys, time, traceback
R = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, f"{R}/../../essais"); os.environ["PATH"] = f"{R}/machine:{os.environ['PATH']}"
import numpy as np
from PIL import Image, ImageDraw
from vm import VM, Echec, attendre, LARGEUR, HAUTEUR
S = "captures"; vm = VM("/tmp/vue", S); faites, bilan = [], []; C = "essai"; SO = "/usr/lib64/qt6/plugins/kwin/effects/plugins/tippos_vue.so"
def dire(t): bilan.append(t); print(t, flush=True)
def ses(c, d=30): return vm.sh(f"u=$(id -u {C}); runuser -u {C} -- env HOME=/home/{C} XDG_RUNTIME_DIR=/run/user/$u DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$u/bus WAYLAND_DISPLAY=wayland-0 {c}", d)
def lancer(c): return ses(f"systemd-run --user --collect --quiet {c}")
def ecran(): l, a, b = vm.pixels(); return np.frombuffer(b, np.uint8).reshape(a, l, 3)
def ecart(a, b): return 1.0 if a.shape != b.shape else float((np.abs(a.astype(np.int16) - b).max(2) > 10).mean())
def calme(d=12):
    fin, n, a = time.monotonic() + d, 0, ecran()
    while n < 4 and time.monotonic() < fin: time.sleep(.25); b = ecran(); n = n + 1 if ecart(a, b) < .0004 else 0; a = b
    return a
def photo(nom, attente=True): i = calme() if attente else ecran(); f = f"{S}/{len(faites)+1:02d}-{nom}.png"; Image.fromarray(i).save(f); faites.append(f); print("  photo", nom, flush=True); return i
def pid(): return (vm.sh("pgrep -x kwin_wayland", 8) or "").split()
def bouton(bas): vm.qmp("input-send-event", events=[{"type": "btn", "data": {"down": bas, "button": "left"}}]); time.sleep(.12)
def alt(bas): vm.qmp("input-send-event", events=[{"type": "key", "data": {"down": bas, "key": {"type": "qcode", "data": "alt"}}}]); time.sleep(.1)
def W(): vm.touche("meta_l", "z")          # clavier AZERTY : la touche W est à la place du Z américain
def session():
    vm.sh("systemctl restart plasmalogin", 60); time.sleep(8)
    try:
        attendre(lambda: vm.sh(f"pgrep -x -u {C} plasmashell", 8), 90, "ouverture de la session")
        attendre(lambda: (ses("timeout 5 qdbus-qt6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript 'print(panels().length)'", 10) or "").strip() in ("2", "3"), 180, "barre et Dock")
    except Echec as e:
        photo("session-manquee", False); dire(str(vm.sh("journalctl -b --no-pager -o cat | grep -iE 'plasmalogin|pam_|autologin|essai' | tail -30 | cut -c1-200; loginctl list-sessions; cat /etc/plasmalogin.conf.d/*"))); raise SystemExit(f"arrêt : {e}")
    attendre(lambda: not vm.sh("pgrep -x ksplashqml", 10), 120, "fin de l'attente", 1); time.sleep(4); vm.sh("pkill -f tippos-bienvenue; sleep 1"); vm.souris(330, 620); calme()
def etape(nom, f):
    try: f()
    except Echec as e: dire(f"!! {nom} : {e}")
def fenetres():
    for c, n in (("konsole --workdir /home/essai/Documents", "konsole"), ("dolphin /home/essai", "dolphin"), ("systemsettings", "systemsettings"), ("tippos-jeux", "tippos-jeux")): lancer(c); attendre(lambda: vm.sh(f"pgrep -f {n}"), 20, n); time.sleep(5)
def memes(avant, quoi):
    a = pid(); dire(f"{'==' if a == avant and len(a) == 1 else '!!'} KWin, {quoi} : processus {avant} puis {a}")

def boutique():
    cpu = "ps -eo comm,cputimes | awk '/bazaar|flatpak-sys/{s+=$2} END{print s+0}'"; recu = "cat /sys/class/net/e*/statistics/rx_bytes | awk '{s+=$1} END{printf \"%d\", s}'"; cache = f"/home/{C}/.cache/io.github.kolunmi.Bazaar"
    dire("boutique, avant : " + str(vm.sh(f"du -sm {cache} 2>&1; du -sm /var/lib/flatpak/appstream 2>&1; systemctl is-active tippos-applis; cat /var/lib/tippos/applis")))
    b0, c0, t0 = int(vm.sh(recu) or 0), int(vm.sh(cpu) or 0), time.monotonic(); lancer("env G_RESOURCE_OVERLAYS=/io/github/kolunmi/Bazaar=/usr/share/tippos/boutique bazaar"); time.sleep(3); photo("boutique-3s", False); time.sleep(6); photo("boutique-9s", False)
    avant, calmes, pic = -1, 0, 0
    while time.monotonic() - t0 < 270 and calmes < 4:
        time.sleep(3); c = int(vm.sh(cpu) or 0); pic = max(pic, int(vm.sh("ps -eo comm,rss | awk '/bazaar/{s+=$2} END{print int(s/1024)}'") or 0)); calmes = calmes + 1 if c - avant <= 1 else 0; avant = c
        if 30 < time.monotonic() - t0 < 36: photo("boutique-30s", False)
    dire(f"boutique, premier lancement : calme après {time.monotonic() - t0 - 12:.0f} s, {(int(vm.sh(recu) or 0) - b0) / 1e6:.0f} Mo reçus, {avant - c0} s de processeur, {pic} Mo de mémoire au plus ; " + str(vm.sh(f"du -sm {cache} /var/lib/flatpak/appstream 2>&1"))); photo("boutique-prete", False)
    vm.sh("pkill -f bazaar; sleep 3"); t = time.monotonic(); lancer("env G_RESOURCE_OVERLAYS=/io/github/kolunmi/Bazaar=/usr/share/tippos/boutique bazaar"); time.sleep(3); photo("boutique-2e-fois-3s", False); time.sleep(4); photo("boutique-2e-fois-7s", False)
    fenetres(); vm.souris(40, 1000); W(); time.sleep(1.5); photo("vue-avec-boutique"); vm.touche("esc"); time.sleep(1); alt(True); vm.touche("tab"); time.sleep(1.5); photo("alttab-avec-boutique", False); vm.touche("esc"); alt(False); vm.sh("pkill -f bazaar"); time.sleep(2)

def sain():
    p = pid(); vm.sh("pgrep -x konsole") or fenetres(); vm.souris(330, 620); photo("bureau"); W(); time.sleep(1.5); photo("vue"); memes(p, "vue ouverte")
    vm.souris(1000, 420); time.sleep(.5); photo("survol"); vm.souris(40, 1000); vm.touche("down"); vm.touche("right"); photo("clavier")
    vm.clic(1050, 65); time.sleep(1); vm.souris(40, 1000); i = photo("bureau-ajoute")
    def glisser():
        vm.souris(1150, 380); time.sleep(.4); bouton(True)
        for k in range(1, 26): vm.souris(1150 - k * 190 // 25, 380 - k * 315 // 25); time.sleep(.03)
        time.sleep(.4); photo("glisse", False); bouton(False); time.sleep(1); vm.souris(40, 1000); photo("glisse-fini"); memes(p, "fenêtre glissée vers l'autre bureau")
        dire("bureaux des fenêtres : " + str(ses("bash -c 'for i in $(qdbus-qt6 org.kde.KWin /VirtualDesktopManager org.freedesktop.DBus.Properties.Get org.kde.KWin.VirtualDesktopManager count); do echo $i; done'")))
    etape("glisser", glisser)
    vm.touche("b"); vm.touche("o"); vm.touche("u"); time.sleep(2.5); photo("recherche", False); vm.touche("esc"); vm.touche("esc"); time.sleep(1); photo("fermee")
    vm.touche("meta_l", "g"); time.sleep(1.5); photo("grille"); vm.touche("esc"); time.sleep(1)
    def at(): alt(True); vm.touche("tab"); time.sleep(1.5); photo("alttab", False); vm.touche("esc"); alt(False)
    etape("alttab", at); memes(p, "après Alt+Tab")
    ses("systemd-run --user --wait --collect --quiet /usr/libexec/tippos/apparence clair", 60); time.sleep(5); W(); time.sleep(1.5); vm.souris(1000, 420); photo("clair-vue"); vm.touche("esc"); time.sleep(1); etape("alttab", at)
    ses("systemd-run --user --wait --collect --quiet /usr/libexec/tippos/apparence sombre", 60); time.sleep(4); memes(p, "fin de la visite")
def demarrer():
    vm.demarrer([("/tmp/disque/tippos.raw", "Disque")], ram="10G"); attendre(lambda: vm.sh("echo oui", 5) == "oui", 240, "démarrage"); attendre(lambda: vm.sh("systemctl is-active plasmalogin", 5) == "active", 240, "écran de connexion")
def rallumer(panne="", ecran2=False):
    """Machine éteinte puis rallumée : KWin est forcément neuf, et charge le fichier posé avant l'écran de connexion."""
    vm.sh(f"echo '{panne}' > /etc/essai-panne; sync"); dire("machine éteinte proprement : " + str(vm.arreter())); os.environ.pop("ECRAN2", 0)
    if ecran2: os.environ["ECRAN2"] = "1"
    demarrer()
    attendre(lambda: vm.sh(f"pgrep -x -u {C} plasmashell", 8), 120, "ouverture de la session"); attendre(lambda: (ses("timeout 5 qdbus-qt6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript 'print(panels().length)'", 10) or "").strip() in ("2", "3", "4"), 180, "barre et Dock")
    attendre(lambda: not vm.sh("pgrep -x ksplashqml", 10), 120, "fin de l'attente", 1); time.sleep(5); vm.sh("pkill -f tippos-bienvenue; sleep 1")
def deux_ecrans():
    rallumer(ecran2=True); p = pid(); fenetres(); dire("écrans : " + re.sub(r"\x1b\[[0-9;]*m", "", str(ses("env QT_QPA_PLATFORM=wayland kscreen-doctor -o"))).replace("\n", " ")[:700]); W(); time.sleep(3); photo("ecran1")
    f = f"{S}/{len(faites)+1:02d}-ecran2.png"; vm.qmp("screendump", filename=os.path.abspath(f), format="png", device="ecran2", head=0); faites.append(f); vm.touche("esc"); time.sleep(1); photo("ecran1-ferme"); memes(p, "deux écrans")
def panne(n, quoi):
    dire(f"--- {n} : {quoi}"); rallumer(n); p = pid(); voulu = vm.sh(f"sha256sum < /usr/share/essai-vue/{n}.so | cut -c1-12"); charge = vm.sh(f"sha256sum < /proc/{p[0]}/root{SO} | cut -c1-12"); lie = vm.sh(f"grep -c tippos_vue.so /proc/{p[0]}/maps")
    dire(f"{n}, KWin numéro {p}, effet cassé attendu {voulu}, vu par KWin {charge}, relié {lie} fois"); fenetres(); vm.souris(40, 1000); time.sleep(1); b = calme(); ouvertes, fermees, stables = [], [], []
    for k in (1, 2, 3):
        W(); time.sleep(1.5); photo(f"{n}-ouverture{k}", False); time.sleep(4.5); i = ecran(); photo(f"{n}-ouverture{k}-6s", False); e = ecart(b, i); ouvertes.append(e > .2)
        if e > .05: vm.touche("esc"); time.sleep(2)
        f = ecart(b, ecran()); fermees.append(f < .05); stables.append(pid() == p and len(p) == 1); dire(f"{n}, Win+W n° {k} : {e:.0%} de l'écran changé après 6 s, {f:.1%} une fois refermée, KWin {pid()}")
    vm.touche("meta_l"); time.sleep(2.5); clavier = ecart(b, ecran()); photo(f"{n}-menu", False); vm.touche("esc"); stables.append(pid() == p)
    j = str(vm.sh("journalctl -b --no-pager -o cat | grep -aE 'Vue TippOS|valeurJamais|Could not create a view|QML illisible|Main.qml' | sort | uniq -c | cut -c1-260")); plantes = str(vm.sh("coredumpctl --no-pager --no-legend list --since \"$(uptime -s)\" 2>&1 | grep -c kwin_wayland"))
    dire(f"{n}, journal : {j}\n{n}, plantages de KWin : {plantes}")
    conditions = {"effet cassé chargé": voulu == charge and lie not in (None, "0"), "reprise annoncée": "reprise de la vue" in j, "vue de KWin ouverte": all(ouvertes), "bureau rendu": all(fermees), "clavier vivant": clavier > .02, "même processus": all(stables), "aucun plantage": plantes.strip() == "0"}
    dire(f"VERDICT {n} : {'PROUVÉ' if all(conditions.values()) else 'PAS PROUVÉ'} ; " + ", ".join(f"{c} : {'oui' if v else 'NON'}" for c, v in conditions.items()))
try:
    demarrer()
    vm.sh(f"""systemctl stop uupd.timer tippos-maj-notif.timer; mkdir -p /etc/plasmalogin.conf.d /etc/tippos; hostnamectl hostname tippos; useradd -m -G wheel -c 'Compte essai' {C} && head -c 24 /dev/urandom | base64 | sed 's/^/{C}:/' | chpasswd
echo fr:oss > /etc/tippos/clavier; localectl set-locale LANG=fr_FR.UTF-8
printf '[Autologin]\\nUser={C}\\nSession=plasma.desktop\\n' > /etc/plasmalogin.conf.d/60-essai.conf; touch /etc/essai-panne
printf '[Unit]\nBefore=plasmalogin.service\nAfter=local-fs.target\n[Service]\nType=oneshot\nRemainAfterExit=yes\nExecStart=/bin/bash -c "n=$(cat /etc/essai-panne); [ -z \\"$n\\" ] || mount --bind /usr/share/essai-vue/$n.so {SO}"\n[Install]\nWantedBy=graphical.target\n' > /etc/systemd/system/essai-panne.service
cat > /usr/local/bin/essai-panne <<'FIN'
#!/bin/bash
n=$(cat /etc/essai-panne); [ -z "$n" ] || mount --bind /usr/share/essai-vue/$n.so {SO}
FIN
chmod 755 /usr/local/bin/essai-panne; sed -i 's#^ExecStart=.*#ExecStart=/usr/local/bin/essai-panne#' /etc/systemd/system/essai-panne.service
restorecon -R /etc/plasmalogin.conf.d /etc/tippos /etc/systemd/system /var/usrlocal 2>/dev/null; systemctl daemon-reload; systemctl enable essai-panne.service""", 60)
    session(); etape("applis de base", lambda: attendre(lambda: vm.sh("cat /var/lib/tippos/applis", 5) in ("1", "2", "3"), 420, "applis de base", 3))
    etape("boutique", boutique); etape("effet sain", sain)
    etape("panne 1", lambda: panne("panne1", "QML illisible")); etape("panne 2", lambda: panne("panne2", "QML qui se charge mais ne peut pas s'ouvrir"))
    etape("panne 3", lambda: panne("panne3", "coquille illisible"))
    etape("deux écrans", deux_ecrans)
    dire("erreurs QML : " + str(vm.sh("journalctl -b --no-pager -o cat | grep -aE 'tippos/vue|alttab|titres.js' | sort | uniq -c | sort -rn | head -12 | cut -c1-260")))
except Echec as e: dire(f"!! interrompue : {e}")
except SystemExit as e: dire(f'!! {e}')
except Exception: traceback.print_exc(); dire("!! erreur du pilote")
finally:
    open(f"{S}/bilan.txt", "w").write("\n".join(bilan))
    if not vm.eteinte(): vm.p.kill()
    f = Image.new("RGB", (1920, 380 * ((len(faites) + 2) // 3)), "#333"); d = ImageDraw.Draw(f)
    for i, n in enumerate(faites):
        try: im = Image.open(n).convert("RGB"); im.thumbnail((632, 356)); f.paste(im, (i % 3 * 640, i // 3 * 380)); d.text((i % 3 * 640 + 4, i // 3 * 380 + 360), os.path.basename(n), "white")
        except OSError: pass
    f.save(f"{S}/planche.png")
