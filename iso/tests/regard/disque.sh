#!/usr/bin/env bash
# Écrit une image TippOS, sans rien y changer, sur un disque virtuel prêt à démarrer.   disque.sh <image> <disque.raw>
set -euo pipefail
D=$(dirname "$(realpath -m "$2")"); mkdir -p "$D"; truncate -s 40G "$2"
podman image exists "$1" || for i in 1 2 3; do podman pull -q "$1" && break; [ "$i" = 3 ] && exit 1; sleep 15; done
podman run --rm --privileged --pid=host --security-opt label=disable -v /dev:/dev -v /var/lib/containers:/var/lib/containers -v "$D:/sortie" "$1" \
  bootc install to-disk --generic-image --via-loopback --filesystem btrfs --wipe --skip-fetch-check "/sortie/$(basename "$2")"
