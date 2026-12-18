"""Tests de l'installateur sans écran : python3 test_moteur.py. Le plus important : ne jamais se tromper de disque."""
import os, sys, tempfile
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../produit/usr/share/tippos-installateur")); import moteur as m
Go = 10**9; EFI = m.GPT_EFI; MSR = "e3c9e316-0b5c-4db8-817d-f92df00215ae"; BDP = "ebd0a0a2-b9e5-4433-87c0-68b6b72699c7"; REC = "de94bba4-06d1-4d40-a16a-bfd50179d6ac"
def p(n, fs="", t="", label=None): return {"name": n, "path": f"/dev/{n}", "type": "part", "size": 1, "fstype": fs, "parttype": t, "label": label}
def d(n, taille, modele, *parts, **k): return {"name": n, "path": f"/dev/{n}", "type": "disk", "size": taille, "ro": False, "rota": False, "tran": "nvme", "vendor": None, "model": modele, "serial": "S" + n, "fstype": None, "label": None, "id-link": f"nvme-{n}", "children": list(parts), **k}
PC = {"blockdevices": [
    d("nvme0n1", 1024 * Go, "Marque Systeme 1T", p("nvme0n1p1", "vfat", EFI, "SYSTEM"), p("nvme0n1p2", "", MSR), p("nvme0n1p3", "ntfs", BDP, "Windows"), p("nvme0n1p4", "ntfs", REC)),
    d("nvme1n1", 512 * Go, "Marque Vide 512"),
    d("sda", 2000 * Go, "Donnees 2T", p("sda1", "", MSR), p("sda2", "ntfs", BDP, "Donnees"), rota=True, tran="sata", vendor="ATA     "),
    d("sdb", 32 * Go, "DataTraveler", p("sdb1", "iso9660", "", "TIPPOS"), tran="usb", vendor="Cle"),
    d("sdc", 0, "Card Reader", tran="usb"), {"name": "zram0", "type": "disk", "size": 8 * Go}, {"name": "loop0", "type": "loop", "size": 1}, {"name": "sr0", "type": "rom", "size": 1}]}
l = m.analyser(PC); print([(x["nom"], x["etat"]) for x in l])
assert [x["nom"] for x in l] == ["Marque Vide 512", "Donnees 2T", "Marque Systeme 1T"]; assert [x["etat"] for x in l] == ["vide", "fichiers", "windows"]; assert l[1]["noms"] == ["Donnees"]
# BitLocker, Linux, clé écrite autrement (Ventoy), disque trop petit, disque sans table de partitions
assert m.analyser({"blockdevices": [d("sda", 500 * Go, "X", p("sda1", "vfat", EFI), p("sda2", "BitLocker", BDP))]})[0]["etat"] == "windows"
assert m.analyser({"blockdevices": [d("sda", 500 * Go, "X", p("sda1", "vfat", EFI), p("sda2", "btrfs"))]})[0]["etat"] == "linux"
assert m.analyser({"blockdevices": [d("sdb", 128 * Go, "Ventoy", p("sdb1", "exfat"))]}, "/dev/sdb1") == []
assert not m.analyser({"blockdevices": [d("sda", 16 * Go, "X")]})[0]["assez"]
assert m.analyser({"blockdevices": [{**d("sda", 500 * Go, "X"), "fstype": "ntfs"}]})[0]["etat"] == "fichiers"
assert m.taille_lisible(512110190592, "fr") == "512 Go" and m.taille_lisible(1024209543168, "fr") == "1 To" and m.taille_lisible(1500 * Go, "fr") == "1,5 To" and m.taille_lisible(2000 * Go, "en") == "2 TB"
# Comptes
for n, i in {"Tippo": "tippo", "Élodie Martin": "elodie", "田中": "", "3pac": "pac", "": "", "Jean-Paul": "jean-paul", "Müßig": "mussig"}.items(): assert m.identifiant(n) == i, (n, m.identifiant(n))
assert m.identifiant_valide("tippo") and not any(map(m.identifiant_valide, ["root", "bazzite", "", "Tippo", "a b", "a;b", "1a"]))
# Recette : un seul disque, désigné par son identifiant fixe ; aucun secret en clair ; pas d'injection par le nom
c = dict(locale="fr_FR.UTF-8", disposition="jp", variante="", seconde="", fuseau="Asia/Tokyo", disque=l[0], nom='Tip"po\nreboot', identifiant="tippo", empreinte="$6$a$b", image="tippos")
k = m.recette(c); lignes = k.splitlines()
assert "ignoredisk --only-use=disk/by-id/nvme-nvme1n1" in lignes and not any(x in k for x in ("nvme0n1", "sda")); assert lignes.count("reboot") == 1 and "xconfig --startxonboot" in lignes and "set fallback=tippos-reglages" in lignes and any(x.endswith("set timeout_style=hidden; set timeout=1; fi") for x in lignes) and not any(x in k for x in ("mokutil", "mmx64", "MOK")) and "{{" not in k and "echo 'jp:' > /etc/tippos/clavier" in k; assert 'gecos="Tip po reboot"' in k
az = m.recette({**c, "disposition": "fr", "variante": "oss"}); assert 'Option "XkbLayout" "fr"' in az and 'Option "XkbVariant" "oss"' in az and "echo 'fr:oss'" in az; ru = m.recette({**c, "disposition": "us", "seconde": "ru"}); assert '"us,ru"' in ru and "grp:alt_shift_toggle" in ru and "/tippos:latest" in ru
assert "timezone Asia/Tokyo --utc" in lignes and "timezone Asia/Tokyo" in m.recette({**c, "windows_a_cote": True}).splitlines()
assert "keyboard --xlayouts='fr (oss)'" in m.recette({**c, "disposition": "fr", "variante": "oss"}); assert m.clavier_ks("us", "", "ru") == "keyboard --xlayouts=us,ru --switch=grp:alt_shift_toggle"
for mauvais in ({"identifiant": "root"}, {"fuseau": "x; rm"}, {"image": "a b"}, {"locale": "fr"}, {"disque": {**l[0], "lien": "a b"}}):
    try: m.recette({**c, **mauvais}); raise SystemExit(f"accepté à tort : {mauvais}")
    except AssertionError: pass
