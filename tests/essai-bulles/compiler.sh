#!/bin/bash
# TEMPORAIRE (retiré avant la fusion) : dans l'image publiée, compile les bulles, pose le thème de la branche, ouvre un vrai bureau et photographie.
set -uo pipefail
cd /src
{ echo "set -uo pipefail"; sed -n '/^mkdir -p \/out/,/^DEVEL=/p' build_files/composants.sh; } > /tmp/prep.sh
cp -r build_files /ctx 2>/dev/null; bash /tmp/prep.sh > /captures/prep.log 2>&1 || { tail -30 /captures/prep.log; exit 1; }
dnf5 -y install plasma-wayland-protocols-devel wayland-protocols-devel python3-fonttools google-noto-sans-cjk-fonts > /captures/dnf2.log 2>&1 || dnf5 -y install plasma-wayland-protocols wayland-protocols-devel python3-fonttools >> /captures/dnf2.log 2>&1 || tail -5 /captures/dnf2.log
{ echo "== modules"; ls /usr/lib64/qt6/qml/org/kde/plasma/workspace/osd /usr/lib64/qt6/plugins/plasma/applets | grep -i "osd\|notif\|systemtray\|qmldir"; rpm -q plasma-workspace kwin qt6-qtbase fcitx5 fcitx5-mozc
  echo "== icones fcitx"; find / -xdev \( -name '*mozc*' -o -name '*fcitx*' \) \( -name '*.svg' -o -name '*.png' \) 2>/dev/null | head -60
  echo "== kwin"; ls /usr/share/kwin/effects /usr/share/kwin-wayland/effects 2>/dev/null | tr '\n' ' '; fc-list | grep -i "cjk\|jp" | head -5; } > /captures/faits.txt 2>&1
V=$(rpm -q --qf '%{VERSION}' plasma-workspace); mkdir -p /tmp/src/bulles
curl -fsSL "https://github.com/KDE/plasma-workspace/archive/refs/tags/v$V.tar.gz" | tar xz -C /tmp/src/bulles --strip-components=1
( set -e; python3 build_files/notifications.py /tmp/src/bulles "$V"; cd /tmp/src/bulles
  cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr -DBUILD_TESTING=OFF; cmake --build build -j"$(nproc)"
  DESTDIR=/out/bulles cmake --install build --strip; find /out/bulles -type f ) > /captures/compilation.log 2>&1 && echo "== bulles compilées" || { echo "== bulles NON compilées"; grep -n "rror" /captures/compilation.log | head -30; tail -15 /captures/compilation.log; }
[ -d /out/bulles ] && cp -a /out/bulles/. /
# Glyphes あ ア A : tracés tirés de Noto Sans CJK JP (OFL), figés ensuite dans les icônes
python3 tests/essai-bulles/glyphes.py system_files /captures/glyphes > /captures/glyphes.log 2>&1 || cat /captures/glyphes.log
cp -a system_files/usr/share/. /usr/share/; cp -a system_files/etc/. /etc/
mkdir -p /usr/share/fonts/gsf; curl -fsSL -o /usr/share/fonts/gsf/GoogleSansFlex.ttf "https://raw.githubusercontent.com/google/fonts/main/ofl/googlesansflex/GoogleSansFlex%5BROND,opsz,slnt,wdth,wght%5D.ttf"; fc-cache -f
sed -i -E 's/=Inter,10,-1,5,400/=Google Sans Flex,10,-1,5,500/; s/=Inter,8,-1,5,400/=Google Sans Flex,9,-1,5,500/' /etc/xdg/kdeglobals
# Lignes proposées pour les fichiers partagés
for f in /usr/share/tippos/barre-dock.js /usr/share/plasma/look-and-feel/org.tippos.*/contents/layouts/org.kde.plasma.desktop-layout.js; do python3 - "$f" <<'P'
import sys; p = sys.argv[1]; s = open(p).read()
s = s.replace('barre.addWidget("org.kde.plasma.systemtray");', open("/src/tests/essai-bulles/zone.js").read()).replace('"fontFamily", "Inter"', '"fontFamily", "Google Sans Flex"'); open(p, "w").write(s)
P
done
sed -i 's/^PreferTextIcon=.*/PreferTextIcon=False/; s/^ShowLayoutNameInIcon=.*/ShowLayoutNameInIcon=False/' /etc/xdg/fcitx5/conf/classicui.conf
[ "${DECLARE:-1}" = 1 ] && sed -i 's/^UseDeclaredCornerRadius=.*/UseDeclaredCornerRadius=true/; s/^MenuCornerRadius=.*/MenuCornerRadius=24/; s/^RefractionStrength=.*/RefractionStrength=0/' /etc/xdg/kwinrc
# Souris : petit client « fake input » de KWin
cd /tmp; X=$(find /usr/share/plasma-wayland-protocols -name fake-input.xml | head -1); wayland-scanner client-header "$X" fi.h; wayland-scanner private-code "$X" fi.c
gcc -I/tmp -o /usr/local/bin/souris /src/tests/essai-bulles/souris.c fi.c -lwayland-client || echo "souris non compilée"
useradd -m essai 2>/dev/null; chmod -R a+rw /dev/dri 2>/dev/null; ls -l /dev/dri; chmod 777 /captures
mkdir -p /run/dbus /run/user/1500; dbus-daemon --system --fork 2>/dev/null; (NetworkManager >/dev/null 2>&1 &) ; U=$(id -u essai); mkdir -p /run/user/$U; chown essai /run/user/$U; chmod 700 /run/user/$U
for mode in ${MODES:-sombre clair}; do
  runuser -u essai -- env HOME=/home/essai XDG_RUNTIME_DIR=/run/user/$U LANG=fr_FR.UTF-8 LC_ALL=fr_FR.UTF-8 MODE=$mode ECHELLE=${ECHELLE:-1} timeout 400 dbus-run-session bash /src/tests/essai-bulles/bureau.sh > /captures/bureau-$mode.log 2>&1
  pkill -u essai; sleep 2; rm -rf /home/essai/.config /home/essai/.local /home/essai/.cache
done
ls -la /captures | head -60
