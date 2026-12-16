#!/bin/bash
# Compile les composants visuels de TippOS contre les versions EXACTES de KWin et Qt de l'image :
#   - Glass   : effet KWin de verre liquide (réfraction, reflets)
#   - Darkly  : style d'application aux panneaux translucides et coins arrondis
# Résultat dans /out, copié ensuite dans l'image. Un composant qui ne compile pas n'arrête pas
# la fabrication : l'image sort avec le flou standard de KWin, et les mises à jour continuent.
set -uo pipefail

GLASS_REPO=https://github.com/4v3ngR/kwin-effects-glass.git
GLASS_REV=a589608d0
DARKLY_REPO=https://github.com/Bali10050/Darkly.git
DARKLY_REV=v0.5.49

mkdir -p /out /tmp/src
cp /ctx/repos/tippos-build.repo /etc/yum.repos.d/
KWIN=$(rpm -q --qf '%{VERSION}' kwin)
PLASMA=$(rpm -q --qf '%{VERSION}' plasma-workspace)
DNF="dnf5 -y --setopt=install_weak_deps=False --setopt=keepcache=False"

alerte() { echo "::warning title=TippOS::$*"; echo "!! $*" >> /out/alertes.txt; }

# Outils et en-têtes. Les mises à jour faites ici ne touchent que l'étape de compilation, pas l'image finale.
$DNF install git cmake ninja-build gcc-c++ extra-cmake-modules gettext \
  qt6-qtbase-devel qt6-qtbase-private-devel qt6-qtdeclarative-devel qt6-qttools-devel \
  kf6-{kconfig,kconfigwidgets,kcoreaddons,kcmutils,kcolorscheme,kguiaddons,ki18n,kiconthemes,kwindowsystem,frameworkintegration,kirigami,kio,kglobalaccel,knotifications,kcrash,kservice,kpackage,kdbusaddons,kirigami-addons}-devel \
  plasma-workspace-devel plasma-activities-devel plasma-activities-stats-devel libksysguard-devel kf6-{kxmlgui,kwidgetsaddons,ksvg,kitemmodels,kidletime,knotifyconfig,kbookmarks,kparts,ktextwidgets}-devel pam-devel kdecoration-devel kwayland-devel wayland-devel libepoxy-devel libdrm-devel vulkan-headers libplasma-devel \
  || alerte "Installation des outils de compilation incomplète"

# kwin-devel doit avoir la même version que le KWin de l'image (l'effet est refusé sinon).
$DNF install "kwin-devel-$KWIN" || $DNF install --allowerasing "kwin-devel-$KWIN*" || {
  echo "kwin-devel $KWIN absent des dépôts : récupération dans les archives Fedora (koji)"
  R=$(rpm -q --qf '%{RELEASE}' kwin)
  for r in "$R" 1.fc45 2.fc45 3.fc45; do
    u="https://kojipkgs.fedoraproject.org/packages/kwin/$KWIN/$r/x86_64/kwin-devel-$KWIN-$r.x86_64.rpm"
    curl -fsSL -o /tmp/kwin-devel.rpm "$u" && rpm -i --nodeps /tmp/kwin-devel.rpm && break
  done
}
DEVEL=$(rpm -q --qf '%{VERSION}' kwin-devel)
[ "$DEVEL" = "$KWIN" ] || alerte "kwin-devel ($DEVEL) différent de KWin ($KWIN) : effet verre non compilé"

compiler() { # nom dépôt révision options…
  local nom=$1 repo=$2 rev=$3; shift 3
  ( set -e
    git clone -q "$repo" "/tmp/src/$nom"; cd "/tmp/src/$nom"; git checkout -q "$rev"
    [ "$nom" = darkly ] && { python3 /ctx/boutons-fenetre.py "$PWD" || alerte "Boutons de fenêtre non modifiés"; }
    cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr -DBUILD_TESTING=OFF "$@"
    cmake --build build -j"$(nproc)"
    DESTDIR="/out/$nom" cmake --install build --strip
  ) && echo "== $nom compilé" || { rm -rf "/out/$nom"; alerte "$nom n'a pas compilé (KWin $KWIN, Plasma $PLASMA)"; }
}
[ "$DEVEL" = "$KWIN" ] && compiler glass "$GLASS_REPO" "$GLASS_REV" -DGLASS_X11=OFF
compiler darkly "$DARKLY_REPO" "$DARKLY_REV" -DBUILD_QT5=OFF -DBUILD_QT6=ON

# Dock : barre d'icônes de KDE (même version que Plasma) + loupe, rebond et enfoncement
( set -e; mkdir -p /tmp/src/dock; V=$(rpm -q --qf '%{VERSION}' plasma-desktop)
  curl -fsSL "https://github.com/KDE/plasma-desktop/archive/refs/tags/v$V.tar.gz" | tar xz -C /tmp/src/dock --strip-components=1
  python3 /ctx/dock.py /tmp/src/dock "$V"; cd /tmp/src/dock
  cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr -DBUILD_TESTING=OFF; cmake --build build -j"$(nproc)"
  DESTDIR=/out/dock cmake --install build --strip; find /out/dock -type f
) && echo "== dock compilé" || { rm -rf /out/dock; alerte "Dock animé non compilé (Plasma $PLASMA) : barre d'icônes d'origine"; }

# Icônes Colloid (GPL-3), sans le logo Apple
( set -e; git clone -q https://github.com/vinceliuice/Colloid-icon-theme.git /tmp/src/colloid; cd /tmp/src/colloid; git checkout -q ceac6608
  mkdir -p /out/icones/usr/share/icons; ./install.sh -p -d /out/icones/usr/share/icons -s default -t default >/dev/null ) || alerte "Icônes Colloid absentes"

# PIN de connexion (module PAM). S'il ne compile pas, l'image ne doit pas sortir avec une connexion à moitié branchée : build.sh vérifie sa présence.
mkdir -p /out/connexion/usr/lib64/security && gcc -O2 -Wall -Wextra -Werror -D_FORTIFY_SOURCE=3 -fstack-protector-strong -fPIC -shared -s -Wl,-z,relro,-z,now -o /out/connexion/usr/lib64/security/pam_tippos_pin.so /ctx/connexion/pam_tippos_pin.c -lpam \
  || { rm -rf /out/connexion; alerte "PIN de connexion non compilé"; }

# Assistant de bienvenue TippOS
( set -e; cmake -S /ctx/bienvenue -B /tmp/src/bienvenue -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr; cmake --build /tmp/src/bienvenue
  DESTDIR=/out/bienvenue cmake --install /tmp/src/bienvenue --strip ) || { echo "::error::L'assistant de bienvenue ne compile pas"; exit 1; }
find /out -maxdepth 2
exit 0
