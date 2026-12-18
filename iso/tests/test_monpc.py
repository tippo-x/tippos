"""Tests de l'analyse de l'outil Mon PC (machine, pilotes, santé, rapport sans données personnelles) : python3 test_monpc.py"""
import importlib.machinery, importlib.util, json, os, struct, sys, tempfile
sys.dont_write_bytecode = True
f = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../system_files/usr/libexec/tippos/monpc")
l = importlib.machinery.SourceFileLoader("monpc", f); s = importlib.util.spec_from_loader("monpc", l); M = importlib.util.module_from_spec(s); l.exec_module(M)

# ---------- cartes graphiques : vraies sorties de `lspci -nnk` ----------
NVIDIA = '''00:02.0 VGA compatible controller [0300]: Intel Corporation Alder Lake-P GT2 [Iris Xe Graphics] [8086:46a6] (rev 0c)
\tSubsystem: Dell Device [1028:0a62]
\tKernel driver in use: i915
\tKernel modules: i915, xe
01:00.0 3D controller [0302]: NVIDIA Corporation GA107M [GeForce RTX 3050 Mobile] [10de:25a2] (rev a1)
\tSubsystem: Dell Device [1028:0a62]
\tKernel driver in use: nvidia
\tKernel modules: nouveau, nvidia_drm, nvidia
00:1f.3 Audio device [0403]: Intel Corporation Alder Lake PCH-P High Definition Audio Controller [8086:51c8] (rev 01)
\tKernel driver in use: snd_hda_intel
'''
g = M.analyser_lspci(NVIDIA)
assert [x["nom"] for x in g] == ["Intel Iris Xe Graphics", "NVIDIA GeForce RTX 3050 Mobile"], g
assert [x["pilote"] for x in g] == ["i915", "nvidia"] and [x["famille"] for x in g] == ["intel", "nvidia"] and not any(x["virtuel"] for x in g)
assert M.juger_pilote(g)["etat"] == "ok"
AMD = '''03:00.0 VGA compatible controller [0300]: Advanced Micro Devices, Inc. [AMD/ATI] Navi 23 [Radeon RX 6600/6600 XT/6600M] [1002:73ff] (rev c1)
\tKernel driver in use: amdgpu
\tKernel modules: amdgpu
'''
g = M.analyser_lspci(AMD); assert g[0]["nom"] == "AMD Radeon RX 6600/6600 XT/6600M" and g[0]["pilote"] == "amdgpu" and g[0]["famille"] == "amd", g
assert M.juger_pilote(g)["etat"] == "ok"
INTEL = '''00:02.0 VGA compatible controller [0300]: Intel Corporation UHD Graphics 620 [8086:5917] (rev 07)
\tKernel driver in use: i915
'''
g = M.analyser_lspci(INTEL); assert g[0]["nom"] == "Intel UHD Graphics 620" and g[0]["famille"] == "intel"
VM = '''00:01.0 VGA compatible controller [0300]: Red Hat, Inc. Virtio 1.0 GPU [1af4:1050] (rev 01)
\tSubsystem: Red Hat, Inc. Device [1af4:1100]
\tKernel driver in use: virtio-pci
'''
g = M.analyser_lspci(VM); assert g[0]["virtuel"] and g[0]["famille"] == "virtuel" and g[0]["pilote"] == "virtio-pci" and "Virtio" in g[0]["nom"], g
assert M.juger_pilote(g)["etat"] == "ok"
NOUVEAU = '''01:00.0 VGA compatible controller [0300]: NVIDIA Corporation GP107 [GeForce GTX 1050 Ti] [10de:1c82] (rev a1)
\tKernel driver in use: nouveau
'''
r = M.juger_pilote(M.analyser_lspci(NOUVEAU)); assert r["etat"] == "regarder" and r["code"] == "libre", r      # pilote libre : pas une panne, mais plus lent
SANS = '''01:00.0 VGA compatible controller [0300]: NVIDIA Corporation GP107 [GeForce GTX 1050 Ti] [10de:1c82] (rev a1)
\tKernel modules: nouveau, nvidia
'''
assert M.juger_pilote(M.analyser_lspci(SANS))["code"] == "sans_pilote"
assert M.juger_pilote([])["etat"] == "inconnu"
assert M.analyser_lspci("") == []

