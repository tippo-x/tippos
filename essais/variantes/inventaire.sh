t() { echo; echo "═══ $* ═══"; }
U() { u=$(id -u testeur); runuser -u testeur -- env XDG_RUNTIME_DIR=/run/user/$u DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$u/bus "$@"; }
t grub.cfg; cat /boot/grub2/grub.cfg; cat /boot/loader/entries/*.conf; cat /proc/cmdline; ls -lR /boot/ostree | grep -v ^d; grub2-editenv list
t initramfs; i=$(ls /usr/lib/modules/*/initramfs.img | head -1); lsinitrd -m $i | tail -n +3 | tr '\n' ' '; echo; lsinitrd $i | awk '{print $5, $9}' | sort -rn | head -40; lsinitrd $i | awk '$9 ~ /^usr/ {split($9,a,"/"); k=a[1]"/"a[2]"/"a[3]"/"a[4]"/"a[5]; s[k]+=$5} END {for (k in s) if (s[k]>1e6) print int(s[k]/1e6) " Mo", k}' | sort -rn | head -40
t dracut.conf; cat /usr/lib/dracut/dracut.conf.d/*.conf /etc/dracut.conf.d/*.conf
t matériel; systemctl cat bazzite-hardware-setup.service; cat $(sed -nE 's/^ExecStart=([^ ]+).*/\1/p' /usr/lib/systemd/system/bazzite-hardware-setup.service)
t plasmalogin; systemctl cat plasmalogin.service systemd-user-sessions.service
t générateurs; ls -l /usr/lib/systemd/system-generators /usr/lib/systemd/user-generators
t activées; systemctl list-unit-files --state=enabled --no-legend | awk '{print $1}' | tr '\n' ' '; ls /usr/lib/systemd/system/{sysinit,basic,multi-user,graphical}.target.wants
t session; ls /etc/xdg/autostart; U systemctl --user list-units --type=service --no-legend --all | awk '{print $1,$3,$4}' ; U systemctl --user list-unit-files --state=enabled --no-legend | awk '{print $1}' | tr '\n' ' '
t kded; U busctl --user call org.kde.kded6 /kded org.kde.kded6 loadedModules; grep -l '"X-KDE-Kded-autoload": true' -r /usr/lib64/qt6/plugins/kf6/kded 2>/dev/null
t processus; ps -eo pid,user:12,etimes,cputimes,rss,args --sort=-cputimes | cut -c1-150 | head -50
t journal; journalctl -b --no-pager -o short-monotonic | cut -c1-230 | awk -F'[][]' '$2+0 < 45' | head -2500
