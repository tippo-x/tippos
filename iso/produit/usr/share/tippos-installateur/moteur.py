"""Installateur TippOS, partie sans écran : disques, réseau, recette d'installation, progression.
Le travail risqué (partitions, démarrage, comptes) est confié à Anaconda, l'installateur de Fedora, piloté par un kickstart."""
import json, os, re, shlex, subprocess, time, urllib.request

REGISTRE = "ghcr.io"; DEPOT = "tippo-x"; TAILLE_MIN = 60 * 10**9
def _etiquette(c=None):
    """Étiquette de l'image à installer : « latest » ; pour les essais automatiques seulement, « essai » ou tippos.etiquette=<nom> (image d'une branche, signée comme les autres)."""
    m = open("/proc/cmdline").read().split() if c is None else c.split()
    for x in m:
        if x.startswith("tippos.etiquette=") and re.fullmatch(r"[a-z0-9][a-z0-9.-]{0,40}", x.split("=", 1)[1]): return x.split("=", 1)[1]
    return "essai" if "tippos.essai" in m else "latest"
ETIQUETTE = _etiquette()
CLE = "/run/install/repo/systeme"          # clé complète : le système est dans la clé (dossier OCI), rien n'est téléchargé
TRAVAIL = "/run/tippos-installateur"; PAQUETS = "/tmp/packaging.log"
GPT_WINDOWS = {"de94bba4-06d1-4d40-a16a-bfd50179d6ac"}                       # partition de récupération de Windows
GPT_EFI = "c12a7328-f81f-11d2-ba4b-00a0c93ec93b"; NTFS = {"ntfs", "bitlocker"}
RESERVES = {"root", "bin", "daemon", "adm", "lp", "sync", "shutdown", "halt", "mail", "operator", "games", "ftp", "nobody", "dbus", "tss", "polkitd", "wheel", "sudo", "admin", "users", "audio", "video", "disk", "input", "render", "systemd", "sddm", "avahi", "chrony", "colord", "flatpak", "geoclue", "pipewire", "rtkit", "usbmuxd", "gamemode", "docker", "libvirt", "kvm", "sshd", "rpc", "bazzite"}

def sortie(*c, **k):
    try: return subprocess.run(c, capture_output=True, text=True, timeout=k.pop("timeout", 30), **k).stdout
    except (OSError, subprocess.TimeoutExpired): return ""

# ───────────── Disques ─────────────
def _descendants(d):
    for e in d.get("children") or []:
        yield e; yield from _descendants(e)

def analyser(lsblk, source=""):
    """Disques proposables à partir de la sortie de lsblk -J -b. `source` = périphérique d'où tourne l'installateur : jamais proposé."""
    r = []
    for d in lsblk.get("blockdevices", []):
        if d.get("type") != "disk" or re.match(r"(zram|ram|loop|sr|fd|md|nbd)\d*", d["name"]) or d.get("ro"): continue
        tout = [d, *_descendants(d)]
        if source and any(source in (f"/dev/{e['name']}", e.get("path")) for e in tout): continue
        if any((e.get("fstype") or "") == "iso9660" for e in tout): continue          # la clé d'installation, même écrite autrement
        if not d.get("size"): continue                                                    # lecteur de cartes vide
        parts = [e for e in tout[1:] if e.get("type") in ("part", "crypt", "lvm")]
        fs = {(e.get("fstype") or "").lower() for e in tout} - {""}; types = {(e.get("parttype") or "").lower() for e in parts}
        ntfs = bool(fs & NTFS)
        if types & GPT_WINDOWS or (ntfs and GPT_EFI in types): etat = "windows"
        elif ntfs or fs & {"exfat", "vfat"} and GPT_EFI not in types: etat = "fichiers"
        elif fs & {"ext4", "ext3", "btrfs", "xfs", "crypto_luks", "lvm2_member"}: etat = "linux"
        elif parts or fs: etat = "fichiers"
        else: etat = "vide"
        marque, modele = (d.get("vendor") or "").strip(), (d.get("model") or "").strip()
        nom = modele if not marque or marque.upper() == "ATA" or modele.lower().startswith(marque.lower()) else f"{marque} {modele}"
        r.append({"nom": nom.replace("_", " ").strip() or d["name"], "peripherique": d["name"], "taille": int(d["size"]), "etat": etat, "serie": d.get("serial") or "", "lien": d.get("id-link") or "",
                  "usb": d.get("tran") == "usb", "ssd": not d.get("rota"), "assez": int(d["size"]) >= TAILLE_MIN, "noms": [e["label"] for e in tout if e.get("label") and e["label"] not in ("SYSTEM", "EFI")][:3]})
    # Les disques vides d'abord, ceux de Windows en dernier ; l'USB après les disques internes
    return sorted(r, key=lambda x: (not x["assez"], {"vide": 0, "linux": 1, "fichiers": 2, "windows": 3}[x["etat"]], x["usb"], -x["taille"]))

