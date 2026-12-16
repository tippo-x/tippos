"""Tests de l'outil Sauvegarde sur de VRAIS fichiers (dossier temporaire, vrai rsync) : python3 test_sauvegarde.py
Couvre : disques (sysfs factice), exclusions, première et deuxième sauvegarde, interruption, disque plein (tmpfs si on est root, sinon faux rsync),
disque débranché, noms difficiles, liens, droits, restauration octet pour octet, nettoyage, disque sans liens durs (exFAT simulé)."""
import datetime as dt, hashlib, importlib.machinery, importlib.util, json, os, shutil, signal, stat, subprocess, sys, tempfile, time
sys.dont_write_bytecode = True
FICHIER = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../system_files/usr/libexec/tippos/sauvegarde"))
l = importlib.machinery.SourceFileLoader("sauvegarde", FICHIER); s = importlib.util.spec_from_loader("sauvegarde", l); S = importlib.util.module_from_spec(s); l.exec_module(S)
if not shutil.which("rsync"): print("rsync absent : test ignoré"); sys.exit(0)

T = tempfile.mkdtemp(prefix="tippos-sauvegarde-"); RACINE = os.getcwd()
def nouveau(nom):
    d = os.path.join(T, nom); os.makedirs(d); return d
HOME = nouveau("home"); os.environ.update({"HOME": HOME, "XDG_CONFIG_HOME": T + "/cfg", "XDG_STATE_HOME": T + "/etat", "TIPPOS_SAUVEGARDE_SOURCE": HOME,
                                           "TIPPOS_SAUVEGARDE_CLE": "test", "TIPPOS_SAUVEGARDE_TEST": "1", "LANG": "fr_FR.UTF-8"})
os.environ.pop("TIPPOS_SAUVEGARDE_SONDE", None); os.environ.pop("TIPPOS_SAUVEGARDE_RSYNC_ARGS", None)
A = lambda c, m="": c or sys.exit("ÉCHEC : " + m)

def ecrire(rel, contenu, mode=None):
    p = os.path.join(HOME, rel); os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "wb") as f: f.write(contenu if isinstance(contenu, bytes) else contenu.encode())
    if mode is not None: os.chmod(p, mode)
def arbre(d, droits=True):
    """Tout ce qui est sous d : chemin -> (type, contenu ou cible, droits sans les bits d'écriture)."""
    r = {}
    for rac, ds, fs in os.walk(d):
        for n in ds + fs:
            p = os.path.join(rac, n); rel = os.path.relpath(p, d); st = os.lstat(p); m = stat.S_IMODE(st.st_mode) & ~0o222 if droits else 0
            if stat.S_ISLNK(st.st_mode): r[rel] = ("lien", os.readlink(p), 0)
            elif stat.S_ISDIR(st.st_mode): r[rel] = ("dossier", None, m)
            else: r[rel] = ("fichier", hashlib.sha256(open(p, "rb").read()).hexdigest(), m)
    return r
def sauver(disque, t=None, **kw): return S.sauvegarder_vers(disque, dt.datetime(2026, 12, 1, 10, 0, 0) + dt.timedelta(minutes=t or 0), **kw)
def snap(disque, i): return os.path.join(S.base_cle(disque), "sauvegardes", i)

# ---------- 1. disques : sysfs factice ----------
sysr = nouveau("sys"); mont = nouveau("montages")
def bloc(nom, parent, chemin, removable):
    d = os.path.join(sysr, "devices", chemin, parent); os.makedirs(d, exist_ok=True)
    open(os.path.join(d, "removable"), "w").write(removable)
    if nom != parent: p = os.path.join(d, nom); os.makedirs(p); open(os.path.join(p, "partition"), "w").write("1")
    os.makedirs(os.path.join(sysr, "class", "block"), exist_ok=True); os.symlink(os.path.join(d, nom) if nom != parent else d, os.path.join(sysr, "class", "block", nom))
