#!/bin/bash
# Démarrage rapide : l'écran de connexion et le bureau passent avant tout ce qui n'est pas nécessaire pour les afficher.
#   demarrage.sh [dossier des unités]      (dans l'image : /usr/lib/systemd/system ; pour un essai sur une machine : /etc/systemd/system)
# Mesuré le 2026-12-17 (VM, disque lent) : 150 s de l'allumage au bureau, la connexion n'apparaissait qu'à la 96e seconde, après Internet et un contrôle de santé.
D=${1:-/usr/lib/systemd/system}; S=/usr/lib/systemd/system
# 1. Inutiles pour presque tout le monde, et personne ne les attend : arrêtés (chacun reste installé, et se relance à la main)
INUTILES="lvm2-monitor lvm-devices-import mcelog gssproxy sssd rpc-statd-notify kmsconvt@tty1 systemd-homed systemd-homed-activate uresourced vboxservice vmtoolsd vgauthd incus-workaround systemd-pstore ds-inhibit"
for u in $INUTILES; do systemctl disable "$u.service" 2>/dev/null; done
# Boutons de souris et touches remappés (input-remapper) : son service ne démarre que si quelqu'un l'a déjà réglé.
#    Avant : éteint pour tous, donc les réglages faits dans l'appli étaient perdus à chaque redémarrage.
mkdir -p "$D/input-remapper.service.d"; cat > "$D/input-remapper.service.d/10-tippos.conf" <<'U'
[Unit]
|ConditionPathExistsGlob=/var/home/*/.config/input-remapper-2/config.json
|ConditionPathExistsGlob=/home/*/.config/input-remapper-2/config.json
|ConditionPathExistsGlob=/root/.config/input-remapper-2/config.json
U
# 2. Utiles, mais pas avant le bureau : lancés 25 secondes après le démarrage, sans se bousculer
APRES="tuned.service tuned-ppd.service ModemManager.service smartd.service bootloader-update.service cardwired.service thermald.service intel_lpmd.service lm_sensors.service cups.service cups.path avahi-daemon.service chronyd.service auditd.service firewalld.service tippos-variante.service"
GARDES="firewalld.service auditd.service"          # sécurité : jamais repoussés
# JAMAIS repoussés : bazzite-hardware-setup (règle le matériel puis REDÉMARRE au premier démarrage : il doit le faire avant la connexion) et greenboot (sans lui, retour à l'ancienne version)
redemarre() { local f; for f in $(sed -nE 's/^ExecStart=[-+!@:]*([^ ]+).*/\1/p' "$S/$1" "$S/$1.d/"*.conf 2>/dev/null); do head -c 2 "$f" 2>/dev/null | grep -q '#!' && grep -qE 'systemctl (soft-)?reboot|shutdown -r|^[^#]*\breboot\b' "$f" && return 0; done; grep -q '^RefuseManualStart=yes' "$S/$1"; }
L=""; for u in $APRES; do case " $GARDES " in *" $u "*) continue;; esac; [ -e "$S/$u" ] && redemarre "$u" && { echo "démarrage : $u peut redémarrer le PC, laissé à sa place"; continue; }; [ -e "$S/$u" ] && systemctl is-enabled -q "$u" 2>/dev/null && { systemctl disable "$u" 2>/dev/null; L="$L $u"; }; done
[ -n "$L" ] && echo "$L" > "${LISTE:-/usr/share/tippos/apres-bureau}"
cat > "$D/tippos-apres-bureau.service" <<'U'
[Unit]
Description=TippOS : services utiles mais pas urgents, lancés une fois le bureau affiché
After=graphical.target
[Service]
Type=exec
# Le bureau prévient en créant ce fichier (tippos-bureau-pret.service) ; sans session ouverte, on n'attend pas plus de 3 minutes
ExecStart=/bin/sh -c 'i=0; while [ $i -lt 90 ] && ! ls /run/user/*/tippos-bureau-pret >/dev/null 2>&1; do sleep 2; i=$((i+1)); done; sleep 8; f=/usr/share/tippos/apres-bureau; [ -e /etc/tippos/apres-bureau ] && f=/etc/tippos/apres-bureau; for u in $(cat $f); do systemctl start "$u" || true; sleep 1; done'
Nice=10
IOSchedulingClass=idle
[Install]
WantedBy=graphical.target
U
G=${D%/system}/user; mkdir -p "$G"
cat > "$G/tippos-bureau-pret.service" <<'U'
[Unit]
Description=TippOS : le bureau est affiché
After=plasma-workspace.target plasma-plasmashell.service
[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/bin/touch %t/tippos-bureau-pret
[Install]
WantedBy=plasma-workspace.target
U
# L'écran d'attente reste jusqu'à la fin, même sur un disque lent : avant, systemd l'arrêtait au bout de 40 s et le bureau se construisait sous les yeux
# Parti après 0,45 s de calme au lieu de 1,2 : filmé neuf fois, même à 0,3 s rien n'arrive après coup
mkdir -p "$G/plasma-ksplash.service.d"; printf '[Service]\nTimeoutStartSec=85\nEnvironment=TIPPOS_CALME=3\n' > "$G/plasma-ksplash.service.d/10-tippos.conf"
systemctl disable tippos-apres-bureau.timer 2>/dev/null; rm -f "$D/tippos-apres-bureau.timer"; systemctl enable tippos-apres-bureau.service; systemctl --global enable tippos-bureau-pret.service
# systemd-nsresourced : une question sur un compte inconnu le réveille très tôt, et tout l'attend 6 à 7 s (mesuré). Ne sert qu'aux conteneurs systemd-nspawn sans administrateur.
systemctl disable systemd-nsresourced.socket 2>/dev/null
# 3. La connexion n'attend plus Internet, ni les comptes d'un réseau d'entreprise
sed -E '/^After=/s/ ?(network\.target|remote-fs\.target|nss-user-lookup\.target)//g; /^After=$/d' $S/systemd-user-sessions.service > /tmp/u && install -m644 /tmp/u "$D/systemd-user-sessions.service"
sed -E '/^After=/s/ ?(vmtoolsd\.service|kmsconvt@tty1\.service)//g; s/udevadm settle --timeout=10/udevadm settle --timeout=3/' $S/plasmalogin.service > /tmp/u && install -m644 /tmp/u "$D/plasmalogin.service"
for f in $S/plasmalogin.service.d/*.conf; do [ -e "$f" ] && grep -q '^After=.*vmtoolsd' "$f" && { mkdir -p "$D/plasmalogin.service.d"; sed '/^After=/d' "$f" > "$D/plasmalogin.service.d/$(basename "$f")"; }; done
# Le logo reste affiché jusqu'à ce que le bureau dessine sa première image : Plymouth lâche l'écran sans l'effacer, puis s'arrête une fois KWin en place (system_files/usr/libexec/tippos/logo).
#    Avant : 5 s de noir entre les deux logos (VM).
mkdir -p "$D/plymouth-quit.service.d"; cat > "$D/plymouth-quit.service.d/10-tippos.conf" <<'U'
[Service]
ExecStart=
ExecStart=-/usr/libexec/tippos/logo garder
TimeoutStartSec=20
U
cat > "$D/tippos-logo-fin.service" <<'U'
[Unit]
Description=TippOS : arrête l'écran de démarrage une fois le bureau à l'écran
After=plymouth-quit.service
ConditionPathExists=/usr/bin/plymouth
[Service]
Type=exec
ExecStart=/usr/libexec/tippos/logo finir
TimeoutStartSec=60
[Install]
WantedBy=plasmalogin.service
U
systemctl enable tippos-logo-fin.service
# 4. À l'ouverture de session : programmes que personne ne voit ni n'utilise sur TippOS (menus globaux GTK, notifications « push » d'applis absentes,
#    relais d'icônes de Cinnamon, boutons remappés). KDE Connect (téléphone) sert, mais peut attendre que le bureau soit là.
systemctl --global mask plasma-gmenudbusmenuproxy.service unity-gtk-module.service kunifiedpush-distributor.service uresourced.service
if [ "$D" = "$S" ]; then
  rm -f /etc/xdg/autostart/{xapp-sn-watcher,input-remapper-autoload,org.kde.kunifiedpush-distributor,gmenudbusmenuproxy}.desktop
  # Pilotes Vulkan de puces de téléphones et de cartes ARM : chaque jeu et le bureau les chargeaient tous avant de choisir le bon
  rm -f /usr/share/vulkan/icd.d/{asahi,broadcom,freedreno,gfxstream_vk,panfrost,powervr_mesa}_icd.*.json
fi
# Une minuterie, et surtout pas une attente dans le service : tant qu'un programme de la session « démarre », Plasma ignore la fermeture de session (vu dans les essais)
cat > "$G/tippos-kdeconnect.service" <<'U'
[Unit]
Description=TippOS : KDE Connect (téléphone), lancé une fois le bureau affiché
PartOf=graphical-session.target
After=graphical-session.target
[Service]
Type=exec
ExecStart=/usr/bin/kdeconnectd
Slice=background.slice
U
cat > "$G/tippos-kdeconnect.timer" <<'U'
[Unit]
Description=TippOS : KDE Connect, 20 s après l'ouverture de la session
PartOf=graphical-session.target
# Seulement si un téléphone a déjà été associé ; sinon KDE Connect démarre quand on l'ouvre
ConditionPathExists=%h/.config/kdeconnect/trusted_devices
[Timer]
OnActiveSec=20s
AccuracySec=1s
[Install]
WantedBy=plasma-workspace.target
U
# Remplace le lanceur d'input-remapper retiré plus haut : il réapplique les réglages du compte à l'ouverture, seulement pour qui en a fait
cat > "$G/tippos-input-remapper.service" <<'U'
[Unit]
Description=TippOS : boutons et touches remappés (input-remapper), réappliqués à l'ouverture de la session
ConditionPathExists=%h/.config/input-remapper-2/config.json
After=graphical-session.target
[Service]
Type=oneshot
TimeoutStartSec=30
ExecStart=-/usr/bin/input-remapper-control --command stop-all
ExecStart=/usr/bin/input-remapper-control --command autoload
Slice=background.slice
[Install]
WantedBy=plasma-workspace.target
U
systemctl --global enable tippos-input-remapper.service
[ "$D" = "$S" ] && rm -f /etc/xdg/autostart/org.kde.kdeconnect.daemon.desktop
systemctl --global enable tippos-kdeconnect.timer
# Son icône le réveillait à chaque ouverture : elle n'apparaît plus que s'il tourne déjà
M=/usr/share/plasma/plasmoids/org.kde.kdeconnect/metadata.json
[ "$D" = "$S" ] && [ -f $M ] && python3 -c 'import json, sys; p = sys.argv[1]; d = json.load(open(p, encoding="utf-8")); d["X-Plasma-DBusActivationService"] = "org.kde.kdeconnect"; json.dump(d, open(p, "w", encoding="utf-8"), ensure_ascii=False, indent=4)' $M
rm -f /tmp/u; echo "démarrage : repoussés après le bureau :$L"
