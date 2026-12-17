#!/bin/bash
# Temporaire : premier affichage des applis fournies, avant et après les réglages de ce lot.
exec > /captures/journal.txt 2>&1
D=/depot/essai-applis-kde; . $D/cas.sh
mkdir -p /var/home /var/lib/dbus /run/dbus /var/tmp /var/roothome; useradd -M -u 1000 tippo; systemd-machine-id-setup; dbus-uuidgen --ensure; dbus-daemon --system --fork
chmod 666 /dev/dri/* ; ls -l /dev/dri
# --- Inventaire
{ rpm -q gwenview okular kcalc haruna ark kwrite kate plasma-systemmonitor libksysguard kf6-ktexteditor kf6-kxmlgui kf6-kconfigwidgets ffmpeg xdotool ydotool
  grep -L '^NoDisplay=true' /usr/share/applications/*.desktop; cat /etc/xdg/mimeapps.list | head -80
  ls /usr/share/kxmlgui5 /etc/xdg /usr/share/config.kcfg /usr/share/kde-settings/kde-profile/default/xdg /usr/share/plasma-systemmonitor; ls -la /usr/lib/tmpfiles.d | grep -i flatpak
  ls /var/lib/flatpak/overrides; which xdotool wtype ydotool kdotool; } > /captures/inventaire.txt 2>&1
cp -r /usr/share/plasma-systemmonitor /usr/share/ksysguard /captures/ 2>/dev/null
flatpak remote-add --if-not-exists --system flathub /etc/flatpak/remotes.d/flathub.flatpakrepo; flatpak config --system --set languages "fr;ja;en"
flatpak install --system -y --noninteractive flathub org.kde.gwenview org.kde.okular org.kde.kcalc org.kde.haruna 2>&1 | tail -5
flatpak list --columns=application,version,branch,runtime >> /captures/inventaire.txt
E='export HOME=/home/tippo USER=tippo XDG_RUNTIME_DIR=/run/user/1000 XDG_CURRENT_DESKTOP=KDE XDG_SESSION_TYPE=wayland KDE_FULL_SESSION=true KDE_SESSION_VERSION=6 LANG=fr_FR.UTF-8 WAYLAND_DISPLAY=wayland-0 KWIN_SCREENSHOT_NO_PERMISSION_CHECKS=1 KWIN_WAYLAND_NO_PERMISSION_CHECKS=1 LIBGL_ALWAYS_SOFTWARE=1 QT_FORCE_STDERR_LOGGING=1 QT_NO_SYNTHESIZED_BOLD=1 QT_QPA_PLATFORM=wayland XDG_MENU_PREFIX=plasma- XDG_CONFIG_DIRS=/home/tippo/.config/kdedefaults:/etc/xdg:/usr/share/kde-settings/kde-profile/default/xdg; cd; [ -f /tmp/bus ] && . /tmp/bus;'
x() { runuser -u tippo -- bash -c "$E $*"; }
session() { # <clair|sombre>
  pkill -9 -u tippo; sleep 1; rm -f /tmp/bus*; mv /var/home/tippo /var/home/ancien.$RANDOM 2>/dev/null; mkdir -p /run/user/1000
  cp -aT /etc/skel /var/home/tippo; mkdir -p /var/home/tippo/{Images,Vidéos,Documents,.config}; python3 -I $D/fichiers.py /var/home/tippo
  [ "$1" = clair ] && x 'mkdir -p ~/.config/kdedefaults; plasma-apply-lookandfeel -a org.tippos.light' # avant KWin : seulement les fichiers
  chown -R tippo:tippo /var/home/tippo /run/user/1000; chmod 700 /run/user/1000
  x 'dbus-daemon --session --fork --print-address=1 > /tmp/bus.a; echo "export DBUS_SESSION_BUS_ADDRESS=\"$(cat /tmp/bus.a)\"" > /tmp/bus'
  (x "unset WAYLAND_DISPLAY QT_QPA_PLATFORM; export QT_LOGGING_RULES=\"kwin_scripting*=true;js*=true\"; exec kwin_wayland --virtual --width 1920 --height 1080 --socket wayland-0 --xwayland" > /captures/kwin.txt 2>&1 &)
  sleep 5; x 'dbus-update-activation-environment --all; kbuildsycoca6 >/dev/null 2>&1'
  [ "$1" = clair ] && x 'plasma-apply-lookandfeel -a org.tippos.light'
  (x "/usr/libexec/kactivitymanagerd & kded6 & exec plasmashell" > /captures/shell.txt 2>&1 &)
  sleep 16
}
photo() { x "timeout 25 spectacle -b -n -f -o /tmp/$1.png" >/dev/null 2>&1; sleep 1; cp /tmp/$1.png /captures/; }
montrer() { # <nom> <attente> <commande>
  (x "exec $3" > /captures/$1.log 2>&1 &); sleep $2; photo $1
  x 'qdbus-qt6 org.kde.KWin /KWin org.kde.KWin.supportInformation' 2>/dev/null | grep -i 'compositing type'
  pkill -u tippo -f "$4"; sleep 2; }
serie() { P=$1
  montrer $P-gwenview 9 "flatpak run org.kde.gwenview ~/Images/lac.png" gwenview
  montrer $P-gwenview-dossier 8 "flatpak run org.kde.gwenview" gwenview
  montrer $P-okular 8 "flatpak run org.kde.okular ~/Documents/guide.pdf" okular
  montrer $P-okular-vide 7 "flatpak run org.kde.okular" okular
  montrer $P-ark 6 "ark ~/Documents/vacances.zip" ark
  montrer $P-ark-vide 5 "ark" ark
  montrer $P-kwrite 6 "kwrite ~/Documents/notes.txt" kwrite
  montrer $P-kwrite-vide 5 "kwrite" kwrite
  montrer $P-kcalc 6 "flatpak run org.kde.kcalc" kcalc
  montrer $P-haruna 9 "flatpak run org.kde.haruna ~/Vidéos/plage.mp4" haruna
  montrer $P-haruna-vide 7 "flatpak run org.kde.haruna" haruna
  montrer $P-taches 10 "plasma-systemmonitor" plasma-systemmonitor
  # Menu du bouton, boîte de réglages : ouverts par D-Bus
  for a in "ark:ark ~/Documents/vacances.zip:hamburger_menu" "kwrite:kwrite ~/Documents/notes.txt:hamburger_menu" "kwrite:kwrite ~/Documents/notes.txt:options_configure" "kcalc:flatpak run org.kde.kcalc:options_configure" "okular:flatpak run org.kde.okular ~/Documents/guide.pdf:hamburger_menu" "gwenview:flatpak run org.kde.gwenview ~/Images/lac.png:hamburger_menu"; do
    IFS=: read -r n c act <<< "$a"; [ "$P" = avant ] && continue; (x "exec $c" > /dev/null 2>&1 &); sleep 8
    x 'for s in $(qdbus-qt6 | grep -oE "org.kde.[a-z.]*('$n')[a-zA-Z0-9.-]*"); do for o in $(qdbus-qt6 $s | grep MainWindow | head -1); do echo "$s $o"; qdbus-qt6 $s $o org.kde.KMainWindow.activateAction '$act'; done; done'
    sleep 2; photo $P-$n-$act; pkill -u tippo -f "$n"; sleep 2; done
  mkdir -p /captures/conf-$P; (cd /var/home/tippo; cp -r --parents .var/app/*/config .config .local/state /captures/conf-$P/ 2>/dev/null)
}
interieur() { for a in gwenview okular kcalc haruna; do echo "===== $a"; x "flatpak run --command=sh org.kde.$a -c 'echo \$XDG_CONFIG_DIRS; echo \$XDG_DATA_DIRS; ls /run/host /run/host/etc/xdg /run/host/usr/share/tippos /etc/xdg /app/etc/xdg 2>&1 | head -70; ls /app/share/kxmlgui5 /app/share/config.kcfg /usr/lib/plugins/styles /usr/lib/*/plugins/styles 2>&1; fc-match sans; fc-match \"Google Sans Flex\"'"; done; }
poser() { cp -r --no-preserve=mode,ownership /depot/system_files/etc/xdg/. /etc/xdg/; cp -r --no-preserve=mode,ownership /depot/system_files/usr/share/. /usr/share/
  mkdir -p /ctx; cp -r /depot/build_files/. /ctx/; bash /ctx/applis-kde.sh; systemd-tmpfiles --create /usr/lib/tmpfiles.d/tippos-applis-kde.conf; }
action() { x 'for s in $(qdbus-qt6 | grep -E "org.kde.[a-z.]*('$1')"); do for o in $(qdbus-qt6 $s 2>/dev/null | grep MainWindow | head -1); do timeout 4 qdbus-qt6 $s $o org.kde.KMainWindow.activateAction '$2'; done; done'; sleep 2; }
fenetres() { echo 'for (const w of workspace.windowList()) if (w.normalWindow||w.dialog) print("FEN", w.resourceClass, "|", w.caption, "| role", w.windowRole, "| tag", w.tag, "| dialog", w.dialog, w.transient, w.modal, "|", w.width, w.height);' > /tmp/f.js; chmod 644 /tmp/f.js
  x 'n=$(qdbus-qt6 org.kde.KWin /Scripting org.kde.kwin.Scripting.loadScript /tmp/f.js f$RANDOM); qdbus-qt6 org.kde.KWin /Scripting/Script$n org.kde.kwin.Script.run'; sleep 1; echo "-- $1"; grep -a FEN /captures/kwin.txt | tail -${2:-2}; }
. $D/suite.sh