# ---------- Vulkan : vraies sorties de `vulkaninfo --summary` ----------
VK_NV = '''==========
VULKANINFO
==========
Devices:
========
GPU0:
\tapiVersion         = 1.4.303
\tdriverVersion      = 570.133.7.0
\tvendorID           = 0x10de
\tdeviceType         = PHYSICAL_DEVICE_TYPE_DISCRETE_GPU
\tdeviceName         = NVIDIA GeForce RTX 3050 Laptop GPU
\tdriverID           = DRIVER_ID_NVIDIA_PROPRIETARY
\tdriverName         = NVIDIA
\tdriverInfo         = 570.133.07
GPU1:
\tapiVersion         = 1.4.311
\tdeviceType         = PHYSICAL_DEVICE_TYPE_INTEGRATED_GPU
\tdeviceName         = Intel(R) Iris(R) Xe Graphics (ADL GT2)
\tdriverName         = Intel open-source Mesa driver
\tdriverInfo         = Mesa 25.1.0
'''
v = M.analyser_vulkan(VK_NV); assert [x["genre"] for x in v] == ["discrete", "integrated"] and v[0]["pilote"] == "NVIDIA", v
VK_LLVM = '''Devices:
========
GPU0:
\tapiVersion         = 1.4.311
\tdeviceType         = PHYSICAL_DEVICE_TYPE_CPU
\tdeviceName         = llvmpipe (LLVM 20.1.3, 256 bits)
\tdriverID           = DRIVER_ID_MESA_LLVMPIPE
\tdriverName         = llvmpipe
\tdriverInfo         = Mesa 25.1.0 (LLVM 20.1.3)
'''
v = M.analyser_vulkan(VK_LLVM); assert v[0]["genre"] == "logiciel"
carte_reelle = M.analyser_lspci(AMD); carte_vm = M.analyser_lspci(VM)
assert M.juger_3d(carte_reelle, M.analyser_vulkan(VK_NV), True)["etat"] == "ok"
assert M.juger_3d(carte_reelle, v, True)["code"] == "logiciel" and M.juger_3d(carte_reelle, v, True)["etat"] == "regarder"     # carte réelle, 3D logicielle seulement
assert M.juger_3d(carte_vm, v, True)["etat"] == "ok"                          # machine virtuelle : la 3D simulée est normale, pas d'alarme
assert M.juger_3d(carte_reelle, [], False)["etat"] == "inconnu"               # pas d'outil : je ne sais pas

# ---------- processeur, mémoire ----------
CPU_INTEL = "processor\t: 0\nmodel name\t: 12th Gen Intel(R) Core(TM) i7-12700H\nphysical id\t: 0\ncore id\t\t: 0\nflags\t\t: fpu vme sse\n\nprocessor\t: 1\nmodel name\t: 12th Gen Intel(R) Core(TM) i7-12700H\nphysical id\t: 0\ncore id\t\t: 0\nflags\t\t: fpu\n\nprocessor\t: 2\nmodel name\t: 12th Gen Intel(R) Core(TM) i7-12700H\nphysical id\t: 0\ncore id\t\t: 1\nflags\t\t: fpu\n"
c = M.analyser_cpu(CPU_INTEL); assert c == {"nom": "12th Gen Intel Core i7-12700H", "threads": 3, "coeurs": 2, "virtuel": False}, c
CPU_AMD = "processor\t: 0\nmodel name\t: AMD Ryzen 7 5800X 8-Core Processor\nflags\t\t: fpu hypervisor\n"
c = M.analyser_cpu(CPU_AMD); assert c["nom"] == "AMD Ryzen 7 5800X" and c["virtuel"] and c["coeurs"] == 1
assert M.analyser_cpu("processor : 0\nmodel name : AMD Ryzen 5 7640U w/ Radeon 760M Graphics\n")["nom"] == "AMD Ryzen 5 7640U"
assert M.analyser_memoire("MemTotal:       16314652 kB\nMemFree: 1 kB\n") == 16 and M.analyser_memoire("MemTotal: 3900000 kB") == 4 and M.analyser_memoire("") == 0

