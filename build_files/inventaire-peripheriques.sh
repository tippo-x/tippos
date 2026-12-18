#!/bin/bash
# TEMPORAIRE (enquête périphériques) : ce que l'image contient pour le matériel. Retiré avant la PR.
set -u
K=$(ls /usr/lib/modules | head -1); echo "== noyau $K"; cat /etc/os-release | grep -E '^(NAME|VERSION)='
echo "== paquets"; rpm -qa --qf '%{NAME} %{VERSION} %{SIZE}\n' | sort > /sortie/rpm.txt; wc -l < /sortie/rpm.txt
for p in pipewire wireplumber pipewire-codec-aptx libldac liblc3 libfreeaptx fdk-aac-free pipewire-libs pipewire-alsa pipewire-pulseaudio alsa-ucm alsa-sof-firmware alsa-firmware alsa-utils easyeffects pavucontrol headsetcontrol \
  bluez bluez-obexd bluez-tools bluez-cups bluedevil \
  solaar solaar-udev piper libratbag libratbag-ratbagd openrazer-daemon openrazer-meta polychromatic input-remapper openrgb openrgb-udev-rules ckb-next \
  steam-devices game-devices-udev xone xpadneo xone-firmware oversteer dualsensectl sc-controller \
  libwacom libwacom-data xorg-x11-drv-wacom wacom-kmod opentabletdriver kcm_tablet plasma-desktop iio-sensor-proxy maliit-keyboard plasma-keyboard \
  fprintd fprintd-pam libfprint howdy biopass \
  cups cups-browsed cups-filters ipp-usb sane-airscan sane-backends sane-backends-drivers-scanners hplip gutenprint gutenprint-cups foomatic foomatic-db system-config-printer print-manager skanpage simple-scan epson-inkjet-printer-escpr epson-inkjet-printer-escpr2 \
  kdeconnectd kde-connect gvfs-mtp kio-extras libimobiledevice usbmuxd ifuse android-tools \
  evdi displaylink bolt fwupd thunderbolt-tools ddcutil libddcutil powerdevil kscreen libkscreen colord kwin-wayland \
  switcheroo-control supergfxctl cardwire lact nvidia-gpu-firmware amd-gpu-firmware intel-gpu-firmware linux-firmware linux-firmware-whence realtek-firmware atheros-firmware brcmfmac-firmware mt7xxx-firmware iwlwifi-mvm-firmware iwlwifi-dvm-firmware iwlegacy-firmware libertas-firmware tiwilink-firmware qcom-wwan-firmware nxpwireless-firmware cirrus-audio-firmware intel-audio-firmware intel-vsc-firmware qcom-firmware b43-fwcutter broadcom-wl wl-kmod \
  v4l2loopback v4l-utils libcamera libcamera-ipa pipewire-plugin-libcamera ipu6-camera-bins intel-ipu6-kmod \
  wivrn monado alvr steamvr openxr \
  ModemManager usb_modeswitch gamescope gamemode mangohud vkbasalt coolercontrol liquidctl lm_sensors \
  touchegg kded-gestures libinput libinput-utils; do
  v=$(rpm -q --qf '%{VERSION}' "$p" 2>/dev/null) && echo "OUI $p $v" || echo "non $p"; done
echo "== commandes"; for c in solaar piper ratbagctl openrazer-daemon input-remapper-control input-remapper-service openrgb ckb-next headsetcontrol oversteer dualsensectl ddcutil kscreen-doctor boltctl fwupdmgr switcherooctl supergfxctl lact fprintd-enroll kdeconnectd lpstat scanimage ipp-usb wivrn-server monado-service v4l2-ctl libinput evtest wpctl pw-cli bluetoothctl sc-controller steam gamescope ujust; do command -v $c >/dev/null && echo "OUI $c" || echo "non $c"; done
echo "== modules hors arbre (extra/updates)"; find /usr/lib/modules/$K -path '*extra*' -o -path '*updates*' -name '*.ko*' 2>/dev/null | sed 's|.*/||' | sort | tr '\n' ' '; echo
echo "== modules"; for m in hid_logitech_hidpp hid_logitech_dj hid_razer razerkbd razermouse hid_steelseries hid_corsair hid_multitouch hid_wacom wacom hid_uclogic hid_playstation hid_sony hid_nintendo hid_steam hid_xpadneo xpadneo xone_gip xone-gip xone_dongle xone-dongle xpad hid_tmff2 hid_fanatecff hid_logitech_new hid_lg4ff hid_lg hid_thrustmaster hid_pidff hid_universal_pidff gcadapter_oc evdi udl thunderbolt typec_displayport snd_usb_audio snd_hda_codec_hdmi snd_hda_codec_alc269 snd_sof_pci_intel_tgl snd_soc_avs snd_ps snd_pci_acp6x btusb btintel btrtl btmtk btnxpuart rtw89_8852ce rtw88_8822ce rtl8xxxu mt7921e mt7925e iwlwifi ath11k_pci ath12k brcmfmac wl 8821cu 88x2bu rtl8821cu rtl88x2bu r8152 r8169 r8125 asus_wmi asus_armoury hp_wmi lenovo_wmi_gamezone ideapad_laptop msi_wmi_platform v4l2loopback uvcvideo intel_ipu6_isys ipu_bridge ntsync zenergy ryzen_smu it87 nct6775 nct6683 corsair_cpro nzxt_kraken3 ayaneo_platform oxpec gpd_fan; do
  f=$(modinfo -k "$K" -n "$m" 2>/dev/null) && echo "OUI $m ${f#/usr/lib/modules/$K/}" || echo "non $m"; done
