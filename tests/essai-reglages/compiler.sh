#!/bin/bash
# TEMPORAIRE (retiré avant la fusion) : dans l'image d'essai, compile les Réglages, ouvre un vrai bureau et photographie.
set -uo pipefail
cd /src
{ echo "set -uo pipefail"; sed -n '/^mkdir -p \/out/,/^DEVEL=/p' build_files/composants.sh; } > /tmp/prep.sh
cp -r build_files /ctx; bash /tmp/prep.sh > /captures/prep.log 2>&1 || tail -30 /captures/prep.log
rpm -q qt6-qtshadertools-devel kf6-kitemviews-devel || dnf5 -y install qt6-qtshadertools-devel 2>&1 | tail -3
bash /ctx/reglages.sh > /captures/compilation.log 2>&1 || { echo "== NON compilé"; grep -n "rror" /captures/compilation.log | head -30; tail -15 /captures/compilation.log; exit 1; }
tail -8 /captures/compilation.log; cp -a /out/reglages/. /
cp -a system_files/usr/share/. /usr/share/; cp -a system_files/etc/. /etc/; [ -d icones ] && cp -a icones/system_files/usr/share/icons/. /usr/share/icons/
cd /tmp; X=$(find /usr/share/plasma-wayland-protocols -name fake-input.xml | head -1); wayland-scanner client-header "$X" fi.h; wayland-scanner private-code "$X" fi.c
gcc -I/tmp -o /usr/bin/souris /src/tests/essai-reglages/souris.c fi.c -lwayland-client -lm || echo "souris non compilée"
useradd -m essai 2>/dev/null; chmod -R a+rw /dev/dri 2>/dev/null; chmod 777 /captures
mkdir -p /run/dbus; dbus-daemon --system --fork 2>/dev/null; NetworkManager >/dev/null 2>&1; U=$(id -u essai); mkdir -p /run/user/$U; chown essai /run/user/$U; chmod 700 /run/user/$U
for mode in sombre clair japonais; do L=fr_FR.UTF-8; E=1; [ $mode = japonais ] && { L=ja_JP.UTF-8; E=1.5; }
  runuser -u essai -- env HOME=/home/essai XDG_RUNTIME_DIR=/run/user/$U LANG=$L LC_ALL=$L MODE=$mode ECHELLE=$E timeout 300 dbus-run-session bash /src/tests/essai-reglages/bureau.sh > /captures/bureau-$mode.log 2>&1
  pkill -u essai; sleep 2; rm -rf /home/essai/.config /home/essai/.local /home/essai/.cache
done; ls /captures
