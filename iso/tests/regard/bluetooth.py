"""Adaptateur Bluetooth simulé, lancé dans la machine : /dev/vhci donne au noyau une puce qui répond « oui » à tout, sans rien trouver autour.
Les appareils déjà associés sont écrits d'avance, avec des noms inventés."""
import os, struct, subprocess
ICI, ADRESSE = "02:00:00:00:00:01", bytes([1, 0, 0, 0, 0, 2])
for a, nom, classe in (("02:00:00:00:00:11", "Casque du salon", "0x240404"), ("02:00:00:00:00:12", "Manette sans fil", "0x002508"), ("02:00:00:00:00:13", "Clavier de bureau", "0x002540")):
    d = f"/var/lib/bluetooth/{ICI}/{a}"; os.makedirs(d, mode=0o700, exist_ok=True)
    open(f"{d}/info", "w").write(f"[General]\nName={nom}\nClass={classe}\nSupportedTechnologies=BR/EDR;\nTrusted=true\nBlocked=false\n\n[LinkKey]\nKey=000102030405060708090A0B0C0D0E0F\nType=4\nPINLength=0\n")
subprocess.run(["restorecon", "-R", "/var/lib/bluetooth"]); subprocess.run(["modprobe", "hci_vhci"], check=True)
f = os.open("/dev/vhci", os.O_RDWR); os.write(f, b"\xff\x00")
REPONSES = {0x1001: struct.pack("<BHBHH", 6, 0, 6, 0xffff, 0), 0x1002: bytes(64), 0x1003: bytes([3, 0, 0, 0, 0, 0, 0, 0]), 0x1005: struct.pack("<HBHH", 1021, 64, 8, 8), 0x1009: ADRESSE, 0x0c14: bytes(248), 0x0c23: bytes(3), 0x0c38: b"\1"}
while True:
    p = os.read(f, 2048)
    if p[:1] != b"\1": continue
    ordre = struct.unpack_from("<H", p, 1)[0]
    if ordre >> 10 == 1:                                     # recherche, connexion : acceptée, puis rien trouvé
        os.write(f, struct.pack("<BBBBBH", 4, 0x0f, 4, 0, 1, ordre))
        if ordre == 0x0401: os.write(f, b"\4\1\1\0")
        continue
    r = b"\0" + REPONSES.get(ordre, bytes(8)); os.write(f, struct.pack("<BBBBH", 4, 0x0e, 3 + len(r), 1, ordre) + r)
