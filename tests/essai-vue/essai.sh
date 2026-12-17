#!/bin/bash
# TEMPORAIRE (retiré avant la fusion)
set -uo pipefail; cd /src; C=/captures
{ echo "set -uo pipefail"; sed -n '/^mkdir -p \/out/,/^DEVEL=/p' build_files/composants.sh; } > /tmp/prep.sh
cp -r build_files /ctx; bash /tmp/prep.sh > $C/prep.log 2>&1 || { tail -30 $C/prep.log; exit 1; }
dnf5 -y install google-noto-sans-cjk-fonts plasma-wayland-protocols-devel ImageMagick > $C/dnf2.log 2>&1
bash /ctx/vue.sh > $C/vue.log 2>&1 && echo "== vue compilée" || { echo "!! vue"; grep -nE "rror" $C/vue.log | head -30; tail -15 $C/vue.log; exit 1; }
grep -n "arning" $C/vue.log | head -20
B=/tmp/src/vue; sed -i 's/"org.tippos.vue"/"org.tippos.absente"/' $B/effet/overvieweffect.cpp; cmake --build $B/build >/dev/null; find $B/build -name tippos_vue.so -exec cp {} /tmp/panne.so \;
cp -a /out/vue/. /; cp -a system_files/usr/share/kwin/. /usr/share/kwin/
sed -i 's/^\[Plugins\]$/[Plugins]\ntippos_vueEnabled=true\noverviewEnabled=false/' /etc/xdg/kwinrc; grep -A4 '^\[Plugins' /etc/xdg/kwinrc
rpm -q bazaar; dnf5 -y reinstall bazaar > $C/bazaar.log 2>&1 || { dnf5 download --destdir /tmp bazaar >> $C/bazaar.log 2>&1; rpm -Uvh --force /tmp/bazaar*.rpm >> $C/bazaar.log 2>&1; }; tail -2 $C/bazaar.log
python3 /ctx/boutique.py || echo "!! boutique"
cd /tmp; X=$(find /usr/share/plasma-wayland-protocols -name fake-input.xml | head -1); wayland-scanner client-header "$X" fi.h; wayland-scanner private-code "$X" fi.c
gcc -I/tmp -o /usr/bin/souris /src/tests/essai-vue/souris.c fi.c -lwayland-client -lm || { echo "!! souris"; exit 1; }
useradd -m essai 2>/dev/null; chmod -R a+rw /dev/dri 2>/dev/null; chmod 777 $C; U=$(id -u essai)
mkdir -p /run/dbus /run/user/$U; chown essai /run/user/$U; chmod 700 /run/user/$U; dbus-daemon --system --fork
for mode in ${MODES:-sombre:fr_FR:1:1 clair:ja_JP:1:1 ecrans:fr_FR:1:2 panne:fr_FR:1:1}; do IFS=: read -r ton lg ech nb <<< "$mode"
  [ $ton = panne ] && cp /tmp/panne.so /usr/lib64/qt6/plugins/kwin/effects/plugins/tippos_vue.so
  runuser -u essai -- env HOME=/home/essai XDG_RUNTIME_DIR=/run/user/$U LANG=$lg.UTF-8 LC_ALL=$lg.UTF-8 MODE=$ton NB=$nb ECHELLE=$ech timeout 420 dbus-run-session bash /src/tests/essai-vue/bureau.sh > "$C/bureau-$ton.log" 2>&1
  pkill -u essai; sleep 2; rm -rf /home/essai/.config /home/essai/.local /home/essai/.cache
done
grep -E "tippos|Vue TippOS|overview|Barre|Vignette|Tas\.qml|alttab|titres" $C/bureau-*.log | sort | uniq -c | sort -rn | cut -c1-260 | head -50
grep -h "^==\|^!!" $C/bureau-*.log; exit 0
