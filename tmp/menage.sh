#!/bin/bash
# Pour chaque candidat : ce qui partirait avec, et le poids compressé gagné
set -uxo pipefail; S=$(realpath $1); I=ghcr.io/tippo-x/tippos-amd:essai; podman pull -q $I
cat > /tmp/dedans.sh <<'D'
S=/sortie; poids() { rpm -ql "$@" 2>/dev/null | sort -u | while read -r f; do [ -f "$f" ] && [ ! -L "$f" ] && echo "$f"; done | tar -cf - --no-recursion -T - 2>/dev/null | zstd -10 -T0 | wc -c; }
for p in qt6-qtwebengine clang22-libs llvm22-libs rocm-comgr scx-scheds scx-tools cldr-emoji-annotation unicode-ucd webkitgtk6.0 webkit2gtk4.1 libpinyin-data libpinyin anthy-unicode mariadb binutils cpp gdb-headless docbook-style-xsl qemu-user-static-aarch64 stress-ng glow gum fish vim-common buildah toolbox bpftune flite speech-dispatcher hplip uld tesseract-devel qt6-qtpdf vlc-libs intel-opencl intel-igc-libs intel-opencl-clang intel-mediasdk lpcnetfreedv.i686 kf6-kio-doc plasma-desktop-doc git-core-doc gettext adobe-mappings-cmap google-noto-sans-mono-cjk-vf-fonts google-noto-sans-cjk-vf-fonts google-noto-serif-fonts python3-pip sos cockpit-bridge cockpit-system glibc-all-langpacks cups-browsed samba ublue-docs python3-sentry-sdk llvm-libs.i686 lato-fonts adwaita-icon-theme-legacy python3-setuptools perf openssl-devel liblerc-devel glibc-devel nvidia-gpu-firmware; do
  rpm -q $p >/dev/null 2>&1 || { echo "$p : absent"; continue; }
  l=$(dnf5 -C --assumeno remove --no-autoremove $p 2>&1 | awk '/^Removing/{p=1;next} /^Transaction/{p=0} p&&NF>3{print $1"."$2}' | sort -u | tr '\n' ' ')
  echo "$(( $(poids $l) / 1000000 )) Mo $p => $(echo $l | wc -w) : $(echo $l | cut -c1-420)"
done > $S/menage.txt
(cd /usr/share; du -xk --max-depth=2 doc ublue-os wallpapers cups unicode 2>/dev/null | sort -rn | head -40) > $S/autres.txt
fc-match -s "Noto Sans CJK JP:weight=180" file style | head -3 >> $S/autres.txt; fc-match "Noto Sans Mono CJK JP" file >> $S/autres.txt; fc-match "monospace:lang=ja" file family >> $S/autres.txt; fc-match "sans:lang=ja:weight=200" file family >> $S/autres.txt; grep -l WebEngine /usr/lib64/libKF6* /usr/lib64/qt6/plugins/*/* /usr/bin/* 2>/dev/null | head -20 >> $S/autres.txt
systemctl list-unit-files --state=enabled | grep -E "scx|bpftune|cockpit|podman" >> $S/autres.txt; for x in scx_ bpftune glow gum fish qtwebengine; do echo "$x : $(grep -rlI "$x" /usr/libexec /usr/bin /usr/share/ublue-os /usr/lib/systemd 2>/dev/null | head -8 | tr '\n' ' ')"; done >> $S/autres.txt
# image de démarrage : sans nouveau (et ses micrologiciels), sans fips
KV=$(ls /usr/lib/modules); export DRACUT_NO_XATTR=1; mkdir -p "$(realpath -m /root)" /var/tmp
for o in "" "--omit-drivers nouveau" "--omit-drivers nouveau --omit fips"; do for c in "--zstd" "--compress=zstd\ -19\ -T0"; do eval dracut --force --no-hostonly --reproducible $c --kver $KV --add "'ostree fido2'" $o /tmp/i.img >/dev/null 2>&1; echo "initramfs [$o] [$c] $(stat -c %s /tmp/i.img)" >> $S/autres.txt; done; done
grep -rhE "compress|omit|add_" /usr/lib/dracut/dracut.conf.d /etc/dracut.conf* 2>/dev/null | sort -u >> $S/autres.txt
D
podman run --rm -v /tmp/dedans.sh:/d.sh:ro -v $S:/sortie $I bash /d.sh > $S/journal.txt 2>&1; chmod -R a+r $S
