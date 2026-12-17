#!/bin/bash
# TEMPORAIRE : dans l'image, pose la boutique et le terminal de la branche, ouvre un vrai bureau et photographie.
set -uo pipefail; cd /depot
{ dnf5 -y install gcc wayland-devel plasma-wayland-protocols wayland-protocols-devel; X=$(find /usr/share/plasma-wayland-protocols -name fake-input.xml | head -1); cd /tmp; wayland-scanner client-header "$X" fi.h; wayland-scanner private-code "$X" fi.c; gcc -I/tmp -o /usr/bin/souris /depot/essai-boutique/souris.c fi.c -lwayland-client -lm; } > /captures/prep.log 2>&1 || tail -5 /captures/prep.log
cd /depot; { strings -n 8 /usr/lib64/libkonsoleprivate.so* /usr/bin/konsole | grep -iE 'colorscheme|dark|light|stylesheet|Toolbar|windowtitle' | sort -u; strings /usr/lib64/libgtk-4.so.1 | grep -iE 'backdrop-filter|background-effect|kde_blur|blur_manager' | sort -u; flatpak remotes; } > /captures/faits.txt 2>&1
useradd -m essai 2>/dev/null; chmod -R a+rw /dev/dri 2>/dev/null; chmod 777 /captures; U=$(id -u essai)
mkdir -p /run/dbus /run/user/$U; systemd-machine-id-setup; dbus-daemon --system --fork; /usr/lib/polkit-1/polkitd --no-debug >/dev/null 2>&1 &
flatpak remotes --system | grep -q flathub || flatpak remote-add --system --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
chown essai /run/user/$U; chmod 700 /run/user/$U
passe() { runuser -u essai -- env HOME=/home/essai XDG_RUNTIME_DIR=/run/user/$U LANG=$2 LC_ALL=$2 MODE=$1 CLAIR=$3 ECHELLE=${4:-1} timeout 420 dbus-run-session bash /depot/essai-boutique/bureau.sh > /captures/$1.log 2>&1; pkill -u essai; sleep 2; rm -rf /home/essai/.config /home/essai/.local/share/konsole /home/essai/.local/state; }
[ "${AVANT:-non}" = oui ] && passe avant fr_FR.UTF-8 non
cp -rf --no-preserve=mode,ownership system_files/usr/share/{konsole,ublue-os,glib-2.0} /usr/share/; cp -rf --no-preserve=mode,ownership system_files/etc/xdg/konsolerc /etc/xdg/; cp -f system_files/etc/profile.d/tippos-invite.sh /etc/profile.d/
sed -i 's/^BlurMatching=.*/BlurMatching=true\nWindowClasses=io.github.kolunmi.Bazaar/' /etc/xdg/kwinrc
python3 build_files/boutique.py > /captures/boutique.txt 2>&1 || { cat /captures/boutique.txt; exit 1; }
cat /captures/boutique.txt; glib-compile-schemas --strict --dry-run /usr/share/glib-2.0/schemas 2>&1 | grep -i tippos
passe sombre fr_FR.UTF-8 non; passe clair fr_FR.UTF-8 oui; passe japonais ja_JP.UTF-8 non 1.5; passe anglais en_US.UTF-8 oui
ls -la /captures