def source_installation():
    for p in ("/run/install/repo", "/run/initramfs/live", "/run/install/isodir"):
        s = sortie("findmnt", "-no", "SOURCE", p).strip()
        if s: return s
    return ""

def disques():
    s = sortie("lsblk", "-J", "-b", "-o", "NAME,PATH,TYPE,SIZE,RO,ROTA,TRAN,VENDOR,MODEL,SERIAL,FSTYPE,LABEL,PARTTYPE,ID-LINK")
    return analyser(json.loads(s) if s else {}, source_installation())

def taille_lisible(o, langue):
    u = ("To", "Go") if langue == "fr" else ("TB", "GB")
    return f"{o / 10**12:.1f}".rstrip("0").rstrip(".").replace(".", "," if langue in ("fr", "es", "de") else ".") + f" {u[0]}" if o >= 995 * 10**9 else f"{round(o / 10**9)} {u[1]}"

# ───────────── Carte graphique → image ─────────────
def variante(racine="/sys/bus/pci/devices", virtuelle=None, verrou=None):
    """Même règle que /usr/libexec/tippos/variante dans TippOS. `verrou` : Secure Boot activé → AMD et Intel prennent tippos-amd-secureboot (noyau signé par Fedora)."""
    if verrou is None: verrou = secure_boot()
    if virtuelle is None: virtuelle = subprocess.run(["systemd-detect-virt", "-q"]).returncode == 0
    v = "tippos-amd-secureboot" if verrou else "tippos-amd"
    if virtuelle: return v
    for d in sorted(os.listdir(racine)) if os.path.isdir(racine) else []:
        l = lambda f: open(f"{racine}/{d}/{f}").read().strip()
        try:
            if not l("class").startswith("0x03") or l("vendor") != "0x10de": continue
            if int(l("device"), 16) >= 0x1e00: return "tippos"
            v = "tippos-nvidia-ancien"
        except (OSError, ValueError): continue
    return v

# ───────────── Réseau ─────────────
def en_ligne():
    try: urllib.request.urlopen(f"https://{REGISTRE}/v2/", timeout=8)
    except urllib.error.HTTPError: return True          # 401 : le registre répond
    except Exception: return False
    return True

def wifis():
    vus = {}
    for l in sortie("nmcli", "-t", "-f", "IN-USE,SIGNAL,SECURITY,SSID", "device", "wifi", "list", "--rescan", "auto", timeout=25).splitlines():
        m = re.match(r"([ *]):(\d+):((?:[^:\\]|\\.)*):(.*)", l)
        if not m or not m[4]: continue
        n = re.sub(r"\\(.)", r"\1", m[4]); s = int(m[2])
        if n not in vus or vus[n]["signal"] < s: vus[n] = {"nom": n, "signal": s, "protege": m[3] not in ("", "--"), "actif": m[1] == "*"}
    return sorted(vus.values(), key=lambda x: -x["signal"])

def a_wifi(): return "wifi" in sortie("nmcli", "-t", "-f", "TYPE", "device").split()

def connecter(nom, mot_de_passe=""):
    # Le mot de passe passe par l'entrée standard : il n'apparaît pas dans la liste des processus
    try: return subprocess.run(["nmcli", "--wait", "40", *(["--ask"] if mot_de_passe else []), "device", "wifi", "connect", nom], input=mot_de_passe + "\n", capture_output=True, text=True, timeout=60).returncode == 0
    except (OSError, subprocess.TimeoutExpired): return False

