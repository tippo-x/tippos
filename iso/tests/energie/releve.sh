#!/bin/bash
t() { echo; echo "═══ $* ═══"; }
t paquets; rpm -qa | grep -iE 'tuned|power-profiles|thermald|lpmd|gamemode|powerdevil|steamos|cardwired|jupiter|hhd|handheld|scx|ryzen' | sort
t "qui exige tuned"; for p in tuned tuned-ppd ppd-service power-profiles-daemon; do echo "-- $p"; rpm -q --whatrequires $p; rpm -q --whatrecommends $p; rpm -q --whatprovides $p; done
t "fournit / conflits"; rpm -q --provides --conflicts --obsoletes --requires tuned-ppd; echo; rpm -q --requires tuned
t fichiers; rpm -ql tuned tuned-ppd | grep -v -E '__pycache__|/site-packages/|/man/|/doc/|locale'
t "réglages"; for f in /etc/tuned/*.conf /etc/tuned/{active_profile,profile_mode,ppd_base_profile} /etc/tuned/*/* /etc/tuned/profiles/*/*; do [ -f "$f" ] && { echo "--- $f ($(rpm -qf $f 2>&1))"; grep -vE '^\s*(#|$)' "$f"; }; done
t profils; for f in $(find /usr/lib/tuned /etc/tuned /usr/share/tuned -name 'tuned.conf' 2>/dev/null); do case $f in *balanced*|*powersave*|*throughput-performance/*|*latency-perf*|*accelerator*|*desktop/*|*bazzite*|*cpu-part*|*/intel*|*/amd*) echo "--- $f ($(rpm -qf $f 2>&1|head -c80))"; grep -vE '^\s*(#|$)' "$f";; esac; done; ls /usr/lib/tuned /usr/lib/tuned/profiles
t scripts; find /usr/lib/tuned /etc/tuned -name '*.sh' | head -40
t unites; systemctl cat tuned tuned-ppd; systemctl is-enabled tuned tuned-ppd thermald intel_lpmd power-profiles-daemon scx_loader; cat /usr/share/tippos/apres-bureau
t presets; grep -rnE 'tuned|power-prof' /usr/lib/systemd /etc/systemd | head -30
t dbus; cat /usr/share/dbus-1/system.d/*tuned* /usr/share/dbus-1/system.d/*PowerProf* /etc/dbus-1/system.d/*tuned* 2>/dev/null; for f in /usr/share/dbus-1/system-services/*{tuned,Profiles}*; do echo "-- $f"; cat $f; done
t polkit; for f in /usr/share/polkit-1/actions/*{tuned,Profiles}*; do echo "-- $f"; grep -vE 'xml:lang' $f; done; grep -rlE 'tuned|PowerProfiles' /usr/share/polkit-1/rules.d /etc/polkit-1/rules.d
t "qui les nomme"; grep -rIlE 'tuned|PowerProfiles|powerprofilesctl|power-profiles' /usr/bin /usr/sbin /usr/libexec /usr/share/ublue-os /usr/share/plasma /usr/lib/udev /usr/lib/systemd /usr/share/applications /etc/xdg /usr/share/gamescope* /usr/share/tippos /usr/lib/python3*/site-packages/{hhd,adjustor} /usr/share/steam* 2>/dev/null | grep -vE 'site-packages/tuned' | sort -u | head -80
t "binaires qui les nomment"; grep -rlE 'net\.hadess\.PowerProfiles|UPower\.PowerProfiles|com\.redhat\.tuned' /usr/bin /usr/sbin /usr/libexec /usr/lib64 2>/dev/null | head -50
t "extraits ublue"; grep -rInE 'tuned|powerprofilesctl|PowerProfiles' /usr/bin /usr/libexec /usr/share/ublue-os 2>/dev/null | grep -vE '^/usr/(sbin|bin)/tuned|Binary' | cut -c1-240 | head -60
t "sysctl et gouverneur hors tuned"; grep -rnvE '^\s*(#|;|$)' /usr/lib/sysctl.d /etc/sysctl.d | cut -c1-160; grep -rnE 'governor|energy_perf|platform_profile|scheduler|link_power|power_dpm|power/control' /usr/lib/udev/rules.d /etc/udev/rules.d /usr/lib/tmpfiles.d 2>/dev/null | cut -c1-260 | head -40
t "noyau"; K=$(ls /usr/lib/modules | head -1); echo $K; grep -E 'CPU_FREQ_DEFAULT|CPU_FREQ_GOV|AMD_PSTATE|X86_INTEL_PSTATE|SATA_MOBILE|SND_HDA_POWER|PCIEASPM|SCHED_AUTOGROUP' /usr/lib/modules/$K/config; cat /usr/lib/bootc/kargs.d/* 2>/dev/null
t "gamemode"; cat /etc/gamemode.ini /usr/share/gamemode/gamemode.ini 2>/dev/null | grep -vE '^\s*(;|#|$)'
t "ppd dans Fedora"; dnf -q info power-profiles-daemon 2>&1 | head -30; dnf -q repoquery --requires --conflicts --provides power-profiles-daemon 2>&1
cd /s; mkdir -p ppd-rpm; (cd ppd-rpm; dnf -q download power-profiles-daemon 2>&1; rpm -qlvp *.rpm; rpm -qp --scripts *.rpm; rpm2cpio *.rpm | cpio -idm 2>&1; cat usr/lib/systemd/system/power-profiles-daemon.service; cat usr/share/polkit-1/actions/*.policy | grep -v xml:lang)
tar czf /s/tuned-source.tgz /usr/lib/python3*/site-packages/tuned /usr/lib/tuned /etc/tuned /usr/sbin/tuned* --exclude __pycache__ 2>&1 | tail -2
t "échange à blanc"; dnf -y --setopt=tsflags=test swap tuned-ppd power-profiles-daemon 2>&1 | tail -30; dnf --assumeno remove tuned 2>&1 | tail -40
