mkdir -p /usr/share/kwin/scripts/sonde/contents/ui
cat > /usr/share/kwin/scripts/sonde/metadata.json <<'J'
{"KPackageStructure":"KWin/Script","KPlugin":{"Id":"sonde","Name":"sonde","Version":"1"},"X-Plasma-API":"declarativescript","X-Plasma-MainScript":"ui/main.qml"}
J
cat > /usr/share/kwin/scripts/sonde/contents/ui/main.qml <<'Q'
import QtQuick
import org.kde.kwin as KWin
Item {
  Timer { interval: 6000; running: true; onTriggered: {
    console.warn("SONDE workspace keys:");
    var o = KWin.Workspace; var ks=[]; for (var k in o) ks.push(k); console.warn("SONDE WS " + ks.join(","));
    var op = KWin.Options; ks=[]; for (var k in op) ks.push(k); console.warn("SONDE OPT " + ks.join(","));
    var ws = KWin.Workspace.windowList(); console.warn("SONDE n windows " + ws.length);
    if (ws.length>0) { ks=[]; for (var k in ws[0]) ks.push(k); console.warn("SONDE WIN " + ks.join(",")); }
    var sc = KWin.Workspace.screens; console.warn("SONDE screens " + sc.length + " " + sc[0].geometry);
    try { var tm = KWin.Workspace.tilingForScreen(sc[0]); console.warn("SONDE tm " + tm + " root " + tm.rootTile); ks=[]; for (var k in tm.rootTile) ks.push(k); console.warn("SONDE TILE "+ks.join(",")); } catch(e) { console.warn("SONDE tile err " + e); }
    console.warn("SONDE area " + KWin.Workspace.clientArea(KWin.Workspace.MaximizeArea, sc[0], KWin.Workspace.currentDesktop));
  } }
}
Q
mkdir -p /root/.config; printf '[Plugins]\nsondeEnabled=true\n' > /root/.config/kwinrc
export XDG_RUNTIME_DIR=/tmp/xdg; mkdir -p $XDG_RUNTIME_DIR; chmod 700 $XDG_RUNTIME_DIR; export QT_QUICK_BACKEND=software QT_FORCE_STDERR_LOGGING=1 QT_LOGGING_RULES="kwin_scripting*=true;js*=true;qml*=true;default=true"
export LIBGL_ALWAYS_SOFTWARE=1 KWIN_DRM_DEVICES= 
ls -l /dev/dri
kwin_wayland --virtual --no-lockscreen --width 1920 --height 1080 --socket essai > /tmp/kwin.log 2>&1 &
sleep 6
export WAYLAND_DISPLAY=essai QT_QPA_PLATFORM=wayland
for i in 1 2; do konsole -e /usr/bin/sleep 300 >/tmp/k.log 2>&1 & done
sleep 10
grep -E "SONDE|qml|rror|render" /tmp/kwin.log | grep -v XKB | cut -c1-3000 | head -40; tail -6 /tmp/kwin.log | grep -v XKB