def fuseau():
    """Fuseau horaire d'après la connexion (service de Fedora, déjà utilisé par Anaconda). Rien n'est envoyé d'autre que la requête."""
    try: z = json.load(urllib.request.urlopen("https://geoip.fedoraproject.org/city", timeout=6)).get("time_zone") or ""
    except Exception: return ""
    return z if z and os.path.exists(f"/usr/share/zoneinfo/{z}") else ""

def poids(image):
    """Octets à télécharger pour cette image (0 si inconnu)."""
    try:
        j = json.load(urllib.request.urlopen(f"https://{REGISTRE}/token?scope=repository:{DEPOT}/{image}:pull&service={REGISTRE}", timeout=10))["token"]
        def lire(ref):
            q = urllib.request.Request(f"https://{REGISTRE}/v2/{DEPOT}/{image}/manifests/{ref}", headers={"Authorization": f"Bearer {j}", "Accept": "application/vnd.oci.image.manifest.v1+json, application/vnd.oci.image.index.v1+json, application/vnd.docker.distribution.manifest.v2+json, application/vnd.docker.distribution.manifest.list.v2+json"})
            return json.load(urllib.request.urlopen(q, timeout=15))
        m = lire(ETIQUETTE)
        if "manifests" in m: m = lire(next(x["digest"] for x in m["manifests"] if x["platform"]["architecture"] == "amd64"))
        return sum(c["size"] for c in m["layers"])
    except Exception: return 0

def dans_la_cle(image, dossier=None):
    """Taille de cette image si elle est dans la clé, en octets ; 0 sinon (petite clé, ou clé faite pour une autre carte graphique)."""
    d = dossier or CLE; lire = lambda x: json.load(open(f"{d}/blobs/{x.replace(':', '/')}"))
    try:
        m = lire(next(x["digest"] for x in json.load(open(f"{d}/index.json"))["manifests"] if x.get("annotations", {}).get("org.opencontainers.image.ref.name") == image))
        return sum(c["size"] for c in m["layers"]) if all(os.path.exists(f"{d}/blobs/{c['digest'].replace(':', '/')}") for c in m["layers"]) else 0
    except (OSError, ValueError, KeyError, StopIteration): return 0

def lu():
    """Octets lus sur la clé depuis le démarrage."""
    try: return 512 * int(open(f"/sys/class/block/{os.path.basename(os.path.realpath(source_installation()))}/stat").read().split()[2])
    except (OSError, ValueError, IndexError): return 0

def recu():
    """Octets reçus par les cartes réseau réelles depuis le démarrage."""
    n = 0
    for i in os.listdir("/sys/class/net"):
        if os.path.exists(f"/sys/class/net/{i}/device"):
            try: n += int(open(f"/sys/class/net/{i}/statistics/rx_bytes").read())
            except OSError: pass
    return n

def sur_batterie():
    s = "/sys/class/power_supply"; l = os.listdir(s) if os.path.isdir(s) else []
    v = [open(f"{s}/{x}/online").read().strip() for x in l if os.path.exists(f"{s}/{x}/online")]
    return bool(v) and "1" not in v and any(x.startswith("BAT") for x in l)

# ───────────── Compte ─────────────
def identifiant(nom):
    import unicodedata
    n = unicodedata.normalize("NFKD", nom.replace("ß", "ss").replace("œ", "oe").replace("æ", "ae")).encode("ascii", "ignore").decode().lower()
    return re.sub(r"^[^a-z_]+", "", re.sub(r"[^a-z0-9_-]", "", n.split(" ")[0] if n.split() else ""))[:32]

def identifiant_valide(i): return bool(re.fullmatch(r"[a-z_][a-z0-9_-]{0,31}", i)) and i not in RESERVES

def empreinte(mot_de_passe):
    r = subprocess.run(["openssl", "passwd", "-6", "-stdin"], input=mot_de_passe, capture_output=True, text=True, check=True).stdout.strip()
    if not r.startswith("$6$"): raise RuntimeError("empreinte du mot de passe impossible")
    return r

