#!/bin/bash
# Panneaux TippOS : zone d'icônes, réseau, volume, Bluetooth, presse-papiers, batterie. Ceux de KDE (même version que Plasma), redessinés.
#   panneaux.sh <version de Plasma>     après la préparation des outils de composants.sh ; résultat dans /out/panneaux
# Tout ou rien : des panneaux de deux dessins différents seraient pires que ceux d'origine.
set -euo pipefail
V=$1; S=/tmp/src/panneaux; ICI=$(dirname "$(readlink -f "$0")"); O=/out/panneaux
trap 'r=$?; [ $r = 0 ] || rm -rf "$O"' EXIT
mkdir -p "$S" "$O"
for d in plasma-workspace plasma-nm plasma-pa bluedevil powerdevil libplasma; do
  mkdir -p "$S/$d"; curl -fsSL "https://github.com/KDE/$d/archive/refs/tags/v$V.tar.gz" | tar xz -C "$S/$d" --strip-components=1
done
KF=$(rpm -q --qf '%{VERSION}' kf6-kcoreaddons); mkdir -p "$S/dbus"          # les deux interfaces D-Bus des icônes d'applis
for i in Item Watcher; do curl -fsSL -o "$S/dbus/kf6_org.kde.StatusNotifier$i.xml" "https://raw.githubusercontent.com/KDE/kstatusnotifieritem/v$KF/src/org.kde.StatusNotifier$i.xml"; done
python3 "$ICI/panneaux.py" panneaux "$S" "$V"
cmake -S "$S" -B "$S/build" -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr -DBUILD_TESTING=OFF
cmake --build "$S/build" -j"$(nproc)"
A=$O/usr/lib64/qt6/plugins/plasma/applets; mkdir -p "$A"
for a in systemtray networkmanagement volume bluetooth clipboard battery; do
  f=$(find "$S/build" -name "org.kde.plasma.$a.so" | head -1); [ -n "$f" ] || { echo "!! $a non compilé"; exit 1; }
  install -s -m 755 "$f" "$A/"
done
# Presse-papiers : ses lignes servent aussi à la fenêtre de Win+V ; ce sont des fichiers QML posés sur le disque
M=/usr/lib64/qt6/qml/org/kde/plasma/private/clipboard; mkdir -p "$O$M"; cp "$M"/qmldir "$M"/*.qml "$O$M/"
python3 "$ICI/panneaux.py" presse-papiers "$O$M"
find "$O" -type f
