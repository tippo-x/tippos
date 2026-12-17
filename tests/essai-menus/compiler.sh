#!/bin/bash
# TEMPORAIRE (retiré avant la fusion) : dans l'image d'essai, compile les menus, pose les fichiers de la branche, ouvre un vrai bureau et photographie.
set -uo pipefail
cd /src; cp -r build_files /ctx
mkdir -p /out; cp -a /sortie/. /out/ 2>/dev/null; rm -f /out/alertes.txt
{ echo "set -uo pipefail"; sed -n '/^GLASS_REPO=/,/^DARKLY_REV=/p; /^mkdir -p \/out/,/^DEVEL=/p' build_files/composants.sh; } > /tmp/prep.sh
bash /tmp/prep.sh > /captures/prep.log 2>&1 || { tail -30 /captures/prep.log; exit 1; }
V=$(rpm -q --qf '%{VERSION}' plasma-workspace); eval "$(grep -E '^DARKLY_(REPO|REV)=' build_files/composants.sh)"
etape() { local n=$1; shift; ( set -e; "$@" ) > "/captures/$n.log" 2>&1 && echo "== $n compilé" || { echo "== $n NON compilé"; grep -nE "rror|a changé" "/captures/$n.log" | head -20; tail -8 "/captures/$n.log"; }; }
construire() { cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr -DBUILD_TESTING=OFF "$@"; cmake --build build -j"$(nproc)"; }
darkly() { set -e; git clone -q "$DARKLY_REPO" /tmp/src/darkly; cd /tmp/src/darkly; git checkout -q "$DARKLY_REV"; python3 /ctx/boutons-fenetre.py "$PWD"; python3 /ctx/menus.py darkly "$PWD"; construire -DBUILD_QT5=OFF -DBUILD_QT6=ON; DESTDIR=/out/darkly cmake --install build --strip; }
dock() { set -e; mkdir -p /tmp/src/dock; V=$(rpm -q --qf '%{VERSION}' plasma-desktop); curl -fsSL "https://github.com/KDE/plasma-desktop/archive/refs/tags/v$V.tar.gz" | tar xz -C /tmp/src/dock --strip-components=1
  python3 /ctx/dock.py /tmp/src/dock "$V"; python3 /ctx/menus.py dock /tmp/src/dock; cd /tmp/src/dock; construire; DESTDIR=/out/dock cmake --install build --strip; }
menus() { python3 /ctx/menus.py bureau /out/menus "$V"; }
# Chaque compilation est gardée d'un essai à l'autre tant que sa partie de menus.py ne change pas
python3 - <<'P' > /tmp/cles
import sys, hashlib; sys.path.insert(0, "/ctx"); import inspect, menus as m
src = lambda *o: hashlib.sha256("".join(x if isinstance(x, str) else inspect.getsource(x) for x in o).encode()).hexdigest()[:16]
print("darkly", src(m.MESURES, m.DESSIN, m.TAILLE, m.VERRE, m.darkly)); print("dock", src(m.dock)); print("menus", src(m.BUREAU, m.PROJET, m.INFOBULLE, m.bureau, str(m.ICONES), m.icones))
P
while read -r c k; do [ "$(cat /sortie/$c.cle 2>/dev/null)" = "$k" ] && [ -d /out/$c ] && { echo "== $c repris"; continue; }
  mkdir -p /out; [ -d /out/$c ] && mv /out/$c /tmp/vieux-$c; etape $c $c; [ -d /out/$c ] && { mkdir -p /sortie/$c; cp -a /out/$c/. /sortie/$c/; echo "$k" > /sortie/$c.cle; }; done < /tmp/cles
for c in darkly dock menus; do [ -d /out/$c ] && cp -a /out/$c/. /; done
cp -a system_files/usr/share/. /usr/share/; cp -a system_files/etc/. /etc/
{ rpm -q plasma-workspace kwin qt6-qtbase; find /out/menus -type f | grep -v icons; cat /usr/lib64/qt6/qml/org/kde/plasma/core/qmldir; grep -rn "Meta+I" /usr/share/applications/systemsettings.desktop /usr/share/kglobalaccel 2>/dev/null; fc-list | grep -i "google sans flex" | head -2; } > /captures/faits.txt 2>&1
cd /tmp; X=$(find /usr/share/plasma-wayland-protocols -name fake-input.xml | head -1); wayland-scanner client-header "$X" fi.h; wayland-scanner private-code "$X" fi.c
gcc -I/tmp -o /usr/bin/souris /src/tests/essai-menus/souris.c fi.c -lwayland-client -lm || echo "souris non compilée"
useradd -m essai 2>/dev/null; chmod -R a+rw /dev/dri 2>/dev/null; chmod 777 /captures
U=$(id -u essai); mkdir -p /run/dbus /run/user/$U; dbus-daemon --system --fork 2>/dev/null; (NetworkManager >/dev/null 2>&1 &); chown essai /run/user/$U; chmod 700 /run/user/$U
while read -r mode langue echelle; do
  N="$mode-$langue-$echelle"; mkdir -p "/home/essai/$N"; chown essai "/home/essai/$N"
  runuser -u essai -- env HOME=/home/essai/$N XDG_RUNTIME_DIR=/run/user/$U LANG=$langue.UTF-8 LC_ALL=$langue.UTF-8 LANGUAGE=${langue%_*} MODE=$mode ECHELLE=$echelle NOM=$N timeout 260 dbus-run-session bash /src/tests/essai-menus/bureau.sh > "/captures/bureau-$N.log" 2>&1 < /dev/null
  pkill -u essai; sleep 2; pkill -9 -u essai
done <<'L'
sombre fr_FR 1
clair fr_FR 1
sombre ja_JP 1
sombre fr_FR 1.5
L
ls /captures