# ───────────── Recette ─────────────
def clavier_ks(disposition, variante_, seconde=""):
    d = [f"{disposition} ({variante_})" if variante_ else disposition] + ([seconde] if seconde else [])
    return "keyboard --xlayouts=" + ",".join(shlex.quote(x) if " " not in x else f"'{x}'" for x in d) + (" --switch=grp:alt_shift_toggle" if seconde else "")

def recette(c):
    """Kickstart complet. c : locale, disposition, variante, seconde, fuseau, disque (dict de analyser), nom, identifiant, empreinte, image."""
    d = f"disk/by-id/{os.path.basename(c['disque']['lien'])}" if c["disque"].get("lien") else c["disque"]["peripherique"]
    assert re.fullmatch(r"[A-Za-z0-9._:/+-]+", d), "nom de disque inattendu"
    assert identifiant_valide(c["identifiant"]) and re.fullmatch(r"[a-z-]+", c["image"]) and re.fullmatch(r"[A-Za-z0-9_+/-]+", c["fuseau"]) and re.fullmatch(r"[A-Za-z_]+\.UTF-8", c["locale"])
    assert re.fullmatch(r"[a-z]{2,12}", c["disposition"]) and re.fullmatch(r"[A-Za-z0-9_-]{0,24}", c.get("variante", ""))
    nom = re.sub(r'[\x00-\x1f":\\,]', " ", c["nom"]).strip() or c["identifiant"]; image = f"{REGISTRE}/{DEPOT}/{c['image']}:{ETIQUETTE}"
    source = f"--url={CLE}:{c['image']} --transport=oci" if c.get("local") else f"--url={image} --transport=registry"          # les mises à jour viennent toujours d'Internet, signées (bootc switch, plus bas)
    return f"""# Écrit par l'installateur TippOS. Sans --utc : Windows est sur un autre disque et lit l'horloge du PC en heure locale
lang {c['locale']}
{clavier_ks(c['disposition'], c.get('variante', ''), c.get('seconde', ''))}
timezone {c['fuseau']}{'' if c.get('windows_a_cote') else ' --utc'}
network --hostname=tippos
# Seul ce disque est visible pour la suite : les autres ne peuvent pas être touchés
ignoredisk --only-use={d}
zerombr
clearpart --all --initlabel --disklabel=gpt --drives={d}
autopart --type=btrfs --noswap
rootpw --lock
user --name={c['identifiant']} --gecos="{nom}" --groups=wheel --password={c['empreinte']} --iscrypted
ostreecontainer {source} --no-signature-verification
firstboot --disable
# Sans cette ligne, Anaconda (lancé sans écran) installe un système qui démarre en mode texte
xconfig --startxonboot
reboot

%post --log=/var/log/tippos-installation.log
set -x
systemctl set-default graphical.target
e2label "$(findmnt -nvo SOURCE /boot)" tippos-demarrage          # nom qui la cache dans Fichiers
# Le bureau s'ouvrira avec le clavier choisi ici, sans le redemander
mkdir -p /etc/tippos /etc/X11/xorg.conf.d
# Écrit nous-mêmes : Anaconda oublie la variante (AZERTY « oss », QWERTY avec accents)
cat > /etc/X11/xorg.conf.d/00-keyboard.conf <<'FIN'
Section "InputClass"
        Identifier "system-keyboard"
        MatchIsKeyboard "on"
        Option "XkbLayout" "{c['disposition'] + (',' + c['seconde'] if c.get('seconde') else '')}"
        Option "XkbModel" "{'jp106' if c['disposition'] == 'jp' else 'pc105'}"
        Option "XkbVariant" "{c.get('variante', '') + (',' if c.get('seconde') else '')}"{chr(10) + '        Option "XkbOptions" "grp:alt_shift_toggle"' if c.get('seconde') else ''}
EndSection
FIN
echo '{c['disposition']}:{c.get('variante', '')}' > /etc/tippos/clavier
# La clé d'installation démarre sur la console 2 pour cacher ses messages ; Anaconda recopiait ce réglage sur le PC : du texte au démarrage à la place du logo
sed -i '/^options /s/ console=tty2//g' /boot/loader/entries/*.conf
# Les mises à jour devront porter la signature TippOS
bootc switch --mutate-in-place --enforce-container-sigpolicy --transport registry {image}
# Pas de menu noir à chaque démarrage : Échap (ou Maj) au tout début le fait apparaître, pour revenir à la version d'avant.
# Secure Boot réactivé plus tard : le noyau serait refusé. Le menu de démarrage rouvre alors les réglages du PC, jamais d'écran d'enregistrement de clé
[ -d /boot/efi/EFI ] && cat > /boot/grub2/custom.cfg <<'FIN'
if [ -z "${{menu_show_once_timeout}}" ]; then set timeout_style=hidden; set timeout=1; fi
menuentry 'TippOS' --id tippos-reglages {{
  clear
  echo 'Secure Boot est active : TippOS ne peut pas demarrer. Desactive-le, les reglages du PC vont s ouvrir.'
  echo 'Secure Boot is on, so TippOS cannot start. Turn it off: the PC settings are about to open.'
  sleep 8
  fwsetup
}}
set fallback=tippos-reglages
FIN
%end

%onerror
mkdir -p {TRAVAIL}; touch {TRAVAIL}/erreur
%end

%post --nochroot
# Clé complète : les applis de base sont dans la clé (dossier applis = dépôt Flatpak signé par Flathub). Le premier démarrage les y retrouve par leur empreinte
# au lieu de les télécharger ; ce qui manque ou a changé vient d'Internet comme avant. La copie est effacée dès que les applis sont installées.
{{ set -x
if [ -d /run/install/repo/applis/objects ]; then
  # /mnt/sysroot est le système déployé : son /var est celui où l'étape suivante (%post) écrit déjà ses journaux
  V=/mnt/sysroot/var; E=/mnt/sysroot/etc
  if [ -d "$V" ] && [ -d "$E" ]; then
    mkdir -p "$V/lib/tippos" "$E/tippos" "$E/systemd/system/tippos-applis.service.d" && cp -r /run/install/repo/applis "$V/lib/tippos/applis-cle" || rm -rf "$V/lib/tippos/applis-cle"
    if [ -d "$V/lib/tippos/applis-cle" ]; then
      ls -la "$V/lib/tippos/applis-cle" | head -n 5; findmnt -n /mnt/sysroot/var; df -h /mnt/sysroot/var
      cat > "$E/tippos/applis-cle.sh" <<'FIN'
#!/usr/bin/bash
# Premier démarrage : installe depuis la copie de la clé, sans Internet, celles des applis de base qui y sont. Le reste (Chrome...) vient ensuite d'Internet, comme d'habitude.
D=/var/lib/tippos/applis-cle; [ -f $D/tippos-liste.txt ] || exit 0
mapfile -t L < $D/tippos-liste.txt
flatpak remote-add --if-not-exists --system flathub /etc/flatpak/remotes.d/flathub.flatpakrepo
flatpak remote-modify --system --collection-id=org.flathub.Stable flathub
flatpak install --system -y --noninteractive --or-update --sideload-repo=$D flathub "${{L[@]}}" && rm -rf $D
FIN
      printf '%s\\n' '[Service]' 'ExecStartPre=-/usr/bin/bash /etc/tippos/applis-cle.sh' "ExecStopPost=/usr/bin/bash -c 'grep -qx 1 /var/lib/tippos/applis && rm -rf /var/lib/tippos/applis-cle; true'" > "$E/systemd/system/tippos-applis.service.d/depot-cle.conf"
    fi
  fi
fi
}} > /tmp/applis-cle.log 2>&1
sync; mkdir -p {TRAVAIL}; touch {TRAVAIL}/fini
# L'installateur affiche sa dernière page ; on redémarre quand l'utilisateur clique
while [ ! -e {TRAVAIL}/redemarrer ]; do sleep 1; done
%end
"""

