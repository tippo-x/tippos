"""Machine virtuelle des essais : QEMU piloté comme par un humain (écran, souris, clavier).
Pour savoir ce qui se passe à l'intérieur sans modifier le disque, un shell root est offert au système par le matériel
virtuel : deux réglages systemd passés par SMBIOS (man systemd.system-credentials) l'ouvrent sur un port virtio."""
import base64, json, os, re, socket, subprocess, time, uuid

LARGEUR, HAUTEUR = 1920, 1080
OVMF = "/usr/share/OVMF/OVMF_{}_4M{}.fd"
SERVICE = """[Unit]
Description=Console des essais automatiques
StartLimitIntervalSec=0
[Service]
ExecStart=/bin/bash -c 'exec 0<>/dev/virtio-ports/essais 1>&0 2>&1; exec /bin/bash'
Restart=always
RestartSec=2
"""
AVEC = "[Unit]\nWants=essais.service\n"
REGLAGES = {"systemd.extra-unit.essais.service": SERVICE, "systemd.unit-dropin.multi-user.target": AVEC, "systemd.unit-dropin.anaconda.target": AVEC}

class Echec(Exception): pass

def attendre(condition, delai, quoi, pas=2):
    """Rend la première réponse vraie de `condition` ; échoue après `delai` secondes."""
    fin = time.monotonic() + delai
    while time.monotonic() < fin:
        if (r := condition()): return r
        time.sleep(pas)
    raise Echec(f"{quoi} : rien après {delai} s")