bloc("sdb1", "sdb", "pci0/usb1/1-1/host6", "0"); bloc("nvme0n1p2", "nvme0n1", "pci0/nvme", "0"); bloc("sdc1", "sdc", "pci0/ata1", "1"); bloc("sdd1", "sdd", "pci0/usb2/2-1", "0")
os.makedirs(sysr + "/devices/virtual/block/dm-0/slaves"); open(sysr + "/devices/virtual/block/dm-0/slaves/sdd1", "w").close(); os.symlink(sysr + "/devices/virtual/block/dm-0", sysr + "/class/block/dm-0")
for n in ("DISQUE EXT", "INTERNE", "AMOVIBLE", "CHIFFRE", "LECTURE"): os.makedirs(os.path.join(mont, n))
def mi(n, point, fs, src, opts="rw,relatime"): return f"{n} 1 8:{n} / {point.replace(' ', chr(92) + '040')} {opts} - {fs} {src} rw"
texte = "\n".join([mi(30, "/", "btrfs", "/dev/nvme0n1p2"), mi(31, mont + "/DISQUE EXT", "exfat", "/dev/sdb1"), mi(32, mont + "/INTERNE", "ext4", "/dev/nvme0n1p2"),
                   mi(33, mont + "/AMOVIBLE", "vfat", "/dev/sdc1"), mi(34, mont + "/CHIFFRE", "ext4", "/dev/mapper/x"), mi(35, mont + "/LECTURE", "ext4", "/dev/sdb1", "ro,relatime"),
                   mi(36, "/mnt/usb", "ext4", "/dev/sdb1"), mi(37, mont + "/DISQUE EXT/sous", "ext4", "/dev/sdb1"), "bruit sans tiret"])
mm = S.lire_montages(texte); A(any(m["point"] == mont + "/DISQUE EXT" for m in mm), "espace dans un point de montage")
os.symlink("/dev/sdd1", T + "/cle")      # un disque chiffré : /dev/mapper/x -> dm-0 -> sdd1 (USB)
mm = [dict(m, source="/dev/dm-0") if m["source"] == "/dev/mapper/x" else m for m in mm]
noms = {d["nom"]: d for d in S.lister_disques(mm, sysr, [mont + "/"], set())}
A(set(noms) == {"DISQUE EXT", "AMOVIBLE", "CHIFFRE", "LECTURE"}, "disques externes seuls : %s" % sorted(noms))
A(noms["DISQUE EXT"]["utilisable"] and noms["DISQUE EXT"]["format"] == "exfat" and noms["DISQUE EXT"]["libre"] > 0, "info disque")
A(noms["LECTURE"]["raison"] == "lecture-seule" and not noms["LECTURE"]["utilisable"], "lecture seule refusée")
A(not S.lister_disques(mm, sysr, [mont + "/"], {os.stat(mont + "/INTERNE").st_dev}), "le disque du système est écarté, même amovible")
A(S.lister_disques(mm, sysr, ["/run/media/x/"], set()) == [], "hors /run/media et /media : rien")
A(S.disque_de_sauvegarde(list(noms.values()), {"disque": "AMOVIBLE"})["nom"] == "AMOVIBLE", "disque choisi")

# ---------- 2. exclusions, chemins ----------
A(S.echapper("a[1]*?\\") == "a\\[1]\\*\\?\\\\", "échappement")
cfg = {"groupes_off": ["caches"], "perso": ["Mes Films", "x[1]"]}
r = S.regles(cfg, HOME); A("- /.cache/" not in r and "- /.local/share/Trash/" in r and "- /Mes Films" in r and "- /x\\[1]" in r, "règles")
A("- /.local/share/Trash/" not in S.regles({"groupes_off": ["corbeille"], "perso": []}, HOME), "groupe coupé")
A(S.chemin_perso(HOME + "/Films/vieux") == "Films/vieux" and S.chemin_perso("../x") is None and S.chemin_perso("/etc") is None and S.chemin_perso("a\nb") is None and S.chemin_perso(HOME) is None, "chemin perso")

