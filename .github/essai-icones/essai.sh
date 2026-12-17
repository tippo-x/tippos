set -u
S=/sortie; mkdir -p $S; export HOME=/tmp/h QT_QPA_PLATFORM=offscreen LANG=C.UTF-8; mkdir -p $HOME
dnf5 -y --setopt=install_weak_deps=False install gcc-c++ cmake ninja-build qt6-qtbase-devel kf6-kiconthemes-devel binutils > /tmp/dnf.txt 2>&1 || tail -20 /tmp/dnf.txt
cmake -S /src/.github/essai-icones -B /tmp/p -G Ninja > /tmp/c.txt 2>&1 && cmake --build /tmp/p 2>&1 | tail -20 || tail -20 /tmp/c.txt
python3 /src/.github/essai-icones/inventaire.py $S
for t in Colloid Colloid-Dark Colloid-Light breeze; do (cd /usr/share/icons/$t && find . -name '*.svg' -printf '%P\t%l\n' | sort > $S/liste-$t.txt); done
cp /usr/share/icons/Colloid/index.theme $S/colloid-index.theme
P=/tmp/p/planche
planches() { for j in applis fichiers; do $P TippOS sombre $S/$j.json $S/$1-sombre-$j 48,22 12; $P TippOS-Clair clair $S/$j.json $S/$1-clair-$j 48,22 12; done
  for j in actions preferences; do $P TippOS sombre $S/$j.json $S/$1-sombre-$j 32,16 15; $P TippOS-Clair clair $S/$j.json $S/$1-clair-$j 32,16 15; done; }
[ "${AVANT:-}" = 1 ] && planches avant
for t in TippOS TippOS-Clair; do rm -rf /usr/share/icons/$t; cp -r /src/system_files/usr/share/icons/$t /usr/share/icons/; done
rm -rf $HOME/.cache; planches apres
[ -f /src/.github/essai-icones/tailles.json ] && for c in "TippOS sombre" "TippOS-Clair clair"; do $P $c /src/.github/essai-icones/tailles.json $S/tailles-${c#* } 64,48,32,24,22,16 8; done
ls $S | wc -l
