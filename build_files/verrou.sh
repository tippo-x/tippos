#!/bin/bash
# Écran de connexion TippOS, appelé par composants.sh (étape « composants », en-têtes déjà installés). Résultat dans /out/verrou :
#   /usr/libexec/tippos/plasma-login-greeter, /usr/libexec/tippos/plasma-login-wallpaper
# Les programmes de KDE restent en place : s'ils manquent ou s'arrêtent, /usr/libexec/tippos/ecran-connexion lance ceux de KDE.
set -euo pipefail
V=$(rpm -q --qf '%{VERSION}' plasma-login-manager); R=$(rpm -q --qf '%{VERSION}-%{RELEASE}' plasma-workspace); D=$(dirname "$(readlink -f "$0")")
mkdir -p /tmp/src/verrou; curl -fsSL "https://github.com/KDE/plasma-login-manager/archive/refs/tags/v$V.tar.gz" | tar xz -C /tmp/src/verrou --strip-components=1
python3 "$D/verrou.py" /tmp/src/verrou; cd /tmp/src/verrou
${DNF:-dnf5 -y --setopt=install_weak_deps=False} install --skip-unavailable pam-devel systemd-devel libXau-devel libxcb-devel libX11-devel kf6-{kdbusaddons,kscreen,kirigami,ki18n,kpackage,kwindowsystem,kauth,kcmutils}-devel libkscreen-devel "plasma-workspace-devel-$R" qt6-qtshadertools-devel
cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr -DBUILD_TESTING=OFF
cmake --build build -j"$(nproc)" --target plasma-login-greeter plasma-login-wallpaper
mkdir -p /out/verrou/usr/libexec/tippos
for p in plasma-login-greeter plasma-login-wallpaper; do install -s -m755 "$(find build -type f -name $p -perm -u+x | head -1)" /out/verrou/usr/libexec/tippos/$p; done
if ldd /out/verrou/usr/libexec/tippos/* | grep "not found"; then exit 1; fi
echo "== écran de connexion compilé"
