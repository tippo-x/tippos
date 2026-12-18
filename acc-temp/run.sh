#!/bin/bash
# usage : run.sh <plasmoid> <sortie>
set +e
(dnf5 -y install python3-pyatspi at-spi2-core dbus-daemon xorg-x11-server-Xvfb plasma-workspace >/dev/null 2>&1 || dnf -y install python3-pyatspi at-spi2-core dbus-daemon xorg-x11-server-Xvfb >/dev/null 2>&1)
rpm -q python3-pyatspi python3-gobject at-spi2-core plasma-workspace which plasmawindowed 2>&1 | head
mkdir -p /run/user/0 && chmod 700 /run/user/0
export XDG_RUNTIME_DIR=/run/user/0 QT_LINUX_ACCESSIBILITY_ALWAYS_ON=1 QT_ACCESSIBILITY=1 QT_QPA_PLATFORM=xcb LANG=fr_FR.UTF-8 NO_AT_BRIDGE=0
cat > /tmp/in.sh <<'EOT'
/usr/libexec/at-spi-bus-launcher --launch-immediately >/dev/null 2>&1 &
sleep 2
(/usr/libexec/at-spi2-registryd --use-gnome-session >/tmp/reg.log 2>&1 &)
sleep 1
dbus-send --session --print-reply --dest=org.a11y.Bus /org/a11y/bus org.a11y.Bus.GetAddress 2>&1 | tail -2
export AT_SPI_BUS_ADDRESS=$(dbus-send --session --print-reply --dest=org.a11y.Bus /org/a11y/bus org.a11y.Bus.GetAddress | sed -n 's/.*string "\(.*\)"/\1/p'); echo ADDR=$AT_SPI_BUS_ADDRESS
for p in "$@"; do (QML_XHR_ALLOW_FILE_READ=1 plasmawindowed "$p" >/tmp/pw-$p.log 2>&1 &) ; done
sleep 10; pgrep -a plasmawindowed | cut -c1-80; python3 /acc/dump.py '*' 6 2>&1 | tail -n 150
for f in /tmp/pw-*.log /tmp/reg.log; do echo "## $f"; tail -n 6 $f; done
EOT
xvfb-run -a -s "-screen 0 1280x800x24" dbus-run-session -- bash /tmp/in.sh "$@" > "$OUT" 2>&1