# ---------- écrans, disques ----------
KS = 'Output: 1 eDP-1\n{"outputs":[{"name":"eDP-1","enabled":true,"connected":true,"currentModeId":"2","modes":[{"id":"1","size":{"width":1920,"height":1080},"refreshRate":60.0},{"id":"2","size":{"width":2560,"height":1600},"refreshRate":165.0}],"serialNumber":"ABC123"},{"name":"HDMI-A-1","enabled":false,"connected":true,"modes":[]}]}'
assert M.analyser_ecrans(KS) == [{"resolution": "2560×1600", "hz": 165}] and M.analyser_ecrans("") == [] and M.analyser_ecrans("{}") == []
LSBLK = '{"blockdevices":[{"name":"nvme0n1","size":1000204886016,"model":"Disque NVMe 1To","rota":false,"tran":"nvme","type":"disk","rm":false},{"name":"sda","size":2000398934016,"model":"Disque dur 2To","rota":true,"tran":"sata","type":"disk","rm":false},{"name":"sdb","size":31914983424,"model":"Cle USB","rota":false,"tran":"usb","type":"disk","rm":true},{"name":"zram0","size":8589934592,"model":null,"rota":false,"tran":null,"type":"disk","rm":false},{"name":"sr0","size":0,"model":"DVD","rota":true,"tran":"sata","type":"rom","rm":true}]}'
d = M.analyser_lsblk(LSBLK); assert [(x["genre"], x["go"]) for x in d] == [("nvme", 1000), ("hdd", 2000), ("usb", 32)], d

# ---------- santé des disques (udisks2, format de `busctl --json=short`) ----------
def var(t, v): return {"type": t, "data": v}
def objets(**drives): return json.dumps({"type": "a{oa{sa{sv}}}", "data": [drives]})
def sata(**p):
    base = dict(SmartSupported=var("b", True), SmartEnabled=var("b", True), SmartUpdated=var("t", 1765000000), SmartFailing=var("b", False), SmartTemperature=var("d", 308.15),
                SmartPowerOnSeconds=var("t", 36000 * 100), SmartNumAttributesFailing=var("i", 0), SmartNumAttributesFailedInThePast=var("i", 0), SmartNumBadSectors=var("x", 0))
    base.update({k: v for k, v in p.items()})
    return {"org.freedesktop.UDisks2.Drive": {"Model": var("s", "Disque dur 2To"), "Serial": var("s", "WD-SECRET123")}, "org.freedesktop.UDisks2.Drive.Ata": base}
def nvme(**p):
    base = dict(SmartUpdated=var("t", 1765000000), SmartCriticalWarning=var("as", []), SmartTemperature=var("q", 318), SmartPowerOnHours=var("t", 1234))
    base.update(p)
    return {"org.freedesktop.UDisks2.Drive": {"Model": var("s", "Disque NVMe 1To")}, "org.freedesktop.UDisks2.NVMe.Controller": base}
dr = "/org/freedesktop/UDisks2/drives/"
r = M.analyser_udisks(objets(**{dr + "a": sata()})); assert r[0]["etat"] == "ok" and r[0]["temp_c"] == 35 and r[0]["heures"] == 1000, r
assert M.juger_disques(r)["etat"] == "ok"
r = M.analyser_udisks(objets(**{dr + "a": sata(SmartFailing=var("b", True))})); j = M.juger_disques(r); assert j["etat"] == "probleme" and j["code"] == "echec" and j["action"] == "sauvegarde"
r = M.analyser_udisks(objets(**{dr + "a": sata(SmartNumBadSectors=var("x", 8))})); assert M.juger_disques(r)["etat"] == "regarder"
r = M.analyser_udisks(objets(**{dr + "a": sata(SmartUpdated=var("t", 0))})); j = M.juger_disques(r); assert j["etat"] == "inconnu" and j["code"] == "jamais_lu"     # jamais lu : on ne devine pas
r = M.analyser_udisks(objets(**{dr + "a": sata(SmartSupported=var("b", False))})); assert M.juger_disques(r)["etat"] == "inconnu"
r = M.analyser_udisks(objets(**{dr + "n": nvme()})); assert r[0]["etat"] == "ok" and r[0]["temp_c"] == 45 and r[0]["type"] == "nvme"
r = M.analyser_udisks(objets(**{dr + "n": nvme(SmartCriticalWarning=var("as", ["spare"]))})); assert M.juger_disques(r)["etat"] == "probleme"
r = M.analyser_udisks(objets(**{dr + "n": nvme(SmartCriticalWarning=var("as", ["temperature"]))})); assert M.juger_disques(r)["etat"] == "regarder"
r = M.analyser_udisks(objets(**{dr + "a": sata(), dr + "n": nvme(SmartCriticalWarning=var("as", ["readonly"]))})); assert M.juger_disques(r)["etat"] == "probleme"     # le pire gagne
assert M.juger_disques(M.analyser_udisks(objets(**{dr + "v": {"org.freedesktop.UDisks2.Drive": {"Model": var("s", "QEMU HARDDISK")}}})))["etat"] == "absent"     # machine virtuelle : pas de SMART, pas une erreur
assert M.analyser_udisks("n'importe quoi") == [] and M.juger_disques(None)["etat"] == "inconnu"
assert M.analyser_nvme_attributs(json.dumps({"data": [{"percent_used": var("y", 12), "avail_spare": var("y", 100), "spare_thresh": var("y", 10)}]})) == ("ok", "")
assert M.analyser_nvme_attributs(json.dumps({"data": [{"percent_used": var("y", 104)}]})) == ("regarder", "usure")
assert M.analyser_nvme_attributs(json.dumps({"data": [{"avail_spare": var("y", 3), "spare_thresh": var("y", 10)}]})) == ("probleme", "reserve")
assert M.analyser_nvme_attributs("zut") is None
assert "WD-SECRET123" not in json.dumps(M.analyser_udisks(objets(**{dr + "a": sata()})))          # le numéro de série n'est jamais lu

