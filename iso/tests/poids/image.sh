#!/usr/bin/env bash
# L'image publiée, plus seulement les changements d'une branche (réglages et demarrage.sh ; rien n'est recompilé).   image.sh <image> <nouvelle image> <départ> <branche>   en root, à la racine du dépôt
set -euo pipefail
git config --global --add safe.directory "$PWD"; D=$(mktemp -d); mkdir "$D/sys"; B=$(git merge-base "$3" "$4")
for f in $(git diff --name-only --diff-filter=d "$B" "$4" -- system_files); do g=$D/sys/${f#system_files/}; mkdir -p "$(dirname "$g")"; git show "$4:$f" > "$g"; case $g in */usr/bin/*|*/libexec/*) chmod 755 "$g";; *) chmod 644 "$g";; esac; done
git show "$4:build_files/demarrage.sh" > "$D/demarrage.sh"; git diff --quiet "$B" "$4" -- build_files/demarrage.sh && echo 'exit 0' > "$D/demarrage.sh"
chmod 755 "$D/sys"; find "$D/sys" -type d -exec chmod 755 {} +; find "$D/sys" -type f
cat > "$D/Containerfile" <<F
FROM $1
COPY sys /
COPY demarrage.sh /tmp/demarrage.sh
RUN bash /tmp/demarrage.sh; rm -f /tmp/demarrage.sh; grep -q tippos_vueEnabled /etc/xdg/kwinrc || sed -i 's/^\[Plugins\]\$/[Plugins]\ntippos_vueEnabled=true\noverviewEnabled=false/' /etc/xdg/kwinrc; grep -n 'Vue\|vue\|DecorW\|BlurDeco' /etc/xdg/kwinrc; cat /usr/share/tippos/apres-bureau
F
podman build -t "$2" "$D"
