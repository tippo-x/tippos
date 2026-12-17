#!/bin/bash
# Compile les composants visuels de TippOS contre les versions EXACTES de KWin et Qt de l'image :
#   - Glass   : effet KWin de verre liquide (réfraction, reflets)
#   - Darkly  : style d'application aux panneaux translucides et coins arrondis
# Résultat dans /out, copié ensuite dans l'image. Un composant qui ne compile pas n'arrête pas
# la fabrication : l'image sort avec le flou standard de KWin, et les mises à jour continuent.
set -uo pipefail
# Téléchargements : une coupure du réseau ne doit pas faire rater toute l'image
export CURL_HOME=/tmp/curl; mkdir -p $CURL_HOME; printf -- '--retry 6\n--retry-delay 5\n--retry-all-errors\n--connect-timeout 30\n' > $CURL_HOME/.curlrc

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

# Outils : leur version importe peu.
$DNF install git cmake ninja-build gcc gcc-c++ extra-cmake-modules gettext pam-devel plasma-wayland-protocols-devel wayland-protocols-devel vulkan-headers libepoxy-devel libdrm-devel wayland-devel \
  || { echo "::error::Outils de compilation introuvables"; exit 1; }

# En-têtes : à la version ET à la révision exactes de l'image. Les dépôts de Fedora avancent plus vite que Bazzite ; compilé contre un Qt ou un
# KWin plus récent, un composant ne se chargerait pas. « updates-archive » garde les versions précédentes ; sinon, archives de Fedora (koji).
QT=$(rpm -q --qf '%{VERSION}' qt6-qtbase); KF=$(rpm -q --qf '%{VERSION}' kf6-kcoreaddons)
revision() { # paquet -devel → version-révision de la bibliothèque présente dans l'image
  local b=${1%-devel}; case $b in qt6-qtbase-private) b=qt6-qtbase ;; esac
  rpm -q --qf '%{VERSION}-%{RELEASE}\n' "$b" 2>/dev/null | head -1 | grep -v 'not installed' || { case $b in kf6-*) echo "$KF-*" ;; qt6-*) echo "$QT-*" ;; *) echo "$PLASMA-*" ;; esac; }
}
ENTETES=(qt6-{qtbase,qtbase-private,qtdeclarative,qttools}-devel
  kf6-{kconfig,kconfigwidgets,kcoreaddons,kcmutils,kcolorscheme,kguiaddons,ki18n,kiconthemes,kwindowsystem,frameworkintegration,kirigami,kio,kglobalaccel,knotifications,kcrash,kservice,kpackage,kdbusaddons,kxmlgui,kwidgetsaddons,ksvg,kitemmodels,kauth,kbookmarks,kcodecs,kcompletion,kitemviews,kjobwidgets,solid,knewstuff,attica,sonnet,ktextwidgets,kirigami-addons}-devel
  {kwin,layer-shell-qt,kwayland,kdecoration,libplasma,plasma-workspace,plasma-activities,plasma-activities-stats,libksysguard}-devel)
