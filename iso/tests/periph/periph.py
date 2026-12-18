#!/usr/bin/env python3
"""Périphériques dans la vraie session TippOS (VM) : souris (Confort), téléphone (Mon PC), imprimante et scanner simulés sur l'hôte.
  periph.py --disque tippos.raw --sortie captures        (le pont brp2, ippeveprinter et escl.py sont posés avant par le workflow)"""
import json, os, re, sys, time
ICI = os.path.dirname(os.path.abspath(__file__)); a = sys.argv[1:]
sys.argv = ["regard.py"] + a; sys.path.insert(0, os.path.join(ICI, "../regard"))
import regard as R
os.environ["PATH"] = f"{ICI}/machine:{os.environ['PATH']}"
from vm import Echec, attendre
vm, COMPTE = R.vm, R.COMPTE; SORTIE = R.o.sortie; verdicts = []
def preuve(nom, ok, detail=""):
    verdicts.append((nom, bool(ok), str(detail)[:300])); print(f"PREUVE {'OK' if ok else 'KO'} : {nom} :: {str(detail)[:600]}", flush=True)
def sess(script, delai=60):
    R.poser("/var/tmp/p2.sh", script); return R.dans_session("bash /var/tmp/p2.sh", delai) or ""
def json_de(t):
    m = re.search(r"^\{.*\}$", t, re.M); return json.loads(m[0]) if m else {}
def mice(): return json_de(sess("/usr/libexec/tippos/confort etat")).get("souris", [])
def kwin(ev, prop): return sess(f"busctl --user get-property org.kde.KWin /org/kde/KWin/InputDevice/{ev} org.kde.KWin.InputDevice {prop}").strip()
def kcm(): return sess("grep -A8 '^\\[Libinput\\]' ~/.config/kcminputrc || echo '(pas de groupe Libinput)'").strip()
def usb(): return next((x for x in mice() if "USB Mouse" in x["nom"]), None)
def attendre_souris(delai=30): return attendre(usb, delai, "KWin ne voit pas la souris USB", 1.5)
def diag(): return sess("pgrep -x kwin_wayland || echo KWIN-ABSENT; journalctl --user -b --no-pager -o cat -n 400 | grep -i -E 'kwin|libinput|segfault|abort' | tail -8") 
def section(nom, f):
    print(f"\n══════ {nom} ══════", flush=True)
    try: f()
    except Exception as e: preuve(nom + " (déroulement)", False, repr(e)); import traceback; traceback.print_exc()

def souris():
    vm.qmp("device_add", driver="usb-mouse", id="sourisp2"); time.sleep(6)
    R.poser("/var/tmp/p2dump.py", """import json, subprocess
def bj(*a):
    r = subprocess.run(["busctl", "--user", "--json=short", *a], capture_output=True, text=True)
    try: return json.loads(r.stdout)
    except ValueError: return {"data": [{}]}
for e in bj("get-property", "org.kde.KWin", "/org/kde/KWin/InputDevice", "org.kde.KWin.InputDeviceManager", "devicesSysNames")["data"]:
    r = bj("call", "org.kde.KWin", "/org/kde/KWin/InputDevice/" + e, "org.freedesktop.DBus.Properties", "GetAll", "s", "org.kde.KWin.InputDevice")["data"][0]
    print(e, {k: (v.get("data") if isinstance(v, dict) else v) for k, v in r.items() if k in ("name", "sysName", "pointer", "keyboard", "touchpad", "tabletPad", "touch", "vendor", "product") or "upports" in k and "Accel" in k or k in ("pointerAcceleration", "scrollFactor", "naturalScroll", "pointerAccelerationProfileFlat")})
""")
    print("   appareils KWin :\n" + sess("python3 /var/tmp/p2dump.py 2>&1; /usr/libexec/tippos/confort etat 2>&1 | tail -c 900"), flush=True)
    m = [attendre_souris()]; ev = m[0]["id"]
    print("   appareils vus par KWin :", sess("for e in $(busctl --user get-property org.kde.KWin /org/kde/KWin/InputDevice org.kde.KWin.InputDeviceManager devicesSysNames | tr -d '\"' | cut -d' ' -f3-); do echo $e $(busctl --user get-property org.kde.KWin /org/kde/KWin/InputDevice/$e org.kde.KWin.InputDevice name) $(busctl --user get-property org.kde.KWin /org/kde/KWin/InputDevice/$e org.kde.KWin.InputDevice supportsPointerAcceleration); done"), flush=True)
    avant = m[0]; print("   avant :", avant, "\n   kcminputrc avant :", kcm(), flush=True)
    c = "/usr/libexec/tippos/confort souris " + ev
    for nom, v in (("vitesse", "0.6"), ("defilement", "2.5"), ("naturel", "oui"), ("plate", "oui")): sess(f"{c} {nom} {v}")
    live = {p: kwin(ev, p) for p in ("pointerAcceleration", "scrollFactor", "naturalScroll", "pointerAccelerationProfileFlat")}; k = kcm()
    preuve("souris : KWin a pris les 4 réglages à chaud", live == {"pointerAcceleration": "d 0.6", "scrollFactor": "d 2.5", "naturalScroll": "b true", "pointerAccelerationProfileFlat": "b true"}, live)
    preuve("souris : kcminputrc a les 4 clés (comme les Réglages de KDE)", all(x in k for x in ("PointerAcceleration=0.6", "ScrollFactor=2.5", "NaturalScroll=true", "PointerAccelerationProfile=1")), k)
    print("   KWin après les réglages :", diag(), flush=True)
    vm.qmp("device_del", id="sourisp2"); attendre(lambda: not usb(), 20, "la souris reste vue", 1.5); time.sleep(1)
    vm.qmp("device_add", driver="usb-mouse", id="sourisp2"); m2 = [attendre_souris()]; ev2 = m2[0]["id"]; time.sleep(2)
    live2 = {p: kwin(ev2, p) for p in ("pointerAcceleration", "scrollFactor", "naturalScroll", "pointerAccelerationProfileFlat")}
    preuve("souris : les réglages survivent à une reconnexion (KWin les relit dans kcminputrc)", live2 == live, f"{ev}->{ev2} {live2}")
    R.lancer("--unit=p2-confort tippos-confort"); time.sleep(10); vm.souris(900, 500); vm.touche("end"); time.sleep(2); vm.capture("confort-souris-reel")
    sess("pkill -x tippos-confort; true"); e = json_de(sess("/usr/libexec/tippos/confort defaut"))
    k = kcm(); live3 = {p: kwin(ev2, p) for p in live}
    preuve("souris : « tout remettre » rend les valeurs d'origine dans KWin et supprime les clés", live3 == {"pointerAcceleration": "d 0", "scrollFactor": "d 1", "naturalScroll": "b false", "pointerAccelerationProfileFlat": "b false"} and "ScrollFactor" not in k, f"{live3} / {k}")

