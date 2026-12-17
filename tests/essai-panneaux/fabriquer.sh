#!/bin/bash
# TEMPORAIRE (retiré avant la fusion) : dans l'image d'essai, compile les panneaux, ouvre un vrai bureau avec de faux appareils, photographie.
set -uo pipefail; cd /src; C=/captures
{ echo "set -uo pipefail"; sed -n '/^mkdir -p \/out/,/^DEVEL=/p' build_files/composants.sh; } > /tmp/prep.sh
cp -r build_files /ctx; bash /tmp/prep.sh > $C/prep.log 2>&1 || { tail -30 $C/prep.log; exit 1; }
dnf5 -y install plasma-wayland-protocols-devel python3-dbusmock google-noto-sans-cjk-fonts kf6-networkmanager-qt pulseaudio-utils > $C/dnf2.log 2>&1 || tail -5 $C/dnf2.log
P=$(rpm -q --qf '%{VERSION}' plasma-workspace); V=$(rpm -q --qf '%{VERSION}' plasma-desktop)
cat /usr/lib64/qt6/qml/org/kde/plasma/private/clipboard/qmldir > $C/qmldir-presse.txt
# Une compilation est gardée d'un essai à l'autre tant que ses sources ne changent pas
garder() { local n=$1 k=$2; shift 2; if [ "$(cat /sortie/$n.cle 2>/dev/null)" = "$k" ]; then mkdir -p /out/$n; cp -a /sortie/$n/. /out/$n/; echo "== $n repris"; return; fi
  ( set -e; "$@" ) > $C/$n.log 2>&1 && [ -d /out/$n ] && { echo "== $n compilé"; mkdir -p /sortie/$n; cp -a /out/$n/. /sortie/$n/; echo "$k" > /sortie/$n.cle; } || { echo "!! $n"; grep -nE "rror|a changé" $C/$n.log | head -30; tail -15 $C/$n.log; }; }
faire_dock() { set -e; mkdir -p /tmp/src/dock; curl -fsSL "https://github.com/KDE/plasma-desktop/archive/refs/tags/v$V.tar.gz" | tar xz -C /tmp/src/dock --strip-components=1
  python3 /ctx/dock.py /tmp/src/dock "$V"; python3 /ctx/menus.py dock /tmp/src/dock; python3 /ctx/panneaux.py dock /tmp/src/dock; cd /tmp/src/dock
  cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr -DBUILD_TESTING=OFF; cmake --build build -j"$(nproc)"; DESTDIR=/out/dock cmake --install build --strip; }
sed -i "s/model.Type === PlasmaNM.Enums.Wired \&\& //" /ctx/panneaux.py      # essai : le faux réseau est une borne Wi-Fi nommée comme une connexion filaire
sed -i "s#^python3 \"\$ICI/panneaux.py\" presse-papiers.*#true#" /ctx/panneaux.sh      # essai : le Presse-papiers de cette version a déjà changé, sans rapport avec ce lot
garder panneaux "$(cat /ctx/panneaux.py /ctx/panneaux.sh | sha256sum | cut -c1-16)" bash /ctx/panneaux.sh "$P"
garder dock "$(cat /ctx/dock.py /ctx/menus.py /ctx/panneaux.py | sha256sum | cut -c1-16)" faire_dock
for c in panneaux dock; do [ -d /out/$c ] && cp -a /out/$c/. /; done
cp -a system_files/usr/share/. /usr/share/; cp -a system_files/etc/. /etc/
printf '\n[TabBox]\nLayoutName=org.tippos.alttab\n' >> /etc/xdg/kwinrc
cd /tmp; X=$(find /usr/share/plasma-wayland-protocols -name fake-input.xml | head -1); wayland-scanner client-header "$X" fi.h; wayland-scanner private-code "$X" fi.c
gcc -I/tmp -o /usr/bin/souris /src/tests/essai-panneaux/souris.c fi.c -lwayland-client -lm || { echo "!! souris"; exit 1; }
useradd -m essai 2>/dev/null; chmod -R a+rw /dev/dri /dev/rfkill 2>/dev/null; chmod 777 $C; U=$(id -u essai)
mkdir -p /run/dbus /run/user/$U; chown essai /run/user/$U; chmod 700 /run/user/$U
# Tout le monde peut posséder et appeler n'importe quel service : bus privé du conteneur
sed 's#</busconfig>#<policy context="default"><allow own="*"/><allow send_destination="*"/><allow receive_sender="*"/></policy></busconfig>#' /usr/share/dbus-1/system.conf > /usr/share/dbus-1/system-essai.conf
dbus-daemon --config-file=/usr/share/dbus-1/system-essai.conf --fork --address=unix:path=/run/dbus/system_bus_socket; (python3 /src/tests/essai-panneaux/faux.py > $C/faux.log 2>&1 &) ; sleep 8; cat $C/faux.log | tail -5
for mode in ${MODES:-sombre:fr_FR:1}; do IFS=: read -r ton lg ech <<< "$mode"
  runuser -u essai -- env HOME=/home/essai XDG_RUNTIME_DIR=/run/user/$U LANG=$lg.UTF-8 LC_ALL=$lg.UTF-8 MODE=$ton NOM="$ton-${lg%_*}-$ech" ECHELLE=$ech timeout 560 dbus-run-session bash /src/tests/essai-panneaux/bureau.sh > "$C/bureau-$ton-${lg%_*}-$ech.log" 2>&1
  pkill -u essai; sleep 2; rm -rf /home/essai/.config /home/essai/.local /home/essai/.cache
done
grep -hE "(Syntax|Reference|Type)Error|is not a type|Cannot assign|unavailable|non-existent|Binding loop" $C/bureau-*.log | sort | uniq -c | sort -rn | head -40
grep -h "Alt+Tab :" $C/bureau-*.log
exit 0
