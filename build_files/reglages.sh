#!/bin/bash
# Réglages TippOS : l'appli de KDE (même version que Plasma) et sa page d'accueil, rangées et redessinées par reglages.py.
# Appelé par composants.sh. Résultat dans /out/reglages ; si quelque chose échoue, l'image garde l'appli d'origine.
set -euo pipefail
ICI=$(dirname "$(realpath "$0")"); V=$(rpm -q --qf '%{VERSION}' plasma-workspace); S=/tmp/src/reglages
# Seul en-tête que composants.sh n'installe pas (la page d'accueil en a besoin), à la version de Qt de l'image
rpm -q qt6-qtshadertools-devel >/dev/null || { Q=$(rpm -q --qf '%{VERSION}' qt6-qtbase); I="${DNF:-dnf5 -y --setopt=install_weak_deps=False} install"; $I "qt6-qtshadertools-devel-$Q*" || $I qt6-qtshadertools-devel; }
mkdir -p $S/{appli,accueil}
curl -fsSL "https://github.com/KDE/systemsettings/archive/refs/tags/v$V.tar.gz" | tar xz -C $S/appli --strip-components=1
curl -fsSL "https://github.com/KDE/plasma-desktop/archive/refs/tags/v$V.tar.gz" | tar xz -C $S/accueil --strip-components=3 --wildcards '*/kcms/landingpage'
python3 "$ICI/reglages.py" $S/appli $S/accueil "$V"
# Ouverture rapide (modules chargés après l'ouverture, catégories lues une fois) : si KDE a changé les passages visés, avertissement et Réglages sans l'accélération
python3 "$ICI/reglages/vite.py" $S/appli || echo "::warning::Réglages : vite.py a échoué, ouverture non accélérée"
for p in appli accueil; do
  cmake -S $S/$p -B $S/$p/build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr -DBUILD_TESTING=OFF
  cmake --build $S/$p/build -j"$(nproc)"
  DESTDIR=$S/sortie cmake --install $S/$p/build --strip
done
# Tout ou rien : l'appli et la page d'accueil vont ensemble
[ -x $S/sortie/usr/bin/systemsettings ]; [ -n "$(find $S/sortie -name kcm_landingpage.so)" ]; [ -f $S/sortie/usr/share/systemsettings/categories/settings-tippos-avance.desktop ]
rm -r $S/sortie/usr/share/{applications,kglobalaccel,metainfo}     # ceux de l'image, déjà au nom de TippOS
# Aperçu du thème sombre : le fond d'écran sombre réduit à 400 px (13 Ko) à la place du JPEG 4K décodé à chaque ouverture ; à refaire si ce fond change
install -Dm644 "$ICI/reglages/vite/apercu-sombre.jpg" $S/sortie/usr/share/tippos/reglages/apercu-sombre.jpg
mkdir -p /out/reglages; cp -a $S/sortie/. /out/reglages/; find /out/reglages -type f | grep -v categories
echo "== réglages compilés"