echo "== règles udev"; ls /usr/lib/udev/rules.d /etc/udev/rules.d 2>/dev/null | tr '\n' ' '; echo
echo "== hwdb"; ls /usr/lib/udev/hwdb.d /etc/udev/hwdb.d 2>/dev/null | tr '\n' ' '; echo
echo "== services système (enabled)"; systemctl list-unit-files --no-pager --no-legend --state=enabled 2>/dev/null | awk '{print $1}' | tr '\n' ' '; echo
echo "== services matériel (état)"; for u in bluetooth.service input-remapper.service ratbagd.service openrgb.service cups.service cups.socket cups.path cups-browsed.service avahi-daemon.service avahi-daemon.socket ipp-usb.service fprintd.service iio-sensor-proxy.service bolt.service fwupd.service switcheroo-control.service supergfxd.service cardwired.service lactd.service ds-inhibit.service ModemManager.service coolercontrold.service wivrn.service displaylink-driver.service bazzite-hardware-setup.service hhd.service inputplumber.service steam-powerbuttond.service; do
  echo "$u $(systemctl is-enabled $u 2>&1 | head -1)"; done
echo "== services utilisateur (global)"; systemctl --global list-unit-files --no-pager --no-legend 2>/dev/null | grep -E 'enabled|masked' | awk '{print $1"="$2}' | tr '\n' ' '; echo
echo "== démarrage auto"; ls /etc/xdg/autostart | tr '\n' ' '; echo
echo "== apres-bureau"; cat /usr/share/tippos/apres-bureau 2>/dev/null
echo "== Flatpak préinstallés"; ls /usr/share/flatpak/preinstall.d /etc/flatpak/preinstall.d 2>/dev/null; cat /usr/share/flatpak/preinstall.d/* /etc/flatpak/preinstall.d/* 2>/dev/null | grep -E '^\[Flatpak' | tr '\n' ' '; echo; ls /usr/share/ublue-os/ 2>/dev/null | tr '\n' ' '; echo
echo "== micrologiciels (Mo par dossier)"; du -sm /usr/lib/firmware/* 2>/dev/null | sort -rn | head -40 | tr '\n' ';'; echo; du -sm /usr/lib/firmware | tail -1
echo "== ujust (recettes matériel)"; grep -hoE '^[a-z][a-z0-9-]+' /usr/share/ublue-os/just/*.just 2>/dev/null | sort -u | grep -iE 'audio|bluetooth|controller|xbox|xone|xpadneo|razer|openrazer|logi|solaar|rgb|tablet|wacom|displaylink|evdi|print|scan|vr|wivrn|alvr|fingerprint|fprint|gpu|nvidia|hdr|vrr|webcam|v4l2|input|mouse|keyboard|wheel|steam|hid|gamepad|monitor|ddc|brightness|sunshine|wifi|broadcom' | tr '\n' ' '; echo
echo "== WirePlumber / PipeWire (réglages ajoutés)"; ls /usr/share/wireplumber/wireplumber.conf.d /etc/wireplumber/wireplumber.conf.d /usr/share/pipewire/pipewire.conf.d /etc/pipewire/pipewire.conf.d 2>/dev/null | tr '\n' ' '; echo
ls /usr/lib64/spa-0.2/bluez5/ 2>/dev/null | tr '\n' ' '; echo
echo "== libinput quirks"; ls /usr/share/libinput | wc -l; ls /etc/libinput 2>/dev/null
echo "== KCM (modules de réglage matériel)"; ls /usr/lib64/qt6/plugins/plasma/kcms/systemsettings/ 2>/dev/null | grep -iE 'tablet|touch|mouse|keyboard|bluetooth|kscreen|printer|gamecontroller|joystick|audio|pulse|wacom|camera|kdeconnect|thunderbolt|fingerprint|users|display' | tr '\n' ' '; echo
echo "== fin"