# Clé complète : l'image vient de la clé, les mises à jour toujours du dépôt signé ; une clé faite pour une autre carte, ou incomplète, retombe sur Internet
k = m.recette({**c, "local": 1}); assert f"ostreecontainer --url={m.CLE}:tippos --transport=oci --no-signature-verification" in k.splitlines() and "--enforce-container-sigpolicy --transport registry ghcr.io/tippo-x/tippos:latest" in k and "--transport=registry" in m.recette(c)
with tempfile.TemporaryDirectory() as t:
    import json
    def blob(n, x): os.makedirs(f"{t}/blobs/sha256", exist_ok=True); open(f"{t}/blobs/sha256/{n}", "w").write(x)
    open(f"{t}/index.json", "w").write(json.dumps({"manifests": [{"digest": "sha256:m", "annotations": {"org.opencontainers.image.ref.name": "tippos-amd"}}]})); blob("m", json.dumps({"layers": [{"digest": "sha256:a", "size": 30}, {"digest": "sha256:b", "size": 12}]})); blob("a", "")
    assert m.dans_la_cle("tippos-amd", t) == 0, "un morceau manque"; blob("b", ""); assert m.dans_la_cle("tippos-amd", t) == 42 and m.dans_la_cle("tippos", t) == 0 and m.dans_la_cle("tippos", f"{t}/rien") == 0
# Carte graphique
with tempfile.TemporaryDirectory() as t:
    def carte(n, v, dev):
        os.makedirs(f"{t}/{n}", exist_ok=True)
        for f, x in (("class", "0x030000"), ("vendor", v), ("device", dev)): open(f"{t}/{n}/{f}", "w").write(x + "\n")
    carte("a", "0x1002", "0x744c"); assert m.variante(t, False, False) == "tippos-amd" and m.variante(t, False, True) == "tippos-amd-secureboot"; carte("b", "0x10de", "0x1b80"); assert m.variante(t, False, False) == m.variante(t, False, True) == "tippos-nvidia-ancien"
    carte("b", "0x10de", "0x2684"); assert m.variante(t, False, False) == m.variante(t, False, True) == "tippos"; assert m.variante(t, True, False) == "tippos-amd" and m.variante(t, True, True) == "tippos-amd-secureboot"
# Secure Boot : seules les variantes NVIDIA (noyau de Bazzite, refusé) montrent la page « un réglage à changer » ; tippos-amd (noyau Fedora) jamais
for actif in (True, False):
    m.secure_boot = lambda: actif
    assert [m.bloque_par_secure_boot(x) for x in ("tippos-amd", "tippos-amd-secureboot", "tippos", "tippos-nvidia-ancien")] == [False, False, actif, actif]
assert m._etiquette("a b") == "latest" and m._etiquette("tippos.essai") == "essai" and m._etiquette("tippos.etiquette=secureboot") == "secureboot" and m._etiquette("tippos.etiquette=../x") == "latest"
assert all("set fallback=tippos-reglages" in m.recette({**c, "image": x}).splitlines() for x in ("tippos-amd", "tippos-amd-secureboot", "tippos", "tippos-nvidia-ancien"))
# Avancement : Anaconda parle la langue de l'utilisateur, seul son journal technique reste en anglais
with tempfile.TemporaryDirectory() as t:
    m.TRAVAIL, m.PAQUETS, octets = t, f"{t}/p.log", [1000]; m.recu = lambda: octets[0]; i = m.Installation(c, 4000); ecrire = lambda f, x: open(f"{t}/{f}", "w").write(x)
    i.suivre(); assert (i.etape, i.part) == ("preparation", 0); ecrire("anaconda.log", "Création de efi\n.\n.\n.\n.\n"); i.suivre(); assert i.etape == "disque"
    ecrire("p.log", "INFO:x:ostree image deploy starting\n"); i.suivre(); octets[0] = 3000; i.suivre(); assert i.etape == "telechargement" and .44 < i.part < .46; octets[0] = 5200; i.suivre(); assert i.etape == "ecriture" and i.part <= .93
    ecrire("p.log", "deploy starting\nostree admin deploy complete"); i.suivre(); assert i.etape == "finition" and not i.erreur and not i.fini
    lus = [0]; m.lu = lambda: lus[0]; os.remove(f"{t}/p.log"); z = m.Installation({**c, "local": 4000}, 4000); ecrire("p.log", "deploy starting"); z.suivre(); lus[0] = 2000; z.suivre(); assert z.etape == "ecriture" and .44 < z.part < .46, "clé complète : l'avancement suit la lecture de la clé"; ecrire("p.log", "deploy starting\nostree admin deploy complete")
    ecrire("fini", ""); i.suivre(); assert i.fini and i.part == 1
    j = m.Installation(c, 0); os.remove(f"{t}/fini"); ecrire("erreur", ""); j.suivre(); assert "Création de efi" in j.erreur
print("moteur : tout est bon")
