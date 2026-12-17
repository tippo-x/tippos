#!/bin/bash
export XDG_SESSION_TYPE=wayland XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true KDE_SESSION_VERSION=6 DESKTOP_SESSION=plasma XDG_CONFIG_DIRS=/etc/xdg XDG_DATA_DIRS=/usr/local/share:/usr/share
export KWIN_WAYLAND_NO_PERMISSION_CHECKS=1 KWIN_SCREENSHOT_NO_PERMISSION_CHECKS=1 LIBGL_ALWAYS_SOFTWARE=1 QT_FORCE_STDERR_LOGGING=1 QT_NO_SYNTHESIZED_BOLD=1
mkdir -p ~/.config; kwriteconfig6 --file kwalletrc --group Wallet --key Enabled false; C=/captures; M=$MODE
if [ "$M" = clair ]; then
  kwriteconfig6 --file kdeglobals --group KDE --key LookAndFeelPackage org.tippos.light; kwriteconfig6 --file kdeglobals --group Icons --key Theme TippOS-Clair; kwriteconfig6 --file plasmarc --group Theme --key name tippos-clair
fi
kwin_wayland --virtual --width 1920 --height 1080 --scale "$ECHELLE" --no-lockscreen --socket wayland-9 2>/dev/null & sleep 5
export WAYLAND_DISPLAY=wayland-9 QT_QPA_PLATFORM=wayland
[ "$M" = clair ] && plasma-apply-colorscheme TippOSLight
dbus-update-activation-environment WAYLAND_DISPLAY QT_QPA_PLATFORM XDG_CURRENT_DESKTOP HOME LANG LC_ALL
kbuildsycoca6 >/dev/null 2>&1; kded6 >/dev/null 2>&1 & plasmashell >/dev/null 2>&1 & sleep 18
photo() { timeout 25 spectacle -b -n ${2:--a} -o "$C/$M-$1.png" >/dev/null 2>&1; [ -s "$C/$M-$1.png" ] || echo "!! pas de capture $1"; }
page() { systemsettings $1 & sleep ${2:-4}; }
# Position de la fenêtre (px logiques) pour y promener la souris
G() { cat > /tmp/g.js <<'J'
const w = workspace.windowList().find(w => w.resourceClass.toString().includes("systemsettings")); print("GEO " + w.x + " " + w.y + " " + w.width + " " + w.height + " " + w.caption + " cadre " + w.clientGeometry.y);
J
:; }
systemsettings & sleep 9; photo accueil; photo accueil-ecran -f
cat > ~/geo.py <<'P'
import subprocess, time, sys
print(subprocess.run(["qdbus-qt6", "org.kde.KWin", "/KWin", "org.kde.KWin.supportInformation"], capture_output=True, text=True).stdout[:0])
P
L=$(python3 -c "print(int(1920/$ECHELLE))"); H=$(python3 -c "print(int(1080/$ECHELLE))"); X0=$(( (L-1000)/2 )); Y0=$(( (H-700)/2 ))
[ $M != japonais ] && { souris $((X0+720)) $((Y0+170)); sleep 1; photo accueil-survol; }
souris $((X0+120)) $((Y0+400)) bas; sleep .3; photo lateral-mouvement; souris $((X0+120)) $((Y0+400)) bas; sleep 2; photo lateral-bas
page kcm_kscreen 5; photo ecran
page kcm_mouse; photo souris
page kcm_networkmanagement 5; photo reseau
page kcm_colors; photo couleurs
page kcm_proxy; photo avance
page kcm_landingpage 3
souris $((X0+120)) $((Y0+75)) clic; sleep 1; souris $((X0+121)) $((Y0+76)) clavier "proxy"; sleep 2; photo recherche
souris $((X0+120)) $((Y0+75)) clavier "******"; souris $((X0+121)) $((Y0+76)) clavier "clavier"; sleep 2; photo recherche-groupe
if [ $M = sombre ]; then for p in kcm_notifications kcm_screenlocker kcm_autostart kcm_about-distro kcm_pulseaudio kcm_keys; do page $p 5; photo page-$p; done; fi