# ---------- 3. nettoyage : ce qui est gardé ----------
def i(j, h=12): return (dt.datetime(2026, 12, 1) - dt.timedelta(days=j)).replace(hour=h).strftime(S.FMT)
tous = sorted([i(j) for j in range(0, 40)] + [i(j) for j in (100, 101, 130, 400)])
gar = S.a_garder(tous, dt.datetime(2026, 12, 1, 13))
A(set(tous[-3:]) <= gar and {i(100), i(101)} & gar and i(130) in gar and i(400) in gar, "3 dernières, un par mois")
A(len({d for d in gar if (dt.datetime(2026, 12, 1) - S.date_de(d)).days <= 56}) >= 8, "une par semaine")
A(len(gar) < len(tous), "il reste des sauvegardes à retirer")
fausse = nouveau("fausse"); b = os.path.join(fausse, "b"); os.makedirs(b + "/sauvegardes"); S.ecrire_json(b + "/identite.json", {"mode": "liens"})
for n in tous:
    os.makedirs(f"{b}/sauvegardes/{n}/d"); open(f"{b}/sauvegardes/{n}/d/f", "w").write(n); os.chmod(f"{b}/sauvegardes/{n}/d", 0o555)
os.makedirs(b + "/sauvegardes/en-cours"); os.makedirs(b + "/sauvegardes/" + i(1) + ".suppression")
maintenant = dt.datetime(2026, 12, 1, 13); n = 0
while S.liberer(b, maintenant): n += 1
A(set(S.ids(b)) == gar and n == len(tous) - len(gar), "nettoyage %s %s %s %s" % (n, len(tous), len(gar), sorted(set(S.ids(b)) ^ gar)[:6]))
A(not os.path.exists(b + "/sauvegardes/" + i(1) + ".suppression") and os.path.isdir(b + "/sauvegardes/en-cours"), "reste supprimé, copie en cours intacte")
# sans liens durs : seulement les plus anciennes, jamais au milieu
b2 = os.path.join(fausse, "v"); os.makedirs(b2 + "/meta"); os.makedirs(b2 + "/versions"); S.ecrire_json(b2 + "/identite.json", {"mode": "versions"})
tv = sorted(i(j) for j in range(15, 9, -1))
for n in tv: S.ecrire_json(f"{b2}/meta/{n}.json", {"complet": True}); open(f"{b2}/meta/{n}.liste", "wb").write(b"x"); os.makedirs(f"{b2}/versions/{n}")
A(S.liberer(b2, dt.datetime(2026, 12, 1)) is True and S.ids(b2) == tv[1:] and not os.path.exists(f"{b2}/versions/{tv[0]}"), "versions : on retire la plus ancienne")


# ---------- 4. une vraie sauvegarde, liens durs ----------
ecrire("mon fichier.txt", "bonjour"); ecrire("été/café.txt", "crème"); ecrire("日本語/ファイル.txt", "こんにちは"); ecrire("ligne\nbreak.txt", "retour")
ecrire("-tiret", "t"); ecrire("*étoile*", "e"); ecrire("[crochets]", "c"); ecrire("secret", "s", 0o600); ecrire("script.sh", "#!/bin/sh\n", 0o755); ecrire("gros.bin", os.urandom(1 << 20))
ecrire("Documents/rapport.odt", os.urandom(5000)); os.makedirs(HOME + "/vide"); os.symlink("mon fichier.txt", HOME + "/lien"); os.symlink("n'existe pas", HOME + "/lien cassé")
ecrire(".cache/gros/x", "cache"); ecrire(".local/share/Trash/files/t", "poubelle"); ecrire(".local/share/Steam/steamapps/common/Jeu/jeu.bin", "jeu")
ecrire(".local/share/Steam/steamapps/compatdata/42/pfx/drive_c/windows/system32/x.dll", "wine"); ecrire(".local/share/Steam/steamapps/compatdata/42/pfx/drive_c/users/steamuser/Documents/partie.sav", "SAUVEGARDE DE PARTIE")
ecrire(".local/share/containers/storage/c", "conteneur"); ecrire("Mes Films/film.mkv", "film"); ecrire("Games/Heroic/Prefixes/g/drive_c/users/x/save", "sv"); ecrire("Games/Heroic/Jeu/jeu.exe", "exe")
S.ecrire_config({**S.config(), "perso": ["Mes Films"]})
D1 = nouveau("disque1"); os.environ["TIPPOS_SAUVEGARDE_TEST"] = "1"
avant = arbre(HOME); r1 = sauver(D1, 0)
A(r1["statut"] == "ok" and r1["mode"] == "liens" and r1["id"] == "2026-12-01_100000", "première sauvegarde : %s" % r1)
s1 = arbre(snap(D1, r1["id"]))
for exclu in (".cache", ".local/share/Trash", ".local/share/Steam/steamapps/common", ".local/share/Steam/steamapps/compatdata/42/pfx/drive_c/windows", ".local/share/containers", "Mes Films", "Games/Heroic/Jeu"):
    A(exclu not in s1 and not os.path.exists(snap(D1, r1["id"]) + "/" + exclu), "exclu : " + exclu)
