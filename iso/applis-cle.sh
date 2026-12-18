#!/bin/bash
# Dépôt Flatpak hors ligne pour la clé complète : les applis de base (applis.txt) avec leurs composants, tels que Flathub les a signés.
#   applis-cle.sh <applis.txt> <dossier de sortie>      à lancer en root dans un conteneur Fedora ; le dépôt est dans <sortie>/.ostree/repo
# Rien n'est refait à la main : flatpak vérifie la signature de Flathub en téléchargeant, puis `create-usb` copie commits et signatures tels quels.
# Le système installé les retrouve par leur empreinte (sideload) : ce qui n'y est pas, ou qui a changé depuis, vient d'Internet comme avant.
set -euxo pipefail
dnf -y install flatpak ostree >/dev/null
flatpak remote-add --system --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
mapfile -t A < <(grep -vE '^\s*(#|$)' "$1")
for k in 1 2 3 4 5; do flatpak install --system -y --noninteractive flathub "${A[@]}" && break; [ $k = 5 ] && exit 1; sleep 10; done
# create-usb exige l'identifiant de collection de Flathub (le même que Flathub annonce dans son sommaire)
flatpak remote-modify --system --collection-id=org.flathub.Stable flathub
# Les applis qui téléchargent leur contenu ailleurs (Chrome : .deb de Google) ne peuvent pas être distribuées hors ligne : elles restent sur Internet
L=(); for a in $(flatpak list --system --app --columns=application); do flatpak info --system --show-metadata "$a" | grep -q '^\[Extra Data\]' && echo "hors ligne impossible : $a" || L+=("$a"); done
mapfile -t R < <(printf '%s\n' "${L[@]}")
mkdir -p "$2"; flatpak create-usb --allow-partial "$2" "${R[@]}"
R=$2/.ostree/repo; ostree fsck --repo="$R" --quiet
printf '%s\n' "${L[@]}" > "$2/tippos-liste.txt"; echo "refs dans la clé :"; ostree refs --repo="$R"; du -sm "$R"