# ---------- batterie, températures, place, démarrage, manettes, son ----------
neuve = {"energy_full": "50000000", "energy_full_design": "56000000", "capacity": 80, "status": "Discharging"}
r = M.analyser_batterie(neuve, True); assert r["etat"] == "ok" and r["valeur"]["usure"] == 11
r = M.analyser_batterie({"charge_full": "3000000", "charge_full_design": "5000000", "capacity": 50}, True); assert r["etat"] == "regarder" and r["valeur"]["usure"] == 40
assert M.analyser_batterie({"energy_full": "1000", "energy_full_design": "5000"}, True)["etat"] == "probleme"
assert M.analyser_batterie(None, True)["etat"] == "inconnu" and M.analyser_batterie(None, True)["code"] == "invisible"      # portable sans batterie visible : je ne sais pas
assert M.analyser_batterie(None, False)["etat"] == "absent"                                                                  # tour : normal
assert M.analyser_batterie({"energy_full": "0", "energy_full_design": "0"}, True)["etat"] == "inconnu"
assert M.analyser_batterie({"energy_full": "99999", "energy_full_design": "100"}, True)["etat"] == "inconnu"                 # valeur absurde : on ne la croit pas
assert M.analyser_temperatures([])["etat"] == "inconnu"
assert M.analyser_temperatures([("cpu", 48), ("gpu", 40), ("disque", 38)])["etat"] == "ok"
assert M.analyser_temperatures([("cpu", 88), ("gpu", 40)])["etat"] == "regarder" and M.analyser_temperatures([("cpu", 88)])["valeur"]["chaud"] == "cpu"
assert M.analyser_temperatures([("cpu", 40), ("disque", 82)])["etat"] == "probleme"
assert M.analyser_temperatures([("cpu", 400), ("gpu", -300)])["etat"] == "inconnu"                                            # capteur fou ignoré
assert M.juger_espace(500e9, 1000e9)["etat"] == "ok" and M.juger_espace(8e9, 1000e9)["etat"] == "regarder" and M.juger_espace(1e9, 1000e9)["etat"] == "probleme"
assert M.juger_espace(5e9, 32e9)["etat"] == "regarder" and M.juger_espace(0, 0)["etat"] == "inconnu"
assert M.secure_boot(True, b"\x06\x00\x00\x00\x01")["code"] == "actif" and M.secure_boot(True, b"\x06\x00\x00\x00\x00")["etat"] == "ok"      # désactivé n'est pas une panne
assert M.secure_boot(False, None)["etat"] == "absent" and M.secure_boot(True, None)["etat"] == "inconnu"
# Version signée (tippos-amd-secureboot) : le passage à la version jeu n'est proposé que si Secure Boot est coupé, jamais dans l'autre sens
assert M.secure_boot(True, b"\x06\x00\x00\x00\x00", "tippos-amd-secureboot")["action"] == "passer-jeu" and M.secure_boot(True, b"\x06\x00\x00\x00\x01", "tippos-amd-secureboot")["action"] is None
assert M.secure_boot(True, b"\x06\x00\x00\x00\x00", "tippos-amd")["action"] is None and M.secure_boot(True, b"\x06\x00\x00\x00\x00")["action"] is None
BOOTC = json.dumps({"status": {"booted": {"image": {"version": "1.5.0"}}, "staged": {"image": {"version": "1.5.1"}}}})
assert M.analyser_bootc(BOOTC) == {"version": "1.5.0", "en_attente": True} and M.analyser_bootc("{}") is None and M.analyser_bootc("")is None
assert M.analyser_bootc(json.dumps({"status": {"booted": {"image": {"version": "1.5.0"}}, "staged": None}}))["en_attente"] is False
PROC = 'I: Bus=0003\nN: Name="Keyboard"\nH: Handlers=sysrq kbd event3 leds\n\nI: Bus=0003\nN: Name="Pad"\nH: Handlers=event12 js0\n'
assert M.analyser_manettes(PROC) == 1 and M.analyser_manettes("") == 0
PW = json.dumps([{"type": "PipeWire:Interface:Node", "info": {"props": {"media.class": "Audio/Sink", "node.name": "alsa_output.pci-0000_00_1f.3.analog-stereo"}}},
                 {"type": "PipeWire:Interface:Node", "info": {"props": {"media.class": "Audio/Source", "node.name": "alsa_input.pci-0000_00_1f.3.analog-stereo"}}},
                 {"type": "PipeWire:Interface:Node", "info": {"props": {"media.class": "Video/Source", "node.name": "v4l2_input.usb-cam"}}},
                 {"type": "PipeWire:Interface:Device", "info": {"props": {"media.class": "Audio/Sink"}}}])
