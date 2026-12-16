#!/bin/sh
# « Ranger les fenêtres » : lance KWin sans écran (--virtual) avec le script, ouvre des fenêtres, applique des dispositions
# au clavier (raccourcis globaux) et vérifie les géométries. À lancer dans l'image TippOS, avec un nœud de rendu (/dev/dri/renderD*).
[ -z "$DBUS_SESSION_BUS_ADDRESS" ] && exec dbus-run-session -- sh "$0" "$@"
RACINE=$(cd "$(dirname "$0")/.." && pwd)
SORTIE=${SORTIE:-/tmp/ranger-sortie}; mkdir -p "$SORTIE"
export XDG_RUNTIME_DIR=/tmp/xdg; mkdir -p $XDG_RUNTIME_DIR; chmod 700 $XDG_RUNTIME_DIR
export QT_FORCE_STDERR_LOGGING=1 QT_LOGGING_RULES="kwin_scripting*=true;js*=true;qml*=true" LIBGL_ALWAYS_SOFTWARE=1
cp -r "$RACINE/system_files/usr/share/kwin/scripts/tippos_ranger" /usr/share/kwin/scripts/
mkdir -p /usr/share/kwin/scripts/sonde/contents/ui /root/.config
cat > /usr/share/kwin/scripts/sonde/metadata.json <<'J'
{"KPackageStructure":"KWin/Script","KPlugin":{"Id":"sonde","Name":"sonde","Version":"1"},"X-Plasma-API":"declarativescript","X-Plasma-MainScript":"ui/main.qml"}
J
cat > /usr/share/kwin/scripts/sonde/contents/ui/main.qml <<'Q'
import QtQuick
import org.kde.kwin
Item {
  Timer { interval: 14000; running: true; onTriggered: {
    var sc = Workspace.screens; console.warn("SONDE screens " + sc.length + " " + sc[0].geometry + " area " + Workspace.clientArea(Workspace.MaximizeArea, sc[0], Workspace.currentDesktop));
    try { var tm = Workspace.tilingForScreen(sc[0]); var r = tm.rootTile; var ks=[]; for (var k in r) ks.push(k); console.warn("SONDE TILE " + ks.join(","));
      r.split(1); console.warn("SONDE apres split: " + r.tiles.length + " " + (r.tiles.length>0 ? r.tiles[0].relativeGeometry : ""));
      r.tiles[0].relativeGeometry = Qt.rect(0,0,0.66,1); console.warn("SONDE apres relgeo: " + r.tiles[0].relativeGeometry + " / " + r.tiles[1].relativeGeometry);
    } catch(e) { console.warn("SONDE tile err " + e); }
  } }
}
Q
printf '[Plugins]\ntippos_rangerEnabled=true\nsondeEnabled=true\nglassEnabled=false\n[KDE]\nAnimationDurationFactor=0\n' > /root/.config/kwinrc
printf '[KDE]\nAnimationDurationFactor=0\n' > /root/.config/kdeglobals
KG=$(sed -n 's/^Exec=//p' /usr/share/dbus-1/services/org.kde.kglobalaccel.service | head -1); echo "kglobalacceld: $KG"; cat /usr/share/dbus-1/services/org.kde.kglobalaccel.service | head -5
QT_QPA_PLATFORM=offscreen $KG > /tmp/kga.log 2>&1 &
sleep 2
kwin_wayland --virtual --no-lockscreen --width 1920 --height 1080 --socket essai > /tmp/kwin.log 2>&1 &
sleep 6
export WAYLAND_DISPLAY=essai QT_QPA_PLATFORM=wayland
for i in 1 2 3; do konsole -e /usr/bin/sleep 600 > /tmp/k$i.log 2>&1 & sleep 2; done
sleep 3
inv() { dbus-send --session --dest=org.kde.kglobalaccel --type=method_call /component/kwin org.kde.kglobalaccel.Component.invokeShortcut string:"$1" > /dev/null 2>&1 || echo "invoke $1 echec"; sleep ${2:-1}; }
echo "== scenario 1 : 2/3 + 1/3, puis la 2e fenêtre"
inv TipposRanger 2; spectacle -b -n -f -o "$SORTIE/panneau.png" > /tmp/spectacle.log 2>&1; sleep 1
inv Ranger-2; inv Ranger-Entree 2; inv Ranger-Entree 2
spectacle -b -n -f -o "$SORTIE/apres1.png" >> /tmp/spectacle.log 2>&1; sleep 1
echo "== scenario 2 : quatre quarts, 3 fenêtres, puis Échap"
inv TipposRanger 2; inv Ranger-5; inv Ranger-Entree 2; inv Ranger-Entree 2; inv Ranger-Echap 1
sleep 8
echo "== journal du script"; grep -E "tippos_ranger|SONDE|ReferenceError|TypeError|qml.*(rror|arning)" /tmp/kwin.log | cut -c1-600
echo "== kglobalacceld"; tail -3 /tmp/kga.log
echo "== spectacle"; tail -3 /tmp/spectacle.log; ls -la "$SORTIE"
grep -E "tippos_ranger: geometrie" /tmp/kwin.log | sed 's/.*geometrie //' > /tmp/geo.txt
python3 -I - <<'P'
import re
g=[re.search(r"(\d+),(\d+) (\d+)x(\d+)$",l.strip()).groups() for l in open('/tmp/geo.txt')]
g=[tuple(map(int,x)) for x in g]
def has(r): return r in g
attendu=[(4,4,1272,1072),(1284,4,632,1072),(4,4,952,532),(964,4,952,532),(4,544,952,532)]
manque=[r for r in attendu if not has(r)]
print("géométries vues :", g); print("manquantes :", manque)
raise SystemExit(1 if manque else 0)
P
R=$?; echo "== résultat $R"; exit $R
