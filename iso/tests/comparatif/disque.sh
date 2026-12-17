#!/usr/bin/env bash
# disque.sh <image> <disque.raw> <meta.json> : écrit l'image sur un disque virtuel prêt à démarrer (comme iso/tests/regard/disque.sh), en chronométrant téléchargement et installation.
set -euo pipefail
D=$(dirname "$(realpath -m "$2")"); mkdir -p "$D"; truncate -s 40G "$2"; t=$(date +%s)
for i in 1 2 3; do podman pull -q "$1" && break; [ "$i" = 3 ] && exit 1; sleep 15; done
t1=$(date +%s)
podman run --rm --privileged --pid=host --security-opt label=disable -v /dev:/dev -v /var/lib/containers:/var/lib/containers -v "$D:/sortie" "$1" \
  bootc install to-disk --generic-image --via-loopback --filesystem btrfs --wipe --skip-fetch-check "/sortie/$(basename "$2")"
t2=$(date +%s)
printf '{"image":"%s","telechargement_s":%d,"installation_s":%d,"taille_image_octets":%s,"digest":"%s"}\n' "$1" $((t1 - t)) $((t2 - t1)) "$(podman image inspect "$1" --format '{{.Size}}')" "$(podman image inspect "$1" --format '{{.Digest}}')" | tee "$3"