A(".local/share/Steam/steamapps/compatdata/42/pfx/drive_c/users/steamuser/Documents/partie.sav" in s1 and "Games/Heroic/Prefixes/g/drive_c/users/x/save" in s1, "les parties sauvegardées sont copiées")
reste = {k: v for k, v in avant.items() if not k.startswith((".cache", ".local/share/Trash", ".local/share/Steam/steamapps/common", ".local/share/containers", "Mes Films", "Games/Heroic/Jeu"))
         and "/windows" not in k}
A(all(s1.get(k) == v for k, v in reste.items() if not k.startswith(".cache")), "octet pour octet : " + str([k for k, v in reste.items() if s1.get(k) != v][:5]))
A(s1["lien"] == ("lien", "mon fichier.txt", 0) and s1["lien cassé"][0] == "lien", "liens symboliques")
A(s1["secret"][2] == 0o400 and s1["script.sh"][2] == 0o555 & ~0o222 and s1["ligne\nbreak.txt"][0] == "fichier" and s1["日本語/ファイル.txt"][0] == "fichier" and s1["*étoile*"][0] == "fichier", "droits et noms difficiles")
A(not os.access(snap(D1, r1["id"]) + "/mon fichier.txt", os.W_OK) or os.geteuid() == 0, "fichiers de la sauvegarde en lecture seule")
A(os.path.isdir(S.base_cle(D1)) and "Ne supprime rien" in open(D1 + "/" + S.DOSSIER + "/LISEZMOI.txt", encoding="utf-8").read(), "LISEZMOI")
A(not [n for n in os.listdir(S.base_cle(D1)) if n.startswith(".sonde")], "la sonde ne laisse rien")
A([x["id"] for x in S.liste(S.base_cle(D1))] == [r1["id"]] and S.liste(S.base_cle(D1))[0]["octets"] > 1 << 20, "liste")

# ---------- 5. deuxième sauvegarde : changements, suppressions, partage de place ----------
ecrire("mon fichier.txt", "bonjour, changé"); os.remove(HOME + "/Documents/rapport.odt"); ecrire("nouveau/fichier neuf.txt", "neuf"); shutil.rmtree(HOME + "/été")
maintenant_arbre = arbre(HOME); r2 = sauver(D1, 60)
A(r2["statut"] == "ok" and r2["id"] == "2026-12-01_110000", "deuxième sauvegarde")
s2 = arbre(snap(D1, r2["id"]))
A(s2["mon fichier.txt"] == ("fichier", hashlib.sha256("bonjour, changé".encode()).hexdigest(), 0o444) and "Documents/rapport.odt" not in s2 and "été" not in s2 and "nouveau/fichier neuf.txt" in s2, "changements et suppressions")
A(arbre(snap(D1, r1["id"])) == s1, "la première sauvegarde n'a pas bougé d'un octet")
a, b_ = os.stat(snap(D1, r1["id"]) + "/gros.bin"), os.stat(snap(D1, r2["id"]) + "/gros.bin")
A(a.st_ino == b_.st_ino and a.st_nlink >= 2, "fichier inchangé : un seul exemplaire sur le disque (lien dur)")
A(os.stat(snap(D1, r1["id"]) + "/mon fichier.txt").st_ino != os.stat(snap(D1, r2["id"]) + "/mon fichier.txt").st_ino, "fichier changé : exemplaire séparé")
r3 = sauver(D1, 61); A(r3["statut"] == "ok", "troisième sauvegarde sans changement"); A(os.stat(snap(D1, r3["id"]) + "/gros.bin").st_ino == a.st_ino, "rien à recopier")