assert M.analyser_pwdump(PW) == {"sorties": 1, "micros": 1, "cameras": 1}
assert M.analyser_pwdump(json.dumps([{"type": "PipeWire:Interface:Node", "info": {"props": {"media.class": "Audio/Sink", "node.name": "auto_null"}}}])) == {"sorties": 0, "micros": 0, "cameras": 0}   # sortie factice
assert M.analyser_pwdump("pas du json") is None
assert M.coupe("Volume: 0.40 [MUTED]") is True and M.coupe("Volume: 0.40") is False and M.coupe("Failed to connect") is None
assert M.analyser_nmcli_appareils("ethernet:connected\nwifi:disconnected\nwifi-p2p:disconnected\nloopback:unmanaged\n") == {"wifi": "disconnected", "filaire": True}
assert M.analyser_nmcli_appareils("loopback:unmanaged\n") == {"wifi": None, "filaire": False}
assert M.analyser_nmcli_appareils("wifi:connected (externally)\n")["wifi"] == "connected"
assert M.analyser_bluetoothctl("Controller AA:BB:CC:DD:EE:FF (public)\n\tAlias: Mon PC\n\tPowered: yes\n") == "allume" and M.analyser_bluetoothctl("\tPowered: no\n") == "eteint" and M.analyser_bluetoothctl("No default controller available") is None

