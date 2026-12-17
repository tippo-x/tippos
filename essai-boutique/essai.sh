#!/bin/bash
# TEMPORAIRE : dans l'image, pose la boutique et le terminal de la branche, ouvre un vrai bureau et photographie.
set -uo pipefail; cd /depot
{ dnf5 -y install gcc wayland-devel plasma-wayland-protocols wayland-protocols-devel gdb; X=$(find /usr/share/plasma-wayland-protocols -name fake-input.xml | head -1); cd /tmp; wayland-scanner client-header "$X" fi.h; wayland-scanner private-code "$X" fi.c; gcc -I/tmp -o /usr/bin/souris /depot/essai-boutique/souris.c fi.c -lwayland-client -lm; } > /captures/prep.log 2>&1 || tail -5 /captures/prep.log
cd /depot; { strings -n 8 /usr/lib64/libkonsoleprivate.so* /usr/bin/konsole | grep -iE 'colorscheme|dark|light|stylesheet|Toolbar|windowtitle' | sort -u; strings /usr/lib64/libgtk-4.so.1 | grep -iE 'backdrop-filter|background-effect|kde_blur|blur_manager' | sort -u; flatpak remotes
  echo == profils; strings -n 5 /usr/lib64/libkonsole*.so* | grep -E '^[A-Za-z]*(Profile|Theme)[A-Za-z]*$|Desktop Entry' | sort -u; strings -e l -n 5 /usr/lib64/libkonsole*.so* | grep -iE 'profile|toolbar|Desktop Entry|State' | sort -u | head -60
  echo == barre; strings -n 4 /usr/lib64/libKF6XmlGui.so.6 | grep -iE '^(hidden|state|MenuBar|StatusBar|ToolBars|noMerge|iconSize)' | sort -u; strings -e l -n 4 /usr/lib64/libKF6XmlGui.so.6 | grep -iE 'hidden|^state|toolbar|kxmlgui' | sort -u
  python3 -c "
import re,glob
for f in glob.glob('/usr/lib64/libkonsole*.so*')+['/usr/bin/konsole']:
    d=open(f,'rb').read(); print(f,[m.start() for m in re.finditer(b'<gui',d)][:4], [m.start() for m in re.finditer(bytes('konsoleui.rc','utf-16be'),d)][:4])"
  ls /usr/share/kxmlgui5 /usr/share/kxmlgui6; } > /captures/faits.txt 2>&1
useradd -m essai 2>/dev/null; chmod -R a+rw /dev/dri 2>/dev/null; chmod 777 /captures; U=$(id -u essai)
mkdir -p /run/dbus /run/user/$U; systemd-machine-id-setup; dbus-daemon --system --fork; /usr/lib/polkit-1/polkitd --no-debug >/dev/null 2>&1 &
flatpak remotes --system | grep -q flathub || flatpak remote-add --system --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
NetworkManager >/dev/null 2>&1; sleep 2; chown essai /run/user/$U; chmod 700 /run/user/$U
passe() { runuser -u essai -- env HOME=/home/essai XDG_RUNTIME_DIR=/run/user/$U LANG=$2 LC_ALL=$2 MODE=$1 CLAIR=$3 ECHELLE=${4:-1} timeout 420 dbus-run-session bash /depot/essai-boutique/bureau.sh > /captures/$1.log 2>&1; pkill -u essai; sleep 2; rm -rf /home/essai/.config /home/essai/.local/share/konsole /home/essai/.local/state; }
[ "${AVANT:-non}" = oui ] && passe avant fr_FR.UTF-8 non
cp -rf --no-preserve=mode,ownership system_files/usr/share/{konsole,ublue-os,glib-2.0} /usr/share/; cp -rf --no-preserve=mode,ownership system_files/etc/xdg/konsolerc /etc/xdg/; cp -f system_files/etc/profile.d/tippos-invite.sh /etc/profile.d/
python3 build_files/boutique.py > /captures/boutique.txt 2>&1 || { cat /captures/boutique.txt; exit 1; }
python3 build_files/terminal.py >> /captures/boutique.txt 2>&1; grep -E '<ToolBar|<gui' /usr/share/kxmlgui5/konsole/konsoleui.rc >> /captures/boutique.txt; timeout 400 flatpak update --system --appstream -y >> /captures/boutique.txt 2>&1
cat /captures/boutique.txt; glib-compile-schemas --strict --dry-run /usr/share/glib-2.0/schemas 2>&1 | grep -i tippos
case $PASSE in sombre) passe sombre fr_FR.UTF-8 non ;; clair) passe clair fr_FR.UTF-8 oui ;; japonais) passe japonais ja_JP.UTF-8 non 1.5 ;; anglais) passe anglais en_US.UTF-8 oui ;; esac
ls -la /captures