def telephone():
    pg = lambda: sess("pgrep -x kdeconnectd >/dev/null && echo tourne || echo rien").strip()
    avant = (pg(), sess("systemctl --user is-active tippos-kdeconnect.service; pgrep -x kdeconnect-app >/dev/null && echo appli-ouverte || echo appli-fermee").split())
    preuve("téléphone : avant le clic, rien ne tourne", avant == ("rien", ["inactive", "appli-fermee"]), avant)
    print("   pare-feu :", vm.sh("firewall-cmd --get-active-zones; firewall-cmd --zone=FedoraWorkstation --list-ports; for p in 1714/tcp 1714/udp 1716/tcp 1764/tcp 1764/udp; do echo $p $(firewall-cmd --zone=FedoraWorkstation --query-port=$p); done; firewall-cmd --zone=FedoraWorkstation --query-port=1714-1764/tcp"), flush=True)
    ouverts = vm.sh("for p in 1714/tcp 1714/udp 1716/tcp 1716/udp 1764/tcp 1764/udp; do firewall-cmd --zone=FedoraWorkstation --query-port=$p; done | sort | uniq -c").strip()
    preuve("téléphone : le pare-feu (zone FedoraWorkstation) laisse passer 1714-1764 TCP et UDP, sans rien ouvrir", re.fullmatch(r"6 yes", ouverts), ouverts)
    R.lancer("--unit=p2-tel -p KillMode=process /usr/libexec/tippos/monpc telephone"); r = "code=0"; f = []      # lancé comme par l'appli : depuis l'environnement de la session
    try: attendre(lambda: (f.clear(), f.extend(w for w in R.fenetres().values() if "connect" in (w[0] + w[1]).lower()))[1] or f, 40, "pas de fenêtre KDE Connect", 2)
    except Echec:
        print("   fenêtres :", list(R.fenetres().values()), sess("pgrep -a kdeconnect"), flush=True)
        R.lancer("--unit=p2-kc -p StandardOutput=file:/tmp/kc.log -p StandardError=file:/tmp/kc.log kdeconnect-app"); time.sleep(12)
        print("   kdeconnect-app lancé à la main :", sess("cat /tmp/kc.log | head -20; pgrep -a kdeconnect-app"), [w for w in R.fenetres().values() if "connect" in (w[0] + w[1]).lower()], flush=True)
    apres = sess("pgrep -a kdeconnectd; systemctl --user is-active tippos-kdeconnect.service; ss -tulnp 2>/dev/null | grep -E ':17(1[4-9]|[2-5][0-9]|6[0-4]) ' | head -4")
    preuve("téléphone : après le clic, kdeconnectd tourne et la fenêtre d'association est ouverte", "kdeconnectd" in apres and "code=0" in r and f, f"{r} | {apres} | {f}")
    vm.capture("telephone-apres-clic")