# ---------- 6. restauration ----------
base = S.base_cle(D1)
sauve_orig = open(HOME + "/mon fichier.txt", "rb").read()
p = S.restaurer(base, r1["id"], "mon fichier.txt")
A(os.path.basename(p) == "mon fichier (restauré 2026-12-01).txt" and open(p, "rb").read() == b"bonjour" and open(HOME + "/mon fichier.txt", "rb").read() == sauve_orig, "restauration à côté, l'existant intact")
p2 = S.restaurer(base, r1["id"], "mon fichier.txt"); A(p2 != p and open(p, "rb").read() == b"bonjour" and "2" in os.path.basename(p2), "une 2e restauration ne remplace pas la 1re")
d = S.restaurer(base, r1["id"], "été"); A(os.path.basename(d) == "été" and arbre(d) == {k[len("été/"):]: v for k, v in s1.items() if k.startswith("été/")}, "dossier supprimé retrouvé %s %s" % (os.path.basename(d), arbre(d)))
A(os.access(d, os.W_OK) and os.access(d + "/café.txt", os.W_OK), "les fichiers restaurés sont modifiables")
rd = S.restaurer(base, r1["id"], "Documents/rapport.odt"); A(open(rd, "rb").read() == open(snap(D1, r1["id"]) + "/Documents/rapport.odt", "rb").read(), "fichier supprimé retrouvé")
ext = nouveau("ailleurs"); pv = S.restaurer(base, r1["id"], "日本語/ファイル.txt", vers=ext); A(open(pv, encoding="utf-8").read() == "こんにちは" and os.path.dirname(pv) == ext, "vers un autre dossier")
pr = S.restaurer(base, r1["id"], "mon fichier.txt", remplacer=True)
A(pr == HOME + "/mon fichier.txt" and open(pr, "rb").read() == b"bonjour" and any(n.startswith("mon fichier (avant restauration") and open(HOME + "/" + n, "rb").read() == sauve_orig for n in os.listdir(HOME)), "remplacer met l'existant de côté, sans rien supprimer")
for mauvais in ("../etc/passwd", "/etc/passwd", "", "a/../../x"):
    try: S.restaurer(base, r1["id"], mauvais); A(False, "chemin refusé : " + mauvais)
    except (ValueError, FileNotFoundError, OSError): pass
try: S.restaurer(base, r1["id"], "n'existe pas.txt"); A(False, "absent")
except FileNotFoundError: pass
A(not [n for n in os.listdir(HOME) if n.startswith(".tippos-restauration")], "pas de reste temporaire")
A(any(e["nom"] == "été" and e["type"] == "dossier" for e in S.parcourir(base, r1["id"], "")) and [e["nom"] for e in S.parcourir(base, r1["id"], "日本語")] == ["ファイル.txt"], "parcourir")
shutil.rmtree(HOME + "/été")
for f in os.listdir(HOME):
    if "restauré" in f or "avant restauration" in f: shutil.rmtree(HOME + "/" + f) if os.path.isdir(HOME + "/" + f) else os.remove(HOME + "/" + f)
ecrire("mon fichier.txt", "bonjour, changé")

# ---------- 7. disque débranché ----------
A(sauver(nouveau("x") + "/absent")["statut"] == "disque-absent", "disque absent au départ")
fb = nouveau("fauxbin"); open(fb + "/rsync", "w").write("#!/bin/sh\nrm -rf \"$FAUX_DISQUE\"\necho 'rsync: [receiver] mkstemp failed: No such file or directory (2)' >&2\nexit 23\n"); os.chmod(fb + "/rsync", 0o755)
D2 = nouveau("disque2"); os.environ["FAUX_DISQUE"] = D2; chemin = os.environ["PATH"]; os.environ["PATH"] = fb + ":" + chemin
r = sauver(D2); os.environ["PATH"] = chemin; A(r["statut"] == "disque-absent" and not os.path.exists(D2), "débranché en cours de route")

