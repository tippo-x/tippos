#!/bin/bash
# Secure Boot : l'image ne sort que si son unique noyau est signé par Fedora. Le certificat n'est pas copié ici, il est lu dans le shim de l'image :
# c'est exactement celui que le PC utilisera pour accepter ou refuser le noyau.
set -euo pipefail
echouer() { echo "::error title=TippOS::$*"; exit 1; }
N=(/usr/lib/modules/*/); [ ${#N[@]} = 1 ] || echouer "Il faut un seul noyau, il y en a ${#N[@]} : ${N[*]}"
K=${N[0]}vmlinuz; [ -s "$K" ] && [ -s "${N[0]}initramfs.img" ] || echouer "Noyau ou initramfs absent de ${N[0]}"
[ "$(basename "${N[0]}")" = "$(rpm -q --qf '%{VERSION}-%{RELEASE}.%{ARCH}' kernel-core)" ] || echouer "Le noyau ${N[0]} n'est pas celui du paquet kernel-core"
SHIM=$(find /usr/lib/efi /usr/lib/ostree-boot /usr/lib/bootupd -name shimx64.efi | head -1); [ -n "$SHIM" ] || echouer "shim introuvable"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
python3 - "$SHIM" "$T/fedora.der" <<'PY'
import struct, sys
d = open(sys.argv[1], "rb").read(); pe, = struct.unpack_from("<I", d, 0x3c); n, = struct.unpack_from("<H", d, pe + 6); o = pe + 24 + struct.unpack_from("<H", d, pe + 20)[0]
table, symboles = struct.unpack_from("<II", d, pe + 12); noms = table + 18 * symboles
for i in range(n):
    nom, _, _, taille, debut = struct.unpack_from("<8sIIII", d, o + 40 * i); nom = nom.rstrip(b"\0")
    if nom[:1] == b"/": nom = d[noms + int(nom[1:]):].split(b"\0", 1)[0]          # nom long
    if nom != b".vendor_cert": continue
    t, _, p, _ = struct.unpack_from("<IIII", d, debut); open(sys.argv[2], "wb").write(d[debut + p:debut + p + t]); sys.exit()
sys.exit("certificat absent de shim")
PY
openssl x509 -inform der -in "$T/fedora.der" -out "$T/fedora.pem" || echouer "Le certificat contenu dans shim est illisible"
S=$(openssl x509 -in "$T/fedora.pem" -noout -subject); [[ $S == *"Fedora Secure Boot CA"* ]] || echouer "shim ne fait pas confiance à Fedora mais à : $S"
G=$(find /usr/lib/efi /usr/lib/ostree-boot /usr/lib/bootupd -name grubx64.efi | head -1)
for f in "$G" "$K"; do sbverify --cert "$T/fedora.pem" "$f" || { sbverify --list "$f" || true; echouer "$f n'est pas signé par Fedora : un PC avec Secure Boot refuserait de démarrer"; }; done
echo "Secure Boot : $K accepté par $S"
