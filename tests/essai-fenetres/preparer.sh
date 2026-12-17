#!/bin/bash
# (temporaire) compile Darkly avec les retouches TippOS dans l'image, installe la configuration de la branche, ouvre les scènes
set -uo pipefail
{ sed -n '/^mkdir -p \/out/,/^DEVEL=/p' /ctx/composants.sh; echo 'DARKLY_REV=v0.5.49'; } > /tmp/prep.sh
if [ -s /dev-cache/dev.tar.zst ]; then tar -C / --zstd -xf /dev-cache/dev.tar.zst; ldconfig
else touch /tmp/repere; sleep 1; ( source /tmp/prep.sh ) > /captures/prep.log 2>&1
  find /usr /etc -xdev -cnewer /tmp/repere \( -type f -o -type l \) ! -path '*/rpm/*' ! -path '*/doc/*' ! -path '/etc/ld.so.cache' > /tmp/liste; tar -C / --zstd -cf /dev-cache/dev.tar.zst -T /tmp/liste 2>/dev/null; ls -la /dev-cache; fi
git clone -q https://github.com/Bali10050/Darkly.git /tmp/darkly && cd /tmp/darkly && git checkout -q v0.5.49
python3 /ctx/boutons-fenetre.py "$PWD" || exit 1
cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr -DBUILD_TESTING=OFF -DBUILD_QT5=OFF -DBUILD_QT6=ON > /captures/cmake.log 2>&1 || { tail -30 /captures/cmake.log; exit 1; }
cmake --build build -j"$(nproc)" > /captures/ninja.log 2>&1 || { grep -A6 'error:' /captures/ninja.log | head -80; exit 1; }
cmake --install build --strip > /captures/install.log 2>&1; grep -i dolphin /captures/install.log
cp -r /src/system_files/. /
sed -i 's/^TopCornerRadius=.*/TopCornerRadius=20/; s/^BottomCornerRadius=.*/BottomCornerRadius=20/' /etc/xdg/kwinrc
rpm -q dolphin kwin plasma-workspace kf6-kio-core-libs kwrite qt6-qtbase; locale -a | grep -i '^fr_FR\|^de_DE\|^ja'; command -v qml-qt6 spectacle kwrite kdialog systemsettings dolphin
useradd -m essai 2>/dev/null; chmod 666 /dev/dri/* 2>/dev/null; mkdir -p /run/user/essai; chown essai /run/user/essai /captures; chmod 700 /run/user/essai
mkdir -p /usr/share/kwin/scripts/sonde/contents/code
echo '{"KPackageStructure":"KWin/Script","KPlugin":{"Id":"sonde","Name":"sonde","Version":"1"},"X-Plasma-API":"javascript","X-Plasma-MainScript":"code/main.js"}' > /usr/share/kwin/scripts/sonde/metadata.json
cat > /usr/share/kwin/scripts/sonde/contents/code/main.js <<'J'
var places = { dolphin: [90, 90, 960, 660], systemsettings: [800, 300, 1000, 680], kwrite: [110, 90, 900, 600], kdialog: [700, 330, 1000, 660] };
function placer(w) {
  var c = ("" + w.resourceClass).split(".").pop();
  print("SONDE " + w.resourceClass + " | " + w.caption + " | " + JSON.stringify(w.frameGeometry) + " | client " + JSON.stringify(w.clientGeometry) + " ssd " + !w.noBorder);
  for (var k in places) if (c.indexOf(k) >= 0 && w.normalWindow && !w.transient && ("" + w.caption).indexOf("Corbeille") < 0) { var p = places[k]; w.frameGeometry = { x: p[0], y: p[1], width: p[2], height: p[3] }; }
  if (("" + w.caption).indexOf("Téléchargements") >= 0) w.setMaximize(true, true);
}
workspace.windowAdded.connect(placer);
J
for s in "sombre 1" "clair 1" "sombre 1.5"; do set -- $s; setpriv --reuid=essai --regid=essai --init-groups env -i HOME=/home/essai USER=essai PATH=/usr/bin:/bin dbus-run-session -- bash /src/tests/essai-fenetres/scenes.sh "$1" "$2"; done
ls -la /captures | head -40