# ---------- 8. interruption au milieu : l'ancienne reste intacte ----------
ecrire("lourd/a.bin", os.urandom(2 << 20)); ecrire("lourd/b.bin", os.urandom(2 << 20))
avant_i = arbre(snap(D1, r3["id"])); ids_avant = S.ids(base)
env = dict(os.environ, TIPPOS_SAUVEGARDE_RSYNC_ARGS="--bwlimit=300")
def interrompre(disque, env):
    p = subprocess.Popen([sys.executable, FICHIER, "sauvegarder", "--disque", disque], env=env, stdout=subprocess.PIPE, stderr=subprocess.PIPE); vu = 0
    for _ in range(100):
        time.sleep(.1)
        try: vu = max(vu, json.load(open(T + "/etat/tippos/sauvegarde/avancement.json")).get("pct", -1))
        except (OSError, ValueError): pass
        if vu > 0: break
    time.sleep(.5); sub = subprocess.run([sys.executable, FICHIER, "arreter"], env=env, capture_output=True, text=True)
    out, err = p.communicate(timeout=30); return p.returncode, out.decode(), sub.stdout, vu
code, out, arr, vu = interrompre(D1, env)
A(code == 5 and '"arretee"' in out and '"arret": true' in arr, "arrêt propre (code 5) : %s %s" % (code, out))
A(S.ids(base) == ids_avant and arbre(snap(D1, r3["id"])) == avant_i, "une copie interrompue ne remplace ni n'ajoute rien")
A(os.path.isdir(base + "/sauvegardes/en-cours"), "la copie en cours est gardée pour reprendre")
A(vu > 0, "avancement réel lu pendant la copie (%s %%)" % vu)
r4 = sauver(D1, 120); A(r4["statut"] == "ok", "reprise : %s" % r4)
s4 = arbre(snap(D1, r4["id"])); A(not os.path.exists(base + "/sauvegardes/en-cours") and all(s4.get(k) == v[:2] + (0o444 if v[0] == "fichier" and v[2] == 0o444 else v[2],) or s4.get(k, (0,))[:2] == v[:2] for k, v in arbre(HOME).items() if k.startswith("lourd")), "la reprise donne une sauvegarde complète")
A(open(snap(D1, r4["id"]) + "/lourd/a.bin", "rb").read() == open(HOME + "/lourd/a.bin", "rb").read(), "octet pour octet après reprise")
A(not [n for n in os.listdir(snap(D1, r4["id"]) + "/lourd") if n.startswith(".")], "pas de fichier temporaire dans la sauvegarde")
shutil.rmtree(HOME + "/lourd"); A(S.liste(base)[-1]["id"] == r4["id"], "liste à jour")

# ---------- 9. droits : un fichier illisible n'empêche pas la sauvegarde ----------
if os.geteuid() != 0:
    ecrire("interdit.txt", "x", 0o000); r5 = sauver(D1, 180)
    A(r5["statut"] == "ok" and r5["reserves"] and "interdit.txt" in r5["reserves"][0] and "interdit.txt" not in arbre(snap(D1, r5["id"])), "fichier illisible : dit, pas copié, sauvegarde finie %s" % r5)
    os.chmod(HOME + "/interdit.txt", 0o600); os.remove(HOME + "/interdit.txt")

# ---------- 10. disque plein ----------
def plein_reel():
    m = nouveau("tmpfs")
    if subprocess.run(["mount", "-t", "tmpfs", "-o", "size=7m", "tmpfs", m], capture_output=True).returncode != 0: return None
    return m
M = plein_reel() if os.geteuid() == 0 else None
if M:
    shutil.rmtree(HOME); os.makedirs(HOME); ecrire("a.bin", os.urandom(1 << 20)); ecrire("petit", "p")
    res = []
    for k in range(9):
        ecrire("a.bin", os.urandom(1 << 20)); res.append(sauver(M, k))                   # chaque sauvegarde apporte 1 Mo neuf : vers la 7e, la place manque
    A(all(x["statut"] == "ok" for x in res), "le nettoyage a fait de la place : %s" % [x["statut"] for x in res])
    ids_t = S.ids(S.base_cle(M)); A(len(ids_t) >= 3 and ids_t[-1] == res[-1]["id"] and ids_t[0] != res[0]["id"], "la plus vieille retirée, les 3 dernières gardées : %s" % ids_t)
    A(open(snap(M, res[-1]["id"]) + "/a.bin", "rb").read() == open(HOME + "/a.bin", "rb").read(), "la dernière est complète")
    gardees = arbre(snap(M, ids_t[-1])); ecrire("enorme.bin", os.urandom(6 << 20)); rp = sauver(M, 10)
    A(rp["statut"] == "plein" and arbre(snap(M, ids_t[-1])) == gardees and S.ids(S.base_cle(M))[-3:] == ids_t[-3:], "vraiment plein : on le dit, les 3 dernières ne sont jamais retirées : %s" % rp["statut"])
    subprocess.run(["umount", M]); print("disque plein : vrai tmpfs")
