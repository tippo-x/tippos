#!/bin/bash
# (temporaire) Applis GTK : captures avant et après, en sombre puis en clair SANS fermer les applis
set -uo pipefail
cat /usr/libexec/bazzite-flatpak-manager | head -60 > /captures/bazzite-flatpak.txt
df -h / | tail -1
mkdir -p /run/dbus /var/lib/flatpak /var/lib/dbus; install -d -m 1777 /tmp/.X11-unix; systemctl is-enabled bazzite-flatpak-manager.service; ls /usr/libexec/kf6/kconf_update /usr/lib64/libexec/kf6/kconf_update 2>/dev/null; dbus-uuidgen --ensure; dbus-daemon --system --fork; (/usr/lib/polkit-1/polkitd --no-debug & /usr/libexec/udisks2/udisksd &) > /dev/null 2>&1
useradd -m essai 2>/dev/null; chmod 666 /dev/dri/* /dev/fuse 2>/dev/null; install -d -o essai -m 700 /run/user/essai; chown essai /captures
mkdir -p /usr/share/kwin/scripts/sonde/contents/code
echo '{"KPackageStructure":"KWin/Script","KPlugin":{"Id":"sonde","Name":"sonde","Version":"1"},"X-Plasma-API":"javascript","X-Plasma-MainScript":"code/main.js"}' > /usr/share/kwin/scripts/sonde/metadata.json
cp /depot/essais/gtk/sonde.js /usr/share/kwin/scripts/sonde/contents/code/main.js
passe() { timeout -k 5 420 runuser -u essai -- env -i HOME=/home/essai USER=essai PATH=/usr/bin:/bin dbus-run-session -- bash /depot/essais/gtk/session.sh "$1" > /captures/passe-$1.txt 2>&1 < /dev/null; pkill -9 -u essai; sleep 2; tail -30 /captures/passe-$1.txt; }
flatpak remote-add --if-not-exists --system flathub /etc/flatpak/remotes.d/flathub.flatpakrepo
# Réglages d'abord : l'installation des Flatpak doit prendre toute seule l'extension du thème GTK 3
ls /usr/lib/systemd/user | grep -E 'kded|graphical-session-pre'; command -v qml-qt6 qml6; ls /usr/lib64/qt6/bin | grep -i qml
cp -r /depot/system_files/. /; chmod 755 /usr/libexec/tippos/* /usr/bin/tippos-*
[ -n "${SANS_ACCENT:-}" ] && sed -i '/^AccentColor=/d' /etc/xdg/kdeglobals
bash /depot/build_files/gtk.sh > /captures/gtk-sh.log 2>&1 || { tail -20 /captures/gtk-sh.log; exit 1; }
glib-compile-schemas --strict /usr/share/glib-2.0/schemas
flatpak override --system --filesystem=xdg-config/gtk-4.0:ro --filesystem=xdg-config/gtk-3.0:ro   # déjà fait par bazzite-flatpak-manager au premier démarrage
systemd-analyze --user verify /usr/lib/systemd/user/tippos-gtk.path /usr/lib/systemd/user/tippos-gtk.service 2>&1 | grep -i gtk
flatpak install --system -y --noninteractive flathub org.gnome.Calculator com.github.xournalpp.xournalpp com.google.Chrome > /captures/flatpak.log 2>&1; tail -3 /captures/flatpak.log
flatpak install --system -y --noninteractive --or-update flathub org.gtk.Gtk3theme.adw-gtk3 org.gtk.Gtk3theme.adw-gtk3-dark 2>&1 | tail -3
flatpak list --system --columns=application,branch,runtime; df -h / | tail -1
passe apres
