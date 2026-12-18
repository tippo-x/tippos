#!/bin/bash
# usage : run.sh <plasmoid> <sortie>
set +e
(dnf5 -y install python3-pyatspi at-spi2-core dbus-daemon xorg-x11-server-Xvfb plasma-workspace >/dev/null 2>&1 || dnf -y install python3-pyatspi at-spi2-core dbus-daemon xorg-x11-server-Xvfb >/dev/null 2>&1)
rpm -q python3-pyatspi python3-gobject at-spi2-core plasma-workspace which plasmawindowed 2>&1 | head
mkdir -p /run/user/0 && chmod 700 /run/user/0
export XDG_RUNTIME_DIR=/run/user/0 QT_LINUX_ACCESSIBILITY_ALWAYS_ON=1 QT_ACCESSIBILITY=1 QT_QPA_PLATFORM=offscreen LANG=fr_FR.UTF-8 NO_AT_BRIDGE=0
cat > /tmp/in.sh <<'EOT'
/usr/libexec/at-spi-bus-launcher --launch-immediately >/dev/null 2>&1 &
sleep 2
for p in "$@"; do (QML_XHR_ALLOW_FILE_READ=1 plasmawindowed "$p" >/tmp/pw-$p.log 2>&1 &) ; done
python3 /acc/dump.py '*' 14
tail -5 /tmp/pw-*.log
EOT
dbus-run-session -- bash /tmp/in.sh "$@" > "$OUT" 2>&1
