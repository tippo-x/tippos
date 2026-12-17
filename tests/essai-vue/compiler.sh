#!/bin/bash
# TEMPORAIRE : compile l'effet et deux versions cassées exprès. Résultat dans /sortie.
set -uo pipefail; cd /src; { echo "set -uo pipefail"; sed -n '/^mkdir -p \/out/,/^DEVEL=/p' build_files/composants.sh; } > /tmp/prep.sh
cp -r build_files /ctx; bash /tmp/prep.sh > /tmp/prep.log 2>&1 || { tail -30 /tmp/prep.log; exit 1; }
bash /ctx/vue.sh > /tmp/vue.log 2>&1 || { grep -nE "rror" /tmp/vue.log | head -30; tail -15 /tmp/vue.log; exit 1; }
mkdir -p /sortie/pannes; cp -a /out/vue /sortie/; B=/tmp/src/vue; cp $B/effet/Vue.qml /tmp/Vue.bon; cp $B/effet/Main.qml /tmp/Main.bon; SO=$(find $B/build -name tippos_vue.so | head -1)
casser() { cmake --build $B/build > /tmp/$1.log 2>&1 || { tail -20 /tmp/$1.log; exit 1; }; cp "$SO" /sortie/pannes/$1.so; cp /tmp/Vue.bon $B/effet/Vue.qml; cp /tmp/Main.bon $B/effet/Main.qml; echo "== $1 : $(sha256sum < /sortie/pannes/$1.so | cut -c1-12)"; }
echo "== effet sain : $(sha256sum < "$SO" | cut -c1-12)"
echo 'ceci n est pas du QML {{{' >> $B/effet/Vue.qml; casser panne1                                              # notre vue est illisible
sed -i '0,/^    focus: true$/s//    focus: true\n    required property int valeurJamaisDonnee/' $B/effet/Vue.qml; grep -q valeurJamaisDonnee $B/effet/Vue.qml || exit 1; casser panne2   # elle se charge, mais ne peut pas s'ouvrir
echo 'ceci n est pas du QML {{{' >> $B/effet/Main.qml; casser panne3                                             # la coquille elle-même est illisible