class VM:
    def __init__(s, dossier, sortie, secure_boot=False):
        """secure_boot : micrologiciel d'un PC du commerce, Secure Boot activé avec les clés Microsoft et aucune autre."""
        s.cles = ".ms" if secure_boot else ""; s.d, s.sortie, s.p, s.n, s.discret = dossier, sortie, None, 0, False; s.debit_cle = 0          # Mo/s ; 0 : sans limite
        os.makedirs(dossier, exist_ok=True); os.makedirs(sortie, exist_ok=True)
        subprocess.run(["cp", OVMF.format("VARS", s.cles), f"{dossier}/vars.fd"], check=True)          # mémoire du micrologiciel, gardée d'un démarrage à l'autre

    # ─── Marche et arrêt ───
    def demarrer(s, disques, iso=None, ram="8G", coeurs=4, affichage=None):
        """disques : [(fichier, modèle affiché)]. Avec une ISO, la machine démarre dessus et s'éteint au lieu de redémarrer."""
        for f in ("qmp.sock", "agent.sock"):
            if os.path.exists(f"{s.d}/{f}"): os.remove(f"{s.d}/{f}")
        c = ["qemu-system-x86_64", "-machine", "q35,smm=on" if s.cles else "q35", *(["-global", "driver=cfi.pflash01,property=secure,value=on"] if s.cles else []), "-accel", "kvm", "-cpu", "host", "-smp", str(coeurs), "-m", ram, "-display", "none", *(["-no-reboot"] if iso else []),
             "-drive", f"if=pflash,format=raw,readonly=on,file={OVMF.format('CODE', s.cles)}", "-drive", f"if=pflash,format=raw,file={s.d}/vars.fd",
             "-device", affichage or f"virtio-vga,xres={LARGEUR},yres={HAUTEUR}", "-device", "virtio-scsi-pci,id=scsi",
             "-netdev", "user,id=n0", "-device", "virtio-net-pci,netdev=n0", "-device", "qemu-xhci", "-device", "usb-tablet", "-device", "virtio-rng-pci",
             "-audiodev", "none,id=a", "-device", "intel-hda", "-device", "hda-duplex,audiodev=a",
             "-device", "virtio-serial-pci", "-chardev", f"socket,id=agent,path={s.d}/agent.sock,server=on,wait=off", "-device", "virtserialport,chardev=agent,name=essais",
             "-qmp", f"unix:{s.d}/qmp.sock,server=on,wait=off"]
        for i, (f, modele) in enumerate(disques):
            c += ["-drive", f"file={f},format=raw,if=none,id=d{i},cache=unsafe,discard=unmap", "-device", f"scsi-hd,drive=d{i},bus=scsi.0,vendor=Essai,product={modele},serial=ESSAI{i},rotation_rate=1"]
        if iso: c += ["-drive", f"file={iso},format=raw,media=cdrom,readonly=on,if=none,id=cd" + (f",throttling.bps-read={s.debit_cle * 10**6}" if s.debit_cle else ""), "-device", "scsi-cd,drive=cd,bus=scsi.0,bootindex=0"]
        for nom, texte in REGLAGES.items(): c += ["-smbios", f"type=11,value=io.systemd.credential.binary:{nom}={base64.b64encode(texte.encode()).decode()}"]
        s.p = subprocess.Popen(c, stdin=subprocess.DEVNULL); s.tampon = b""; s.redemarrages = 0
        s.q = attendre(lambda: s._connecter("qmp.sock"), 20, "démarrage de QEMU", .3); s.f = s.q.makefile("rw"); s.f.readline(); s.qmp("qmp_capabilities")
        s.agent = s._connecter("agent.sock"); s.agent.settimeout(1)
    def _connecter(s, f):
        if s.p.poll() is not None: raise Echec(f"QEMU s'est arrêté (code {s.p.returncode})")
        k = socket.socket(socket.AF_UNIX); k.settimeout(30)
        try: k.connect(f"{s.d}/{f}"); return k
        except OSError: k.close()
    def eteinte(s): return s.p is None or s.p.poll() is not None
    def arreter(s):
        """Arrêt propre, puis forcé si le système ne répond plus. Rend vrai si l'arrêt a été propre."""
        if s.eteinte(): return True
        s.envoyer("systemctl poweroff")
        try: s.p.wait(120); return True
        except subprocess.TimeoutExpired: s.p.kill(); s.p.wait(); return False
    def qmp(s, commande, **arguments):
        try:
            s.f.write(json.dumps({"execute": commande, "arguments": arguments}) + "\n"); s.f.flush()
            while True:
                l = s.f.readline()
                if not l: raise Echec("la machine s'est éteinte toute seule")
                r = json.loads(l); s.redemarrages += r.get("event") == "RESET"
                if "error" in r: raise Echec(f"QEMU refuse {commande} : {r['error'].get('desc')}")
                if "return" in r: return r["return"]
        except OSError: raise Echec("la machine ne répond plus")

    # ─── Écran ───
    def capture(s, nom):
        if s.discret: return print("    pas de capture : un mot de passe pourrait être visible", flush=True)
        s.n += 1; f = f"{s.sortie}/{s.n:02d}-{nom}.png"; s.qmp("screendump", filename=f, format="png"); print(f"    capture {os.path.basename(f)}", flush=True)
    def pixels(s):
        f = f"{s.d}/ecran.ppm"; s.qmp("screendump", filename=f)
        with open(f, "rb") as h: h.readline(); l, a = map(int, h.readline().split()); h.readline(); return l, a, h.read()
    def part(s, x0, y0, x1, y1, couleurs, marge=12):
        """Part de la zone peinte dans une de ces couleurs (0 à 1)."""
        l, a, p = s.pixels(); n = t = 0
        if (l, a) != (LARGEUR, HAUTEUR): return 0.0
        for y in range(y0, y1, 2):
            for x in range(x0, x1, 2):
                i = 3 * (y * l + x); t += 1; n += any(all(abs(p[i + k] - c[k]) <= marge for k in range(3)) for c in couleurs)
        return n / t
    def largeur_changee(s, avant, y0, y1):
        """Largeur (en pixels) de ce qui a changé depuis la capture `avant`, entre les lignes y0 et y1."""
        l, _, p = s.pixels(); a = avant[2]
        x = [x for x in range(l) if sum(max(abs(p[(i := 3 * (y * l + x)) + k] - a[i + k]) for k in range(3)) > 24 for y in range(y0, y1, 3)) > 3]
        return x[-1] - x[0] + 1 if x else 0
    def nuances(s): l, a, p = s.pixels(); return len({p[i:i + 3] for i in range(0, l * a * 3, 3 * 997)})          # un écran noir ou uni en a très peu

    # ─── Souris et clavier ───
    def souris(s, x, y):
        axe = lambda n, v, m: {"type": "abs", "data": {"axis": n, "value": v * 32767 // (m - 1)}}
        s.qmp("input-send-event", events=[axe("x", x, LARGEUR), axe("y", y, HAUTEUR)])
    def clic(s, x, y):
        s.souris(x, y); time.sleep(.25)
        for bas in (True, False): s.qmp("input-send-event", events=[{"type": "btn", "data": {"down": bas, "button": "left"}}]); time.sleep(.1)
    def touche(s, *t): s.qmp("send-key", keys=[{"type": "qcode", "data": x} for x in t], **{"hold-time": 60}); time.sleep(.15)
    def taper(s, touches):
        """Une touche par élément ; « shift-1 » : plusieurs ensemble."""
        for t in touches: s.touche(*t.split("-"))

    # ─── Shell root dans la machine ───
    def envoyer(s, c):
        try: s.agent.sendall(c.encode() + b"\n")
        except OSError: pass
    def sh(s, c, delai=30):
        """Exécute une commande dans la machine et rend sa sortie ; None si personne ne répond."""
        m = uuid.uuid4().hex; s.tampon = b""; s.envoyer(f"echo D-{m}; {{ {c}\n}} </dev/null 2>&1; echo F-{m}"); fin = time.monotonic() + delai
        while time.monotonic() < fin and not s.eteinte():
            try: r = s.agent.recv(65536)
            except TimeoutError: continue
            except OSError: return None
            if not r: break
            s.tampon += r
            if (b := re.search(rf"D-{m}\n(.*)F-{m}\n".encode(), s.tampon, re.S)): return s.propre(b[1].decode(errors="replace")).strip()
        if s.eteinte(): raise Echec("la machine s'est éteinte toute seule")
        return None
    def propre(s, t):
        """Pas d'empreinte de mot de passe dans ce qui est publié."""
        return re.sub(r"\$[0-9a-z]{1,3}\$[^\s:\"']+", "***", t)
