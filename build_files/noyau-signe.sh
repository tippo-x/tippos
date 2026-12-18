#!/bin/bash
# Image tippos-amd-secureboot, posée par-dessus celle de build.sh (Containerfile.secureboot) : le noyau de Bazzite est signé par Universal Blue, que Secure Boot ne connaît pas. On le remplace par celui de Fedora,
# signé par Fedora donc accepté par shim, sans aucune clé à enregistrer.   noyau-signe.sh <contenu de ghcr.io/ublue-os/akmods:main-XX>
set -euxo pipefail
N=$1; M=/usr/lib/modules; ANCIEN=$(basename "$(dirname $M/*/vmlinuz)"); F=$(rpm -E %fedora)
echouer() { echo "::error title=TippOS::$*"; exit 1; }

R=("$N"/kernel-rpms/kernel-core-*.rpm); [ -f "${R[0]}" ] && [ ${#R[@]} = 1 ] || echouer "Noyau de Fedora introuvable : NOYAU doit désigner ghcr.io/ublue-os/akmods:main-$F"
KV=$(rpm -qp --qf '%{VERSION}-%{RELEASE}.%{ARCH}' "${R[0]}")
[[ $KV == *.fc$F.x86_64 ]] || echouer "Le noyau $KV n'est pas fait pour Fedora $F : changer « noyau » dans build.yml"

# Pilotes ajoutés par Bazzite, repris quand Universal Blue les compile aussi pour ce noyau. Ils ne portent pas la signature de Fedora : Secure Boot activé,
# le noyau les ignore. Pas « wl » (Wi-Fi Broadcom) : Bazzite le désactive d'office, et ses listes noires bloquent les pilotes libres.
NOUVEAUX=("$N"/kernel-rpms/kernel{,-core,-modules,-modules-core,-modules-extra}-"$KV".rpm)
for p in xone:xone-kmod-common openrazer:openrazer v4l2loopback:v4l2loopback; do
  K=("$N"/rpms/kmods/kmod-"${p%:*}"-"$KV"-*.rpm); C=("$N"/rpms/common/"${p#*:}"-[0-9]*.rpm)
  if [ -f "${K[0]}" ] && [ -f "${C[0]}" ]; then NOUVEAUX+=("${K[0]}" "${C[0]}"); else echo "::warning title=TippOS::Pilote ${p%:*} absent pour le noyau $KV"; fi
done

# Tous les pilotes de l'ancien noyau s'en vont, avec leurs réglages : sans eux, leurs listes noires priveraient des pilotes libres équivalents (volants Logitech, capteurs)
mapfile -t PILOTES < <(find "$M/$ANCIEN/extra" -name '*.ko*' -exec rpm -qf --qf '%{NAME}\n' {} + | sort -u)
noms() { rpm -q "$@" --qf '%{NAME}\n' 2>/dev/null | grep -v ' ' || true; }        # les réponses avec des espaces sont des « aucun paquet »
mapfile -t RETIRER < <({ noms kernel-devel kernel-devel-matched "${PILOTES[@]}"
  rpm -q --provides "${PILOTES[@]}" | grep -oE '^[^ ]+-kmod\b' | sort -u | while read -r c; do noms --whatrequires "$c"; done
  rpm -q --requires "${PILOTES[@]}" | grep -oE '^[^ ]+-kmod-common\b' | sort -u | while read -r c; do noms --whatprovides "$c"; done; } | sort -u)

# Changer de noyau ne doit ni fabriquer d'initramfs (fait plus bas) ni toucher à /boot
I=/usr/lib/kernel/install.d; mkdir /tmp/install.d; cp -a $I/*.install /tmp/install.d/; for f in $I/*.install; do printf '#!/bin/sh\nexit 0\n' > "$f"; done
rpm -e "${RETIRER[@]}"                                   # sans --nodeps : s'arrête si autre chose en a besoin
mapfile -t NOYAU < <(noms kernel kernel-core kernel-modules kernel-modules-core kernel-modules-extra); rpm -e --nodeps "${NOYAU[@]}"          # les invités de machine virtuelle et usbip en dépendent : le nouveau noyau, installé juste après, les satisfait
rm -rf "${M:?}/$ANCIEN" /usr/src/kernels/* /usr/lib/modprobe.d/new-lg4ff.conf /etc/modprobe.d/default-disable-broadcom-wl.conf          # les mêmes réglages, posés hors paquets par Bazzite
sed -i "s/\"${ANCIEN%.x86_64}\"/\"${KV%.x86_64}\"/" /etc/dnf/versionlock.toml
dnf5 -y --setopt=install_weak_deps=False install "${NOUVEAUX[@]}"
cp -a /tmp/install.d/*.install $I/; rm -rf /tmp/install.d; depmod "$KV"
find /boot -mindepth 1 -delete                           # une copie de la table des symboles ; /boot est vide dans une image
rm -f /etc/modprobe.d/l2tp_*-blacklist.conf              # Fedora bloque L2TP par défaut : le VPN L2TP de TippOS en a besoin

# Caméra virtuelle d'OBS : chargée au démarrage seulement si Secure Boot est coupé, sinon son refus mettrait en échec le chargement de tous les pilotes
rm -f /usr/lib/modules-load.d/v4l2loopback.conf
if [ -d "$M/$KV/extra/v4l2loopback" ]; then
  printf '%s\n' '[Unit]' "Description=TippOS : caméra virtuelle (OBS)" 'ConditionSecurity=!uefi-secureboot' '[Service]' 'Type=oneshot' 'ExecStart=/usr/bin/modprobe v4l2loopback' '[Install]' 'WantedBy=multi-user.target' > /usr/lib/systemd/system/tippos-camera-virtuelle.service
  systemctl enable tippos-camera-virtuelle.service
fi

# Un pilote demandé au démarrage mais absent de ce noyau donnerait une erreur à chaque allumage
grep -rhvE '^\s*([#;]|$)' /usr/lib/modules-load.d /etc/modules-load.d | sort -u | while read -r m; do modprobe -n -q -S "$KV" "$m" || echo "::warning title=TippOS::Le pilote $m est demandé au démarrage mais absent du noyau $KV"; done

# Image de démarrage : mêmes réglages que build.sh
export DRACUT_NO_XATTR=1; mkdir -p "$(realpath -m /root)"
dracut --force --no-hostonly --reproducible --zstd --kver "$KV" --add "ostree fido2" "$M/$KV/initramfs.img"; chmod 0600 "$M/$KV/initramfs.img"
A=/etc/xdg/kcm-about-distrorc; sed -i 's/^\(Variant=[^ ]*\) · .*/\1 · AMD · Intel, Secure Boot/' $A; grep -q '^Variant=.*Secure Boot$' $A || echouer "Nom de l'image absent de la page « À propos »"
rm -rf /var/cache/* /var/log/* /var/lib/dnf 2>/dev/null || true
echo "Noyau $ANCIEN → $KV. Retirés : ${RETIRER[*]}"