def imprimante():
    R.poser("/var/tmp/p2-nic.sh", """n=$(ip -o link | awk '/52:54:00:12:34:99/ {gsub(":","",$2); print $2}'); echo nic=$n
nmcli connection add type ethernet ifname $n con-name tp2 ipv4.method manual ipv4.addresses 10.77.0.2/24 ipv6.method link-local >/dev/null; nmcli connection up tp2 | tail -1; ip -br addr show $n""")
    t0 = time.monotonic(); print("  ", vm.sh("bash /var/tmp/p2-nic.sh", 60), flush=True)
    print("   avahi :", vm.sh("systemctl is-active avahi-daemon.socket avahi-daemon cups cups-browsed; systemctl show avahi-daemon -p ActiveEnterTimestampMonotonic; cat /proc/uptime"), flush=True)
    vu = lambda: vm.sh("lpinfo --include-schemes dnssd -v 2>&1 | head -5", 40) or ""
    attendre(lambda: "Imprimante" in vu(), 150, "l'imprimante simulée n'apparaît pas", 3)
    delai = time.monotonic() - t0; print(f"   imprimante vue {delai:.0f} s après la carte réseau :", vu(), flush=True)
    preuve("imprimante : IPP Everywhere simulée découverte par mDNS, elle apparaît seule dans la liste des destinations", "Imprimante" in (vm.sh("lpstat -e") or ""), f"{delai:.0f} s après la carte réseau ; avahi depuis : " + (vm.sh("systemctl show avahi-daemon -p ActiveEnterTimestamp --value; date '+%F %T'") or ""))
    print("   destinations vues par les applis (cupsEnumDests, sans rien ajouter) :", vm.sh("lpstat -e; lpstat -v 2>&1 | head -3; lpstat -p 2>&1 | head -3; grep -v '^#' /etc/cups/cups-browsed.conf | grep -v '^$'"), flush=True)
    attendre(lambda: re.search(r"(ipp://\S+:8631\S*)", vm.sh("ippfind -T 8 _ipp._tcp 2>&1", 30) or ""), 90, "pas d'URI IPP", 3); uri = re.search(r"(ipp://\S+:8631\S*)", vm.sh("ippfind -T 8 _ipp._tcp", 30))[1]; print("   URI IPP :", uri, flush=True)
    print("   ajout sans pilote :", vm.sh(f"lpadmin -p simulee -E -v '{uri}' -m everywhere 2>&1; lpstat -p simulee; lpoptions -p simulee | head -c 300", 90), flush=True)
    print("   impression :", vm.sh("lp -d simulee /usr/share/cups/data/testprint 2>&1", 30), flush=True)
    attendre(lambda: any(f.endswith((".pdf", ".pwg", ".urf", ".jpg", ".ras")) or "." in f for f in os.listdir("/tmp/p2-spool")) if os.path.isdir("/tmp/p2-spool") else False, 90, "rien n'est arrivé à l'imprimante simulée", 3)
    recu = sorted(os.listdir("/tmp/p2-spool")); preuve("imprimante : la page d'essai est arrivée à l'imprimante simulée, sans pilote", recu, recu)

def scanner():
    sc = lambda: vm.sh("scanimage -L 2>&1", 60) or ""
    t0 = time.monotonic(); r = ""
    try: attendre(lambda: "device" in (r := sc()) and "airscan" in r, 90, "scanner non listé", 4)
    except Echec: pass
    print("   scanimage -L :", r, flush=True); j = sess("/usr/libexec/tippos/monpc scanner"); print("   monpc scanner :", j, flush=True)
    preuve("scanner : eSCL simulé listé par scanimage -L, repris par Mon PC", "airscan" in r and json_de(j).get("scanners") and json_de(j).get("skanpage") is False, j)
    print("   Skanpage sur Flathub :", sess("flatpak remote-info flathub org.kde.skanpage 2>&1 | head -4", 90), flush=True)

def tout():
    os.makedirs("/tmp/regard", exist_ok=True)
    vm.demarrer([(R.o.disque, "Disque")], ram="10G"); attendre(lambda: vm.sh("echo oui", 5) == "oui", 240, "démarrage du système")
    attendre(lambda: vm.sh("systemctl is-active plasmalogin", 5) == "active", 240, "écran de connexion"); print(vm.sh(R.PREPARER, 60), flush=True)
    R.poser("/var/tmp/regard/fenetres.js", R.FENETRES_JS); R.poser("/var/tmp/regard/fenetres.sh", R.FENETRES_SH); vm.sh("systemctl restart plasmalogin", 60); R.bureau_pret("fr_FR")
    print("   bureau prêt ; image :", vm.sh("rpm -q kwin; grep -c . /proc/cpuinfo >/dev/null; uptime -p"), flush=True); R.calme(30)
    for n, f in (("Souris", souris),): section(n, f)
try: tout()
finally:
    if not vm.eteinte(): vm.p.kill()
    t = "\n".join(f"- {'OK' if ok else '**KO**'} {n} : {d}" for n, ok, d in verdicts); open(f"{SORTIE}/verdict.md", "w").write(t + "\n"); print("\n" + t)
sys.exit(0 if verdicts and all(ok for _, ok, _ in verdicts) else 1)