VOULUS=(); for p in "${ENTETES[@]}"; do VOULUS+=("$p-$(revision "$p")"); done
$DNF install "${VOULUS[@]}" || $DNF install --skip-unavailable --skip-broken "${VOULUS[@]}" || true
for p in "${ENTETES[@]}"; do                         # ce que les dépôts n'ont plus
  rpm -q "$p" >/dev/null 2>&1 && continue
  vr=$(revision "$p"); v=${vr%%-*}; r=${vr#*-}; [ "$r" = '*' ] && { alerte "$p introuvable"; continue; }
  src=$(rpm -q --qf '%{SOURCERPM}' "$(sed 's/-private-devel$//; s/-devel$//' <<< "$p")" | sed -E 's/-[^-]+-[^-]+$//')
  echo "Archives Fedora : $p $v-$r"; curl -fsSL -o /tmp/p.rpm "https://kojipkgs.fedoraproject.org/packages/$src/$v/$r/x86_64/$p-$v-$r.x86_64.rpm" && rpm -i --nodeps /tmp/p.rpm || alerte "$p $v-$r introuvable"
done
[ "$(rpm -q --qf '%{VERSION}' qt6-qtbase)" = "$QT" ] || alerte "Qt a changé pendant la préparation : $QT → $(rpm -q --qf '%{VERSION}' qt6-qtbase)"
DEVEL=$(rpm -q --qf '%{VERSION}' kwin-devel); [ "$DEVEL" = "$KWIN" ] || alerte "kwin-devel ($DEVEL) différent de KWin ($KWIN) : effet verre non compilé"

compiler() { # nom dépôt révision options…
  local nom=$1 repo=$2 rev=$3; shift 3
  ( set -e
    git clone -q "$repo" "/tmp/src/$nom"; cd "/tmp/src/$nom"; git checkout -q "$rev"
    [ "$nom" = darkly ] && { python3 /ctx/boutons-fenetre.py "$PWD" || alerte "Boutons de fenêtre non modifiés"; python3 /ctx/menus.py darkly "$PWD" || alerte "Menus des applis : dessin d'origine"; }
    [ "$nom" = glass ] && { python3 /ctx/verre.py "$PWD" || alerte "Coins du verre non corrigés"; }
    cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr -DBUILD_TESTING=OFF "$@"
    cmake --build build -j"$(nproc)"
    DESTDIR="/out/$nom" cmake --install build --strip
  ); if [ $? = 0 ]; then echo "== $nom compilé"; else rm -rf "/out/$nom"; alerte "$nom n'a pas compilé (KWin $KWIN, Plasma $PLASMA)"; fi      # pas de « && » après la parenthèse : il annule set -e, et une révision introuvable donnait la dernière version du dépôt, sans un mot
}
[ "$DEVEL" = "$KWIN" ] && compiler glass "$GLASS_REPO" "$GLASS_REV" -DGLASS_X11=OFF
compiler darkly "$DARKLY_REPO" "$DARKLY_REV" -DBUILD_QT5=OFF -DBUILD_QT6=ON

# Dock : barre d'icônes de KDE (même version que Plasma) + loupe, rebond et enfoncement
( set -e; mkdir -p /tmp/src/dock; V=$(rpm -q --qf '%{VERSION}' plasma-desktop)
  curl -fsSL "https://github.com/KDE/plasma-desktop/archive/refs/tags/v$V.tar.gz" | tar xz -C /tmp/src/dock --strip-components=1
  python3 /ctx/dock.py /tmp/src/dock "$V"; python3 /ctx/menus.py dock /tmp/src/dock || alerte "Clic droit du Dock : menu d'origine"; python3 /ctx/panneaux.py dock /tmp/src/dock || alerte "Aperçus du Dock : dessin d'origine"; cd /tmp/src/dock
  cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr -DBUILD_TESTING=OFF; cmake --build build -j"$(nproc)"
  DESTDIR=/out/dock cmake --install build --strip; find /out/dock -type f
) ; find /out/dock -name '*taskmanager*.so' 2>/dev/null | grep -q . && echo "== dock compilé" || { rm -rf /out/dock; alerte "Dock animé non compilé (Plasma $PLASMA) : barre d'icônes d'origine"; }

# Écran d'attente : celui de KDE, mais qui reste jusqu'à ce que la barre et le Dock soient prêts (même version que Plasma)
( set -e; mkdir -p /tmp/src/attente; curl -fsSL "https://github.com/KDE/plasma-workspace/archive/refs/tags/v$PLASMA.tar.gz" | tar xz -C /tmp/src/attente --strip-components=3 --wildcards '*/ksplash/ksplashqml'
  python3 /ctx/attente.py /tmp/src/attente; cd /tmp/src/attente
  cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr; cmake --build build
  DESTDIR=/out/attente cmake --install build --strip; find /out/attente -type f
) ; [ -x /out/attente/usr/bin/ksplashqml ] && echo "== écran d'attente compilé" || { rm -rf /out/attente; alerte "Écran d'attente non compilé (Plasma $PLASMA) : celui de KDE"; }

# Notifications et affichage du volume : ceux de KDE (même version que Plasma), avec le dessin TippOS
( set -e; mkdir -p /tmp/src/bulles; curl -fsSL "https://github.com/KDE/plasma-workspace/archive/refs/tags/v$PLASMA.tar.gz" | tar xz -C /tmp/src/bulles --strip-components=1
  python3 /ctx/notifications.py /tmp/src/bulles "$PLASMA"; cd /tmp/src/bulles
  cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr -DBUILD_TESTING=OFF; cmake --build build -j"$(nproc)"
  DESTDIR=/out/bulles cmake --install build --strip; find /out/bulles -type f
) ; [ "$(find /out/bulles -name '*.so' 2>/dev/null | wc -l)" -ge 2 ] && echo "== bulles compilées" || { rm -rf /out/bulles; alerte "Bulles non compilées (Plasma $PLASMA) : affichage d'origine"; }

# Clic droit du bureau, infobulles de la barre, icônes des menus
python3 /ctx/menus.py bureau /out/menus "$PLASMA"; [ $? = 0 ] || { rm -rf /out/menus; alerte "Menus du bureau non compilés (Plasma $PLASMA) : ceux de KDE"; }

# Réseau, son, Bluetooth, batterie, presse-papiers, zone d'icônes repliée
bash /ctx/panneaux.sh "$PLASMA"; [ $? = 0 ] || { rm -rf /out/panneaux; alerte "Panneaux non compilés (Plasma $PLASMA) : ceux de KDE"; }
# Vue d'ensemble (Win+W). Si elle ne se charge pas dans la session, celle de KWin s'ouvre à sa place (prouvé avec trois versions cassées exprès)
bash /ctx/vue.sh; [ $? = 0 ] || { rm -rf /out/vue; alerte "Vue d'ensemble non compilée (KWin $KWIN) : celle de KDE"; }

# Réglages (appli de KDE, rangée et redessinée) et écran de connexion (programme de KDE, notre dessin). En cas d'échec, l'image garde ceux de KDE.
bash /ctx/reglages.sh; [ $? = 0 ] || { rm -rf /out/reglages; alerte "Réglages non compilés (Plasma $PLASMA) : appli d'origine"; }
bash /ctx/verrou.sh; [ $? = 0 ] || { rm -rf /out/verrou; alerte "Écran de connexion non compilé (Plasma $PLASMA) : celui de KDE"; }
# Mot de passe administrateur, autorisations et partage d'écran, capture, « Exécuter »
bash /ctx/dialogues.sh; [ $? = 0 ] || { rm -rf /out/dialogues; alerte "Fenêtres du système non compilées (Plasma $PLASMA) : celles de KDE"; }

# Icônes Colloid (GPL-3), sans le logo Apple
( set -e; git clone -q https://github.com/vinceliuice/Colloid-icon-theme.git /tmp/src/colloid; cd /tmp/src/colloid; git checkout -q ceac6608
  mkdir -p /out/icones/usr/share/icons; ./install.sh -p -d /out/icones/usr/share/icons -s default -t default >/dev/null ); [ $? = 0 ] || { rm -rf /out/icones; alerte "Icônes Colloid absentes"; }
python3 /ctx/icones-lumiere.py /out/icones/usr/share/icons/Colloid || alerte "Icônes d'applis : lumière TippOS non appliquée"

# PIN de connexion (module PAM). S'il ne compile pas, l'image ne doit pas sortir avec une connexion à moitié branchée : build.sh vérifie sa présence.
mkdir -p /out/connexion/usr/lib64/security && gcc -O2 -Wall -Wextra -Werror -D_FORTIFY_SOURCE=3 -fstack-protector-strong -fPIC -shared -s -Wl,-z,relro,-z,now -o /out/connexion/usr/lib64/security/pam_tippos_pin.so /ctx/connexion/pam_tippos_pin.c -lpam \
  || { rm -rf /out/connexion; alerte "PIN de connexion non compilé"; }

# Assistant de bienvenue TippOS
( set -e; cmake -S /ctx/bienvenue -B /tmp/src/bienvenue -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr; cmake --build /tmp/src/bienvenue
  DESTDIR=/out/bienvenue cmake --install /tmp/src/bienvenue --strip ) || { echo "::error::L'assistant de bienvenue ne compile pas"; exit 1; }
# Chaque page doit s'ouvrir : une faute dans l'interface ne se voit pas à la compilation. Tuée par timeout (124) = elle tournait.
for page in "--page 0" "--page 1" "--page 2" "--page 3" "--page 4" "--page 5" "--connexion"; do
  R=0; LANG=C.UTF-8 HOME=/tmp QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software QT_FORCE_STDERR_LOGGING=1 timeout 5 /out/bienvenue/usr/bin/tippos-bienvenue $page > /tmp/page.txt 2>&1 || R=$?
  if [ $R != 124 ] || grep -E '(Syntax|Reference|Type)Error|is not defined|Cannot assign|unavailable' /tmp/page.txt; then echo "::error::L'assistant ne s'ouvre pas ($page, code $R)"; cat /tmp/page.txt; exit 1; fi
done; echo "== assistant : toutes les pages s'ouvrent"
# Applis TippOS (versions, et les autres dossiers de applis/) : un dossier = un programme
( set -e; cmake -S /ctx/applis -B /tmp/src/applis -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr; cmake --build /tmp/src/applis
  DESTDIR=/out/applis cmake --install /tmp/src/applis --strip ) || { echo "::error::Les applis TippOS ne compilent pas"; exit 1; }
for d in /ctx/applis/*/etats.txt; do n=$(basename "$(dirname "$d")")      # chaque état doit s'ouvrir, dans les trois langues ; une image est gardée pour le regarder
  for cas in $(cat "$d"); do for lg in fr_FR ja_JP C; do
    R=0; LC_ALL=$lg.UTF-8 LANG=$lg.UTF-8 HOME=/tmp QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software QT_FORCE_STDERR_LOGGING=1 timeout 12 "/out/applis/usr/bin/tippos-$n" --demo "$cas" --capture "/tmp/appli-$n-$cas-$lg.png" > /tmp/page.txt 2>&1 || R=$?
    if [ $R != 0 ] || [ ! -s "/tmp/appli-$n-$cas-$lg.png" ] || grep -E '(Syntax|Reference|Type)Error|is not defined|Cannot assign|unavailable' /tmp/page.txt; then echo "::error::$n ne s'ouvre pas ($cas, $lg, code $R)"; cat /tmp/page.txt; exit 1; fi
  done; done; echo "== $n : tous les états s'ouvrent"
done; [ -n "${CAPTURES:-}" ] && cp /tmp/appli-*.png "$CAPTURES"/
find /out -maxdepth 2
exit 0