# ---------- essais : le son et le micro ----------
with tempfile.TemporaryDirectory() as dd:
    import wave
    w = os.path.join(dd, "t.wav"); M.fabriquer_son(w)
    with wave.open(w) as x:
        assert x.getnchannels() == 2 and x.getsampwidth() == 2
        tr = struct.unpack("<%dh" % (x.getnframes() * 2), x.readframes(x.getnframes()))
    g, d = tr[0::2], tr[1::2]; n = len(g)
    assert max(map(abs, g[: n // 3])) > 5000 and max(map(abs, d[: n // 3])) == 0          # d'abord à gauche seulement
    assert max(map(abs, d[-n // 3:])) > 5000 and max(map(abs, g[-n // 3:])) == 0          # puis à droite seulement
    def wav(ech):
        return b"RIFF" + struct.pack("<I", 0xFFFFFFFF) + b"WAVEfmt " + b"\x10\0\0\0\x01\0\x01\0\x80>\0\0\0}\0\0\x02\0\x10\0" + b"data" + struct.pack("<I", 0) + struct.pack("<%dh" % len(ech), *ech)   # en-tête incomplet, comme après un arrêt brutal
    assert M.niveau_wav(wav([0] * 4000)) == 0
    fort = M.niveau_wav(wav([20000, -20000] * 2000)); doux = M.niveau_wav(wav([300, -300] * 2000))
    assert fort > 80 and 0 < doux < 40 and fort > doux, (fort, doux)
    assert M.niveau_wav(b"") == 0

# ---------- le rapport : rien de personnel ne doit rester ----------
U = ["alex", "Alexandre Dupont", "marie"]; H = ["alexandre-pc.local"]; W = ["MaBox-Dupont 5G", "Livebox-A1B2"]
def F(t): return M.filtrer(t, U, H, W)
for _t in ("ユーザー田中太郎さん", "カフェ東京に接続", "SN S5GXNX0T123456", "wwn-0x5002538f31234567", "disque S5GXNX0T123456 vu", "eui.0025385b21404321"):
    _r = M.filtrer(_t, ["田中太郎"], [], ["カフェ東京"]); assert not any(x in _r for x in ("田中", "カフェ", "S5GXNX", "5002538f", "0025385b")), _r
for _t in ("AMD Ryzen 7 7840HS", "NVIDIA GeForce RTX 4070 [10de:2786]", "TippOS 1.5, noyau 7.2.4-200.fc45.x86_64", "Intel Wi-Fi 6E AX211", "2560x1440@165 Hz", "nvme-cli et usb-c"): assert F(_t) == _t, F(_t)
def nu(t, *interdits):
    r = F(t)
    for i in interdits: assert i.lower() not in r.lower(), (i, r)
    return r
# comptes, chemins
nu("Dossier /home/alex/Documents/Impôts 2025/déclaration.pdf introuvable", "alex", "Impôts", "déclaration")
nu("fichier /var/home/alex/.config/kdeglobals", "alex", "kdeglobals")
nu("depuis ~/Jeux/Mon Jeu Secret/save.dat", "Secret", "save.dat")
nu("clé en /run/media/alex/MA CLE PERSO/photos", "alex", "PERSO", "photos")
nu(r"C:\Users\Alex\Desktop\notes.txt ouvert", "Alex", "notes")
nu("compte alex, ALEX et Alex's PC", "alex")
nu("Propriétaire : Alexandre Dupont (marie)", "Dupont", "Alexandre", "marie")
nu("mail alex@alexandre-pc.local ou dupont.alexandre@example.org", "alex", "example.org", "@")
nu("host alexandre-pc.local, ALEXANDRE-PC, alexandre-pc_2", "alexandre-pc")
nu("uid /run/user/1000/bus", "1000")
# mots proches du nom : on ne les abîme pas
assert F("Alexander et alexa ont un total de 4 Go") == "Alexander et alexa ont un total de 4 Go"
assert F("Fedora Linux 45, TippOS 1.5, noyau 6.17.7-200.fc43.x86_64, Mesa 25.1.0, pilote 570.133.07, x86_64/26.08, 2560×1600@165.00") == "Fedora Linux 45, TippOS 1.5, noyau 6.17.7-200.fc43.x86_64, Mesa 25.1.0, pilote 570.133.07, x86_64/26.08, 2560×1600@165.00"
assert F("Serial ATA controller, heure 12:30:45, du 2020-2025, Vulkan 1.4.303, build 1.2.3") == "Serial ATA controller, heure 12:30:45, du 2020-2025, Vulkan 1.4.303, build 1.2.3"
assert M.filtrer("compte tippos sur fedora, root et user", ["tippos", "root", "user"], ["fedora", "localhost"], []) == "compte tippos sur fedora, root et user"      # noms génériques : rien d'identifiant
assert M.filtrer("total", ["al"], [], []) == "total" and "al" not in M.filtrer('"al" et al@hote /al/x', ["al"], [], []).split("[")[0]
# réseau
for ip in ["192.168.1.42", "10.0.0.1/24", "8.8.8.8", "::1", "fe80::1c2b:3dff:fe4a:5b6c%wlp3s0", "2001:db8::ff00:42:8329", "2001:0db8:0000:0000:0000:ff00:0042:8329", "::ffff:192.0.2.128", "１９２．１６８．０．１"]:
    r = F("adresse " + ip + " ok"); assert "[adresse IP]" in r and "168" not in r and "db8" not in r and "fe80" not in r.lower() and "ffff" not in r.lower() and "192" not in r, (ip, r)
for mac in ["AA:BB:CC:DD:EE:FF", "aa-bb-cc-dd-ee-ff", "aabb.ccdd.eeff", "00:1A:2B:3C:4D:5E", "001a2b3c4d5e"]:
    r = F("lien " + mac + " ok"); assert "[" in r and not any(x in r.lower() for x in ("aa:bb", "ccdd", "1a2b", "aabb")), (mac, r)
r = F("inet6 fe80::a00:27ff:fe4e:66a1/64 link ether 08:00:27:4e:66:a1"); assert "27ff" not in r and "66a1" not in r, r
# identifiants et séries
nu("UUID=3f2504e0-4f89-11d3-9a0c-0305e82c3301 / ext4", "3f2504e0", "0305e82c3301")
nu("root=UUID=ABCD-1234 rw", "ABCD-1234")
nu("machine-id: 4d1f0d2e7c8a4f5b9a6e1c3b2a0d9e8f", "4d1f0d2e")
nu("/dev/disk/by-id/nvme-Disque_NVMe_1To_S4EVNX0R123456J-part2", "S4EVNX0R123456J")
nu("/dev/disk/by-uuid/9b2f-17ac /dev/disk/by-label/MesPhotos", "9b2f", "MesPhotos")
nu("Serial Number: S4EVNX0R123456J", "S4EVNX0R")
nu("serial=ABC-123-XYZ, suite", "ABC-123")
nu("Numéro de série : 99887766 ; modèle X", "99887766")
nu("numéro de série 8H2K9L3 du portable", "8H2K9L3")
nu("S/N: 1234-5678-AB", "1234-5678")
nu("Service Tag: 7XK2M93", "7XK2M93")
nu("board_serial: /1234567/CNWSC00123", "CNWSC")
nu("product_uuid=03000200-0400-0500-0006-000700080009", "0300020")
assert "Serial ATA" in F("Serial ATA controller")
# réseaux Wi-Fi
nu("SSID: MaBox-Dupont 5G\nBSSID: aa:bb:cc:dd:ee:ff", "MaBox", "Dupont", "aa:bb")
nu("connecté à « Livebox-A1B2 » en 5 GHz", "Livebox", "A1B2")
nu("réseau Wi-Fi : Chez Tonton\nsuite", "Tonton")
assert "suite" in F("réseau Wi-Fi : Chez Tonton\nsuite")                                  # on ne mange que la ligne
nu("wifi MABOX-DUPONT 5G (WPA2)", "MaBox")
# plusieurs pièges ensemble : un faux rapport complet
RAPPORT = """Rapport Mon PC - TippOS 1.5.0 (noyau 6.17.7)
Machine : alexandre-pc.local, compte alex
Processeur : 12th Gen Intel Core i7-12700H, 16 Go
Carte graphique : NVIDIA GeForce RTX 3050 Mobile (pilote nvidia)
Disque : Disque NVMe 1To (Serial: S4EVNX0R123456J) monté sur /run/media/alex/DONNEES
Wi-Fi : connecté à MaBox-Dupont 5G, IP 192.168.1.42, passerelle fe80::1, MAC aa:bb:cc:dd:ee:ff
Journal : /var/home/alex/.local/share/x.log, UUID=3f2504e0-4f89-11d3-9a0c-0305e82c3301
Contact : alexandre.dupont@example.org
"""
r = F(RAPPORT)
for x in ("alex", "Dupont", "S4EVNX", "MaBox", "192.168", "fe80", "aa:bb", "3f2504e0", "example.org", "DONNEES", "x.log"): assert x.lower() not in r.lower(), (x, r)
for x in ("NVIDIA GeForce RTX 3050 Mobile", "12th Gen Intel Core i7-12700H", "6.17.7", "Disque NVMe 1To", "pilote nvidia"): assert x in r, (x, r)       # le reste utile survit
assert F(F(RAPPORT)) == F(RAPPORT)                                                         # filtrer deux fois ne change rien
# ---------- scanner : sortie de scanimage -L ----------
assert M.analyser_scanners("device `airscan:e0:Epson XP-5100' is a eSCL Epson XP-5100 ip=192.168.1.20\ndevice `hpaio:/usb/Envy' is a hp Envy all-in-one\n") == ["eSCL Epson XP-5100", "hp Envy all-in-one"]
assert M.analyser_scanners("\nNo scanners were identified. If you were expecting something different,\ncheck that the scanner is plugged in.\n") == []
print("ok")