def secure_boot():
    """Lu directement dans le micrologiciel (mokutil peut manquer dans l'environnement de l'installateur), sinon par mokutil."""
    try:
        with open("/sys/firmware/efi/efivars/SecureBoot-8be4df61-93ca-11d2-aa0d-00e098032b8c", "rb") as f: return f.read()[-1:] == b"\x01"
    except OSError: return "enabled" in sortie("mokutil", "--sb-state")
def bloque_par_secure_boot(image):
    """Le noyau de tippos-amd-secureboot est signé par Fedora : Secure Boot l'accepte sans clé. Celui de tippos-amd et des variantes NVIDIA (Bazzite) est refusé ; AMD et Intel prennent l'image signée, seule NVIDIA demande de couper Secure Boot."""
    return image not in ("tippos-amd", "tippos-amd-secureboot") and secure_boot()
def ouvrir_reglages():
    """Redémarre dans les réglages du PC (BIOS / UEFI). Si la carte mère ne sait pas le faire, redémarre simplement."""
    if subprocess.run(["systemctl", "--no-wall", "reboot", "--firmware-setup"]).returncode: sortie("systemctl", "--no-wall", "reboot")

class Installation:
    """Lance Anaconda sans écran et traduit ce qu'il raconte en avancement de 0 à 1."""
    def __init__(s, choix, total):
        s.choix, s.total, s.part, s.etape, s.erreur, s.fini = choix, total, 0.0, "preparation", "", False; s.compteur = lu if choix.get("local") else recu
        s.depart = s.base = None; s.vu = time.monotonic(); s.journal = f"{TRAVAIL}/anaconda.log"
    def lancer(s):
        os.makedirs(TRAVAIL, mode=0o700, exist_ok=True)
        for f in (f"{TRAVAIL}/fini", f"{TRAVAIL}/redemarrer", f"{TRAVAIL}/erreur", f"{TRAVAIL}/coupure", PAQUETS):
            if os.path.exists(f): os.remove(f)
        ks = f"{TRAVAIL}/installation.ks"
        with open(os.open(ks, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600), "w") as f: f.write(recette(s.choix))
        e = {k: v for k, v in os.environ.items() if k not in ("WAYLAND_DISPLAY", "DISPLAY", "GDK_BACKEND")}
        s.p = subprocess.Popen(["anaconda", "--cmdline", f"--kickstart={ks}"], stdin=subprocess.DEVNULL, stdout=open(s.journal, "w"), stderr=subprocess.STDOUT, env={**e, "LANG": "C.UTF-8", "PATH": "/usr/libexec/tippos-outils:" + e.get("PATH", "/usr/bin:/usr/sbin")})
    def suivre(s):
        """À appeler chaque seconde."""
        lire = lambda f: open(f, errors="replace").read() if os.path.exists(f) else ""
        t = lire(s.journal); p = lire(PAQUETS)          # t est traduit dans la langue choisie, p reste toujours en anglais
        if os.path.exists(f"{TRAVAIL}/fini"): s.etape, s.part, s.fini = "fini", 1.0, True; return
        if os.path.exists(f"{TRAVAIL}/erreur") or (hasattr(s, "p") and s.p.poll() is not None):
            s.erreur = "\n".join([l for l in t.splitlines() if l.strip(" .")][-14:] + p.splitlines()[-6:]) or "anaconda"; return
        if "ostree admin deploy complete" in p: s.etape = "finition"; s.part = min(.99, max(.93, s.part + .0015))
        elif "deploy starting" in p:
            if s.depart is None: s.depart, s.base = time.monotonic(), s.compteur()
            f = min(1.0, (s.compteur() - s.base) / s.total) if s.total else min(.95, (time.monotonic() - s.depart) / 1800)
            s.etape = "telechargement" if f < .995 and not s.choix.get("local") else "ecriture"; s.part = max(s.part, .04 + .82 * f)
            if f >= .995: s.part = min(.93, s.part + .0004)
        elif t.count("\n") > 3: s.etape = "disque"; s.part = max(s.part, .02)
    def restant(s):
        """Secondes restantes pour la copie du système, quand l'estimation est fiable."""
        if s.etape not in ("telechargement", "ecriture") or s.depart is None or not s.total: return None
        e = time.monotonic() - s.depart; f = (s.compteur() - s.base) / s.total
        return None if e < 20 or f < .01 or f >= .995 else e / f * (1 - f) * 1.12
    def redemarrer(s): open(f"{TRAVAIL}/redemarrer", "w").close()
