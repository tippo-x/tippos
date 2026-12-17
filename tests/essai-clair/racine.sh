#!/bin/bash
# TEMPORAIRE : panneaux en clair et en sombre, dans l'image d'essai.
cd /tmp; dnf5 -y install gcc wayland-devel plasma-wayland-protocols-devel > /tmp/dnf.log 2>&1 || dnf5 -y install gcc wayland-devel plasma-wayland-protocols >> /tmp/dnf.log 2>&1 || tail -5 /tmp/dnf.log
X=$(find /usr/share -name fake-input.xml | head -1); wayland-scanner client-header "$X" fi.h; wayland-scanner private-code "$X" fi.c; gcc -I/tmp -o /usr/bin/souris /src/tests/essai-clair/souris.c fi.c -lwayland-client -lm || echo "souris non compilée"
[ "$ETAT" != avant ] && for d in plasma/plasmoids plasma/desktoptheme; do cp -a /src/system_files/usr/share/$d/. /usr/share/$d/; done && cp -a /src/system_files/usr/libexec/tippos/. /usr/libexec/tippos/ && chmod 755 /usr/libexec/tippos/*
useradd -u 1500 -M -d /maison essai; chown 1500 /maison; chmod -R a+rw /dev/dri 2>/dev/null
mkdir -p /run/dbus /run/user/1500; dbus-daemon --system --fork 2>/dev/null; (NetworkManager >/dev/null 2>&1 &); chown 1500 /run/user/1500; chmod 700 /run/user/1500
runuser -u essai -- env HOME=/maison XDG_RUNTIME_DIR=/run/user/1500 LANG=fr_FR.UTF-8 LC_ALL=fr_FR.UTF-8 ETAT=$ETAT timeout 900 dbus-run-session bash /src/tests/essai-clair/bureau.sh 2>&1
cp /tmp/shell.log /captures/shell.log; chmod -R a+rwX /captures
