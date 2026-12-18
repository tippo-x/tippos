#!/bin/bash
# Cette image est-elle téléchargeable sans compte, comme le fait l'installateur ?   publique.sh <image> <étiquette>
set -uo pipefail
J=$(curl -fsS --retry 3 "https://ghcr.io/token?service=ghcr.io&scope=repository:tippo-x/$1:pull" | sed -n 's/.*"token":"\([^"]*\)".*/\1/p')
[ -n "$J" ] && curl -fsS --retry 3 -o /dev/null -H "Authorization: Bearer $J" -H 'Accept: application/vnd.oci.image.manifest.v1+json, application/vnd.oci.image.index.v1+json, application/vnd.docker.distribution.manifest.v2+json' "https://ghcr.io/v2/tippo-x/$1/manifests/$2" && { echo "ghcr.io/tippo-x/$1:$2 est téléchargeable par tous"; exit 0; }
echo "::error title=Image non téléchargeable::ghcr.io/tippo-x/$1:$2 est absente ou privée. Si elle vient d'être publiée : github.com/users/tippo-x/packages/container/$1/settings, « Change visibility », Public"; exit 1
