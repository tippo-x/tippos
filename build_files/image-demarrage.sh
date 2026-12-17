#!/bin/bash
# Image de démarrage du noyau (logo compris). Elle change le moins possible d'une version à l'autre : sinon chaque mise à jour la retélécharge en entier.
#   - sans nouveau : ses micrologiciels NVIDIA pesaient 106 Mo sur 268. Il se charge quelques secondes plus tard, depuis le disque ; le logo s'affiche sans lui.
#   - dates figées, et pas de date de fabrication dedans
set -euo pipefail
KV=$(rpm -q --qf '%{VERSION}-%{RELEASE}.%{ARCH}\n' kernel-core | tail -1); I=/usr/lib/modules/$KV/initramfs.img
export DRACUT_NO_XATTR=1 SOURCE_DATE_EPOCH; SOURCE_DATE_EPOCH=$(rpm -q --qf '%{BUILDTIME}\n' kernel-core | tail -1); mkdir -p "$(realpath -m /root)"
cp -p /usr/lib/os-release /tmp/os-release; trap 'cat /tmp/os-release > /usr/lib/os-release' EXIT
sed -i -E 's/^(VERSION=.*) \([0-9]{8}\)"/\1"/; /^(BUILD_ID|OSTREE_VERSION|IMAGE_VERSION)=/d' /usr/lib/os-release
dracut --force --no-hostonly --reproducible --compress="zstd -19 -T0" --kver "$KV" --add "ostree fido2" --omit-drivers nouveau "$I"
chmod 0600 "$I"; ls -l "$I"
