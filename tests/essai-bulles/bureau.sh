#!/bin/bash
# TEMPORAIRE : une session Plasma sans écran, puis les captures.
export XDG_SESSION_TYPE=wayland XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true KDE_SESSION_VERSION=6 DESKTOP_SESSION=plasma XDG_CONFIG_DIRS=/etc/xdg XDG_DATA_DIRS=/usr/local/share:/usr/share
export KWIN_WAYLAND_NO_PERMISSION_CHECKS=1 KWIN_SCREENSHOT_NO_PERMISSION_CHECKS=1 LIBGL_ALWAYS_SOFTWARE=1 QT_FORCE_STDERR_LOGGING=1
mkdir -p ~/.config/fcitx5/conf; printf '[HiddenNotifications]\n0=wayland-diagnose-kde\n1=wayland-diagnose-other\n' > ~/.config/fcitx5/conf/notifications.conf; kwriteconfig6 --file kwalletrc --group Wallet --key Enabled false; C=/captures; M=$MODE
if [ "$M" = clair ]; then
  kwriteconfig6 --file kdeglobals --group KDE --key LookAndFeelPackage org.tippos.light; kwriteconfig6 --file kdeglobals --group Icons --key Theme TippOS-Clair; kwriteconfig6 --file plasmarc --group Theme --key name tippos-clair
fi
kwin_wayland --virtual --width 1920 --height 1080 --scale "$ECHELLE" --no-lockscreen --socket wayland-9 & sleep 5
export WAYLAND_DISPLAY=wayland-9 QT_QPA_PLATFORM=wayland
[ "$M" = clair ] && plasma-apply-colorscheme TippOSLight; [ "$M" = clair ] && plasma-apply-wallpaperimage /usr/share/wallpapers/TippOS/contents/images/*.* >/dev/null 2>&1
dbus-update-activation-environment WAYLAND_DISPLAY QT_QPA_PLATFORM XDG_CURRENT_DESKTOP HOME LANG LC_ALL
(pipewire & sleep 1; wireplumber & pipewire-pulse & sleep 1; pactl load-module module-null-sink sink_name=essai) >/dev/null 2>&1
kbuildsycoca6 >/dev/null 2>&1; kded6 & fcitx5 -d >/dev/null 2>&1; /usr/libexec/org_kde_powerdevil >/dev/null 2>&1 &
plasmashell & sleep 22
photo() { timeout 25 spectacle -b -n -f ${2:-} -o "$C/$M-$1.png" >/dev/null 2>&1; [ -s "$C/$M-$1.png" ] || echo "!! pas de capture $1"; }
osd() { busctl --user call org.kde.plasmashell /org/kde/osdService org.kde.osdService "$@"; }
gdbus call --session -d org.kde.KWin -o /Effects -m org.freedesktop.DBus.Properties.Get org.kde.kwin.Effects loadedEffects
gdbus call --session -d org.kde.KWin -o /KWin -m org.kde.KWin.supportInformation | sed 's/\\n/\n/g' | grep -iE "compositing|opengl|renderer|Scale:" | head
photo bureau
fermer() { for i in $(seq 30); do gdbus call --session -d org.freedesktop.Notifications -o /org/freedesktop/Notifications -m org.freedesktop.Notifications.CloseNotification $i >/dev/null 2>&1; done; sleep 1; }
fermer
N="notify-send -t 0"
$N -a TippOS -i tippos "Mise à jour prête" "La nouvelle version démarrera au prochain redémarrage." & sleep 3; photo notif-simple
souris 1700 80; sleep 1; photo notif-survol -p
souris 900 500
$N -a Discover -i system-software-install -A ouvrir="Redémarrer maintenant" -A tard="Plus tard" "Installation terminée" "Douze applications ont été mises à jour : Blender, Krita, LibreOffice, Firefox, OBS Studio, Steam, VLC, GIMP et d'autres. Redémarre quand tu veux pour profiter de la nouvelle version du système ; rien n'est perdu entre-temps et tes fenêtres se rouvriront." & sleep 3; photo notif-longue
$N -u critical -a "田中さん" -i dolphin "新しいメッセージ" "明日の打ち合わせは午後六時十五分からです。よろしくお願いします。" & sleep 3; photo notif-trois
pkill notify-send; fermer
gdbus call --session -d org.freedesktop.Notifications -o /org/freedesktop/Notifications -m org.freedesktop.Notifications.Notify "Messages" 0 "dolphin" "Camille" "Tu viens ce soir ?" "['inline-reply','Répondre','lu','Marquer comme lu']" "{'x-kde-reply-placeholder-text':<'Répondre à Camille…'>}" 0; sleep 2; photo reponse
[ $M = japonais ] && { spectacle -b -n -f -o $C/japonais-fin.png; kill %%; exit; }
souris 1620 130 clic; sleep 1; photo reponse-champ; souris 900 500
fermer
spectacle_osd() { ( timeout 25 spectacle -b -n -f -d 700 -o "$C/$M-$1.png" >/dev/null 2>&1 ) & P=$!; shift; for k in 1 2 3 4 5 6; do osd "$@"; sleep 1; done; wait $P; }
spectacle_osd volume volumeChanged i 64
spectacle_osd volume-fort volumeChanged ii 124 150
spectacle_osd micro microphoneVolumeChanged i 0
spectacle_osd luminosite brightnessChanged i 60
spectacle_osd luminosite-ecran screenBrightnessChanged issi\(iiii\) 60 DP-1 "Écran principal" 0 0 0 1920 1080
spectacle_osd clavier kbdLayoutChanged s "Français (AZERTY)"
for x in 1560 1590 1620 1655; do souris $x 14; sleep .4; done; souris 1620 16; sleep 2; photo infobulle -p
souris 960 1040; sleep 2; photo infobulle-dock -p; souris 900 420; sleep 1
souris 700 420 droit; sleep 2; photo menu-bureau; souris 300 800 clic; sleep 1
souris 900 14 droit; sleep 2; photo menu-barre; souris 300 800 clic; sleep 1
souris 960 1040 droit; sleep 2; photo menu-dock; souris 300 800 clic; sleep 1
python3 /src/tests/essai-bulles/travail.py & T=$!; sleep 4; photo travail; souris 1700 120; sleep 1; photo travail-survol -p; souris 900 500; kill $T; sleep 2; photo travail-fini
python3 - > /tmp/galerie-$M.qml <<'P'
import glob, os
d = "/usr/share/icons/TippOS/status/scalable"; n = sorted(os.path.basename(f)[:-4] for f in glob.glob(d + "/*.svg") if "symbolic" not in f)
print('import QtQuick\nimport org.kde.kirigami as K\nWindow{visible:true;width:1100;height:760;color:K.Theme.backgroundColor;Flow{anchors.fill:parent;anchors.margins:12;spacing:8;Repeater{model:%s;Column{width:104;spacing:4;Row{spacing:6;K.Icon{source:modelData;width:22;height:22;roundToIconSize:false}K.Icon{source:modelData;width:44;height:44;roundToIconSize:false}}Text{text:modelData;color:K.Theme.textColor;font.pixelSize:9;width:100;elide:Text.ElideMiddle}}}}}' % n)
P
/usr/lib64/qt6/bin/qml /tmp/galerie-$M.qml & G=$!; sleep 5; photo icones; kill $G
busctl --user list | grep -i "fcitx\|StatusNotifier" | cut -c1-90
for s in $(busctl --user list --no-legend | awk '/StatusNotifierItem-/{print $1}'); do busctl --user get-property $s /StatusNotifierItem org.kde.StatusNotifierItem IconName; done