else:
    fb2 = nouveau("fauxbin2"); open(fb2 + "/rsync", "w").write("#!/bin/sh\necho 'rsync: [receiver] write failed on \"x\": No space left on device (28)' >&2\nexit 11\n"); os.chmod(fb2 + "/rsync", 0o755)
    os.environ["PATH"] = fb2 + ":" + chemin; before = arbre(snap(D1, r4["id"])); rp = sauver(D1, 240); os.environ["PATH"] = chemin
    A(rp["statut"] == "plein" and arbre(snap(D1, r4["id"])) == before, "disque plein simulé : on le dit, la dernière bonne sauvegarde est intacte")
    print("disque plein : simulé (pas root)")

# ---------- 11. disque sans liens durs (exFAT simulé), noms qui ne diffèrent que par la casse ----------
os.environ["TIPPOS_SAUVEGARDE_SONDE"] = json.dumps({"liens": False, "symboliques": False, "droits": False, "casse": True})
shutil.rmtree(HOME); os.makedirs(HOME); S.ecrire_config({**S.config(), "perso": []})
ecrire("doc.txt", "version 1"); ecrire("supprimé.txt", "il disparaîtra"); ecrire("dossier/photo.jpg", os.urandom(3000)); ecrire("Casse.txt", "A"); ecrire("casse.txt", "B"); os.symlink("doc.txt", HOME + "/lien")
D3 = nouveau("disque3"); v1 = sauver(D3, 0); b3 = S.base_cle(D3)
A(v1["statut"] == "ok" and v1["mode"] == "versions" and any("casse" in x.lower() for x in v1["reserves"]), "exFAT : sauvegarde faite, nom en double signalé : %s" % v1)
A(open(b3 + "/courant/doc.txt").read() == "version 1" and not os.path.lexists(b3 + "/courant/lien"), "exFAT : copie courante, lien symbolique ignoré")
ecrire("doc.txt", "version 2, plus longue"); os.remove(HOME + "/supprimé.txt"); ecrire("nouveau.txt", "n"); v2 = sauver(D3, 60)
A(v2["statut"] == "ok" and open(b3 + "/courant/doc.txt").read() == "version 2, plus longue" and not os.path.exists(b3 + "/courant/supprimé.txt"), "exFAT : 2e sauvegarde")
A(open(b3 + "/versions/" + v2["id"] + "/doc.txt").read() == "version 1" and open(b3 + "/versions/" + v2["id"] + "/supprimé.txt").read() == "il disparaîtra", "exFAT : anciennes versions rangées par date")
# interruption sur un disque sans liens durs : la sauvegarde précédente reste entièrement retrouvable
ecrire("lourd/a.bin", os.urandom(2 << 20)); ecrire("lourd/b.bin", os.urandom(2 << 20)); ecrire("doc.txt", "version 3")
env["TIPPOS_SAUVEGARDE_SONDE"] = os.environ["TIPPOS_SAUVEGARDE_SONDE"]
code, out, arr, vu = interrompre(D3, dict(env, TIPPOS_SAUVEGARDE_HORLOGE="2026-12-01T11:30:00"))
A(code == 5 and S.ids(b3) == [v1["id"], v2["id"]], "exFAT : arrêt propre")
A(open(S.restaurer(b3, v2["id"], "doc.txt", vers=nouveau("r1"))).read() == "version 2, plus longue", "exFAT : après interruption, la dernière bonne sauvegarde se restaure intacte")
A(not os.path.lexists(os.path.join(nouveau("r1b"), "x")) and not any("lourd" in m for m in S.manifeste(b3, v2["id"])), "exFAT : la copie interrompue n'apparaît pas dans la dernière bonne")
v3 = sauver(D3, 120); A(v3["statut"] == "ok" and S.ids(b3) == [v1["id"], v2["id"], v3["id"]], "exFAT : reprise")
for ident, attendu in ((v1["id"], "version 1"), (v2["id"], "version 2, plus longue"), (v3["id"], "version 3")):
    A(open(S.restaurer(b3, ident, "doc.txt", vers=nouveau("r" + ident))).read() == attendu, "exFAT : doc.txt tel qu'il était le " + ident)
