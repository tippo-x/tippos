#!/bin/bash
# Moins à télécharger, moins à installer. Chaque ligne dit ce qu'on perd ; tout se remet en enlevant la ligne.
#   alleger.sh <variante>      Poids : ce que chaque retrait enlève au téléchargement (mesuré le 2026-12-18 sur tippos-amd).
set -uo pipefail
VARIANTE=${1:-tippos}
retirer() {          # retirer <expression des paquets> : seulement si rien d'autre ne part avec eux
  local l s autres; l=$(rpm -qa --qf '%{NAME}\n' | grep -xE "$1" | sort -u); [ -z "$l" ] && return 0
  s=$(dnf5 -C --assumeno remove --no-autoremove $l 2>&1 | awk '/^Removing/{p=1;next} /^Transaction/{p=0} p&&NF>3{print $1}' | sort -u)
  autres=$(comm -13 <(echo "$l") <(echo "$s") | tr '\n' ' ')
  if [ -n "${autres// }" ]; then echo "::warning title=TippOS::gardé ($1) : emporterait $autres"; return 0; fi
  dnf5 -y remove --no-autoremove $l >/dev/null && echo "retiré : "$l
}
retirer 'intel-opencl(-clang)?|intel-igc(-libs)?|(clang|lld|llvm)[0-9]+-libs|spirv-llvm-translator[0-9]+'     # 111 Mo. Calcul OpenCL sur puce Intel pour les programmes hors boutique ; les applis Flatpak ont le leur
retirer 'scx-(scheds|tools)'                                        # 47 Mo. Ordonnanceurs de processeur expérimentaux, éteints d'origine
retirer 'rocm-(comgr|opencl)'                                       # 42 Mo. Calcul OpenCL sur carte AMD pour les programmes hors boutique ; Ollama et les conteneurs d'IA apportent le leur
retirer 'google-noto-sans(-mono)?-cjk-vf-fonts|default-fonts-cjk-(sans|mono)'          # 31 Mo. Doublon : la version classique (7 graisses) était déjà la seule utilisée
retirer 'cpp'                                                       # 16 Mo. Reste du compilateur C, déjà retiré
retirer 'cldr-emoji-annotation(-dtd)?|unicode-ucd'                  # 14 Mo. Restes d'IBus, remplacé par Fcitx
retirer 'flite|qt6-qtspeech-flite'                                  # 13 Mo. Deuxième voix de synthèse ; le lecteur d'écran garde eSpeak
retirer 'libpinyin(-data)?'                                         # 12 Mo. Reste d'IBus
retirer 'anthy-unicode|kasumi-unicode'                              # 7 Mo. Ancien moteur japonais, remplacé par Mozc
retirer 'buildah'                                                   # 12 Mo. « podman build » reste
retirer 'cockpit-[a-z]+'                                            # 7 Mo. Administration de serveur par le Web, jamais activée
retirer '(tesseract|leptonica|libtiff|liblerc)-devel'               # 7 Mo. Fichiers pour compiler
retirer 'mariadb|stress-ng|plasma-desktop-doc|git-core-doc|sos'     # 16 Mo. Client de base de données, test de charge, notices
# Les images NVIDIA ont le pilote de NVIDIA, avec ses propres micrologiciels ; ceux-ci servent au pilote libre nouveau, qui y est désactivé
if [ "$VARIANTE" != tippos-amd ] && find /usr/lib/firmware/nvidia -name 'gsp_*.bin*' | grep -q .; then retirer 'nvidia-gpu-firmware'; fi          # 105 Mo
# Notices que plus aucun programme n'ouvre (le centre d'aide de KDE est retiré) ; les licences et les pages « man » restent
rm -rf /usr/share/ublue-os/docs /usr/share/doc/* /usr/share/info/* /usr/share/gtk-doc /usr/share/help          # environ 90 Mo
# Fond d'écran de KDE : une seule taille, pour les thèmes qui s'y réfèrent
for d in /usr/share/wallpapers/Next/contents/images*; do [ -n "$(ls "$d"/1920x1080.* 2>/dev/null)" ] && find "$d" -type f ! -name '1920x1080.*' -delete; done          # environ 30 Mo
for p in plasma-desktop plasma-workspace kwin plasma-login-manager dolphin bazaar steam NetworkManager pipewire fcitx5-mozc mesa-vulkan-drivers; do rpm -q $p >/dev/null || { echo "::error::alléger : $p a disparu"; exit 1; }; done
