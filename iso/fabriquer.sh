#!/bin/bash
# ISO TippOS = installateur officiel Fedora (inchangé, donc compatible Secure Boot) + nos réglages (images/product.img).
#   fabriquer.sh <version Fedora> <dossier de sortie> [option de démarrage]       à lancer en root dans un conteneur Fedora
#   L'option (« tippos.essai » : installer la version d'essai) ne sert qu'aux essais automatiques, jamais à l'ISO publiée.
set -euxo pipefail
F=$1; SORTIE=$2; W=$(mktemp -d); ICI=$(cd "$(dirname "$0")" && pwd)
dnf -y install lorax xorriso cpio gnupg2 curl rsms-inter-fonts >/dev/null
U=https://dl.fedoraproject.org/pub/fedora/linux/releases/$F/Everything/x86_64/iso
ISO=$(curl -fsSL "$U/" | grep -oE "Fedora-Everything-netinst-x86_64-$F-[0-9.]+\.iso" | sort -V | tail -1)
SOMMES=$(curl -fsSL "$U/" | grep -oE "Fedora-Everything-$F-[0-9.]+-x86_64-CHECKSUM" | sort -V | tail -1)
cd "$W"; curl -fsSL --retry 5 -O "$U/$SOMMES"
# Miroirs Fedora ; reprise là où la connexion a coupé. L'empreinte signée est vérifiée juste après.
for i in 1 2 3 4 5 6 7 8; do curl -fL -sS --retry 3 -C - -o "$ISO" "https://download.fedoraproject.org/pub/fedora/linux/releases/$F/Everything/x86_64/iso/$ISO" && break; sleep 5; done
# L'image de départ doit être signée par Fedora
curl -fsSL https://fedoraproject.org/fedora.gpg | gpg --batch --import; gpg --batch --output sommes --decrypt "$SOMMES"
grep "$ISO" sommes | sha256sum -c -
mkdir -p ajout/images
cp -r "$ICI/produit" "$W/produit"; mkdir -p "$W/produit/usr/share/fonts/inter"; cp /usr/share/fonts/rsms-inter-fonts/Inter-{Regular,Medium,SemiBold,Bold}.ttf "$W/produit/usr/share/fonts/inter/"
find "$W/produit" -type f -exec chmod 644 {} +; chmod 755 "$W/produit/usr/libexec/tippos-installateur" "$W/produit/usr/libexec/tippos-outils/"*
(cd "$W/produit" && find . | cpio -o -H newc --owner=0:0 --quiet | gzip -9) > ajout/images/product.img
mkdir -p "$SORTIE"
# Premier écran : on entre directement dans l'installateur (menu caché ; Échap pendant 2 s pour l'ouvrir : mode graphique simple, vérification de la clé), sans test de la clé imposé
# Démarrage muet : sans ces options, le moindre ralentissement fait défiler du texte technique à l'écran
mkksiso --cmdline "systemd.show_status=false loglevel=3 vt.global_cursor_default=0${3:+ $3}" --volid TIPPOS --add ajout/images -R 'set default="1"' 'set default="0"' -R 'set timeout=60' 'set timeout_style=hidden; set timeout=2' -R "Install Fedora $F" "Installer TippOS / Install TippOS" -R "Test this media & install Fedora $F" "Verifier la cle puis installer TippOS" "$ISO" "$SORTIE/TippOS-installation.iso"
cd "$SORTIE"; sha256sum TippOS-installation.iso > TippOS-installation.iso.sha256; ls -lh