A(open(S.restaurer(b3, v1["id"], "supprimé.txt", vers=nouveau("r2"))).read() == "il disparaîtra", "exFAT : fichier supprimé retrouvé")
A(not S.manifeste(b3, v1["id"]).count("nouveau.txt") and "nouveau.txt" in S.manifeste(b3, v2["id"]), "exFAT : chaque date ne contient que ses fichiers")
d3 = S.restaurer(b3, v1["id"], "dossier", vers=nouveau("r3")); A(open(d3 + "/photo.jpg", "rb").read() == open(HOME + "/dossier/photo.jpg", "rb").read(), "exFAT : dossier restauré")
A([e["nom"] for e in S.parcourir(b3, v1["id"], "")] == ["dossier", "Casse.txt", "doc.txt", "supprimé.txt"] or "supprimé.txt" in [e["nom"] for e in S.parcourir(b3, v1["id"], "")], "exFAT : parcourir une date")
A([x["ouvrable"] for x in S.liste(b3)] == [False, False, True], "exFAT : seule la dernière s'ouvre telle quelle")
del os.environ["TIPPOS_SAUVEGARDE_SONDE"]

# ---------- 12. ligne de commande ----------
def cli(*a, **e): return subprocess.run([sys.executable, FICHIER, *a], env=dict(os.environ, **e), capture_output=True, text=True)
r = cli("sauvegarder", "--disque", T + "/inexistant"); A(r.returncode == 3 and "disque-absent" in r.stdout, "CLI : pas de disque")
e = cli("etat"); A(e.returncode == 0 and "groupes" in json.loads(e.stdout) and json.loads(e.stdout)["auto"] is True, "CLI : état")
A(cli("groupe", "caches", "non").returncode == 0 and "caches" in S.config()["groupes_off"] and cli("groupe", "caches", "oui").returncode == 0 and "caches" not in S.config()["groupes_off"], "CLI : groupes")
A(cli("perso", "ajouter", "Mes Films").returncode == 0 and S.config()["perso"] == ["Mes Films"] and cli("perso", "ajouter", "../x").returncode == 1 and cli("perso", "retirer", "Mes Films").returncode == 0 and S.config()["perso"] == [], "CLI : dossiers à ignorer")
A(cli("auto", "non").returncode == 0 and S.config()["auto"] is False and cli("auto").returncode == 0, "CLI : automatique coupé = rien ne se passe")
A(cli("n'importe quoi").returncode == 2 and cli("avancement").returncode == 0, "CLI : commandes fixes")

L = json.dumps({"blockdevices": [{"path": "/dev/sda", "fstype": None, "mountpoints": [None], "type": "disk", "children": [{"path": "/dev/sda1", "fstype": "ntfs", "mountpoints": [None], "type": "part"}]},
    {"path": "/dev/sdb", "fstype": None, "mountpoints": [None], "type": "disk", "children": [{"path": "/dev/sdb1", "fstype": "exfat", "mountpoints": [None], "type": "part"}, {"path": "/dev/sdb2", "fstype": "ext4", "mountpoints": ["/run/media/x/y"], "type": "part"}, {"path": "/dev/sdb3", "fstype": "crypto_LUKS", "mountpoints": [None], "type": "part"}]}]})
assert S.a_monter(L, lambda p: p.startswith("/dev/sdb")) == ["/dev/sdb1"], "seulement les partitions externes, lisibles et pas encore montées ; jamais un disque interne"
assert S.a_monter("n'importe quoi") == []

shutil.rmtree(T, ignore_errors=True)
print("sauvegarde : tout est bon")
