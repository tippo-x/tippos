#!/bin/bash
# Vue d'ensemble TippOS (Win+W) : effet « tippos_vue », compilé contre la version exacte de KWin.   vue.sh
# Après la préparation des outils de composants.sh ; résultat dans /out/vue. Sans lui, KWin garde sa vue d'origine.
set -euo pipefail
ICI=$(dirname "$(readlink -f "$0")"); O=/out/vue; S=/tmp/src/vue
trap 'r=$?; [ $r = 0 ] || rm -rf "$O"' EXIT
V=$(rpm -q --qf '%{VERSION}' kwin); D=$(rpm -q --qf '%{VERSION}' kwin-devel); [ "$V" = "$D" ] || { echo "!! kwin-devel ($D) différent de KWin ($V)"; exit 1; }
if ! rpm -q kf6-krunner-devel >/dev/null; then
  v=$(rpm -q --qf '%{VERSION}' kf6-krunner); r=$(rpm -q --qf '%{RELEASE}' kf6-krunner)
  dnf5 -y --setopt=install_weak_deps=False install "kf6-krunner-devel-$v-$r" || rpm -i --nodeps "https://kojipkgs.fedoraproject.org/packages/kf6-krunner/$v/$r/x86_64/kf6-krunner-devel-$v-$r.x86_64.rpm"
fi
mkdir -p "$S/kwin"; curl -fsSL "https://github.com/KDE/kwin/archive/refs/tags/v$V.tar.gz" | tar xz -C "$S/kwin" --strip-components=1
python3 "$ICI/vue.py" "$S/kwin" "$S/effet" "$V"
cmake -S "$S/effet" -B "$S/build" -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr -DBUILD_TESTING=OFF
cmake --build "$S/build" -j"$(nproc)"
DESTDIR="$O" cmake --install "$S/build" --strip
[ -f "$O/usr/lib64/qt6/plugins/kwin/effects/plugins/tippos_vue.so" ]; find "$O" -type f
