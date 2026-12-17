#!/bin/bash
T=$1; E=$2; N=$T$([ "$E" = 1 ] || echo "-$E")
export LANG=fr_FR.UTF-8 LC_ALL=fr_FR.UTF-8 LANGUAGE=fr XDG_RUNTIME_DIR=/run/user/essai LIBGL_ALWAYS_SOFTWARE=1 XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true KDE_SESSION_VERSION=6 XDG_SESSION_TYPE=wayland QT_QPA_PLATFORMTHEME=kde QT_FORCE_STDERR_LOGGING=1 XDG_MENU_PREFIX=plasma- XDG_CONFIG_DIRS=/etc/xdg
set -a; . /usr/lib/environment.d/60-tippos-texte.conf; set +a
rm -f ~/.local/state/dolphinstaterc ~/.local/share/dolphin/dolphinstaterc ~/.config/kdeglobals ~/.config/kwinrc ~/.config/dolphinrc ~/.config/user-dirs.dirs; mkdir -p ~/.config
xdg-user-dirs-update --force >/dev/null 2>&1; rmdir ~/Modèles ~/Public 2>/dev/null; mkdir -p ~/Projets; ls ~
for i in $(seq 60); do mkdir -p ~/Documents/Photos; echo x > ~/Documents/Photos/"Compte rendu $i.txt"; done; printf 'Bonjour,\n\nVoici la lettre promise.\nÀ bientôt.\n' > ~/Documents/lettre.txt
kwriteconfig6 --file kwinrc --group Plugins --key sondeEnabled true
export QT_QPA_PLATFORM=offscreen
if [ "$T" = clair ]; then plasma-apply-colorscheme TippOSLight >/dev/null 2>&1; kwriteconfig6 --file kdeglobals --group Icons --key Theme TippOS-Clair; fi
unset QT_QPA_PLATFORM
kbuildsycoca6 >/dev/null 2>&1
QT_LOGGING_RULES="kwin_scripting*=true;js*=true" kwin_wayland --virtual --no-lockscreen --width $(awk "BEGIN{print int(1920*$E)}") --height $(awk "BEGIN{print int(1080*$E)}") --scale $E --socket essai > /captures/kwin-$N.log 2>&1 &
sleep 7
export WAYLAND_DISPLAY=essai QT_QPA_PLATFORM=wayland
F=$(ls /usr/share/wallpapers/TippOS/contents/images$([ "$T" = sombre ] && echo _dark)/* | head -1)
cat > /tmp/fond-$N.qml <<Q
import QtQuick
import QtQuick.Window
import org.kde.layershell 1.0 as L
Window { visible: true; width: 1920; height: 1080; color: "#101030"
  L.Window.layer: L.Window.LayerBackground; L.Window.exclusionZone: -1
  L.Window.anchors: L.Window.AnchorTop | L.Window.AnchorBottom | L.Window.AnchorLeft | L.Window.AnchorRight
  Image { anchors.fill: parent; source: "file://$F"; fillMode: Image.PreserveAspectCrop; smooth: true } }
Q
qml-qt6 /tmp/fond-$N.qml > /captures/fond-$N.log 2>&1 &
sleep 3
photo() { spectacle -b -n -f -o "/captures/$N-$1.png" > /tmp/spectacle.log 2>&1; sleep 1; }
fin() { pkill -u essai -x dolphin; pkill -u essai -x systemsettings; pkill -u essai -x kwrite; pkill -u essai -x kdialog; sleep 1; }
act() { D=$(dbus-send --session --print-reply --dest=org.freedesktop.DBus / org.freedesktop.DBus.ListNames | grep -o 'org.kde.dolphin-[0-9]*' | tail -1); dbus-send --session --print-reply --dest=$D /dolphin/Dolphin_1 org.kde.KMainWindow.activateAction string:$1 | tail -1; sleep 2; }
dolphin ~/Images > /captures/dolphin-$N.log 2>&1 & sleep 6; act go_up; photo 1-fichiers
systemsettings > /captures/reglages-$N.log 2>&1 & sleep 9; photo 2-reglages; fin
kwrite ~/Documents/lettre.txt > /captures/kwrite-$N.log 2>&1 & sleep 6
kdialog --getsavefilename ~/Documents/lettre.txt > /captures/kdialog-$N.log 2>&1 & sleep 6; photo 3-enregistrer; fin
dolphin ~/Documents/Photos > /captures/dolphin2-$N.log 2>&1 & sleep 6
kdialog --title "Corbeille" --warningyesno "Vider la corbeille ? Ces fichiers ne pourront plus être récupérés." > /dev/null 2>&1 & sleep 4; photo 4-defile; fin
[ "$E" = 1 ] && { dolphin ~/Téléchargements >/dev/null 2>&1 & sleep 5; act toggle_search; photo 5-plein; fin; }
[ "$N" = sombre ] && { qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.loadedEffects 2>/dev/null || dbus-send --session --print-reply --dest=org.kde.KWin /Effects org.freedesktop.DBus.Properties.Get string:org.kde.kwin.Effects string:loadedEffects; } | tr '\n' ' '
grep -h SONDE /captures/kwin-$N.log | cut -c1-260 | head -12
pkill -u essai kwin_wayland; sleep 2; pkill -u essai qml; true
