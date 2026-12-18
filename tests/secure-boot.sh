#!/bin/bash
# Démarre le noyau d'une image TippOS avec Secure Boot activé (clés Microsoft d'un PC du commerce, aucune clé ajoutée), par le shim et le GRUB de l'image.
# Contre-épreuve : le noyau d'une image témoin (Bazzite) doit être refusé au même endroit.   secure-boot.sh <image> <image témoin> <dossier des journaux>
set -euo pipefail
IMAGE=$1; TEMOIN=$2; S=$3; T=$(mktemp -d); mkdir -p "$S" "$T/p"; trap 'rm -rf "$T"' EXIT
extraire() { # image motif destination
  local c; c=$(podman create "$1" vide); podman cp "$c:$(podman run --rm --entrypoint bash "$1" -c "ls $2 | head -1")" "$3"; podman rm "$c" >/dev/null
}
extraire "$IMAGE" '/usr/lib/efi/shim/*/EFI/fedora/shimx64.efi' "$T/shim"; extraire "$IMAGE" '/usr/lib/efi/shim/*/EFI/fedora/mmx64.efi' "$T/mm"; extraire "$IMAGE" '/usr/lib/efi/grub2/*/EFI/fedora/grubx64.efi' "$T/grub"
extraire "$IMAGE" '/usr/lib/modules/*/vmlinuz' "$T/noyau-tippos"; extraire "$IMAGE" '/usr/lib/modules/*/initramfs.img' "$T/initramfs"; extraire "$TEMOIN" '/usr/lib/modules/*/vmlinuz' "$T/noyau-temoin"
extraire "$IMAGE" '/usr/lib/modules/*/extra/xone/xone_gip.ko.xz' "$T/p/ublue.ko.xz"; xz -d "$T/p/ublue.ko.xz"

# Premier programme lancé par le noyau, à la place du système : dire ce qui a démarré, puis éteindre
cat > "$T/p/essai" <<'FIN'
#!/bin/bash
export PATH=/usr/bin:/usr/sbin; exec </dev/null >/dev/console 2>&1
mount -t proc proc /proc; mount -t sysfs sysfs /sys; mount -t devtmpfs dev /dev; mount -t securityfs securityfs /sys/kernel/security; echo 1 > /proc/sys/kernel/printk
echo "ESSAI noyau $(uname -r)"; dmesg | grep -iE 'secure ?boot|lockdown:'; echo "ESSAI verrouillage $(cat /sys/kernel/security/lockdown)"
for m in nvme btrfs amdgpu i915 xe; do modprobe $m && echo "ESSAI pilote $m chargé" || echo "ESSAI pilote $m ÉCHEC"; done
insmod /ublue.ko; echo "ESSAI pilote signé par Universal Blue : code $?"; dmesg | tail -3
echo "ESSAI fini"; echo o > /proc/sysrq-trigger; sleep 20
FIN
chmod 755 "$T/p/essai"; (cd "$T/p" && find . | cpio -o -H newc --owner=0:0 --quiet) > "$T/essai.img"
cat > "$T/grub.cfg" <<'FIN'
if linux /noyau rdinit=/essai console=ttyS0 loglevel=4; then
  initrd /initramfs /essai.img
  boot
fi
echo 'ESSAI noyau refuse'
sleep 2
halt
FIN

demarrer() { # nom noyau [« non » : PC sans Secure Boot]
  local cles=.ms; [ $# -lt 3 ] || cles=
  local d="$T/$1.img" v="$T/$1.vars"; truncate -s 900M "$d"; mkfs.fat -F 32 "$d" >/dev/null; mmd -i "$d" ::EFI ::EFI/BOOT ::EFI/fedora
  mcopy -i "$d" "$T/shim" ::EFI/BOOT/BOOTX64.EFI; mcopy -i "$d" "$T/grub" ::EFI/BOOT/grubx64.efi; mcopy -i "$d" "$T/mm" ::EFI/BOOT/mmx64.efi
  mcopy -i "$d" "$T/grub.cfg" ::EFI/BOOT/grub.cfg; mcopy -i "$d" "$T/grub.cfg" ::EFI/fedora/grub.cfg
  mcopy -i "$d" "$2" ::noyau; mcopy -i "$d" "$T/initramfs" ::initramfs; mcopy -i "$d" "$T/essai.img" ::essai.img
  cp "/usr/share/OVMF/OVMF_VARS_4M$cles.fd" "$v"
  timeout 240 qemu-system-x86_64 -machine q35,smm=on -accel kvm -cpu host -smp 2 -m 4G -display none -no-reboot -nic none -global driver=cfi.pflash01,property=secure,value=on \
    -drive if=pflash,unit=0,format=raw,readonly=on,file="/usr/share/OVMF/OVMF_CODE_4M$cles.fd" -drive if=pflash,unit=1,format=raw,file="$v" \
    -drive file="$d",format=raw,if=virtio -serial file:"$S/$1.txt" || echo "QEMU : code $?"
  sed -i 's/\x1b\[[0-9;?=]*[A-Za-z]//g; s/\r//g' "$S/$1.txt"; echo "──── $1"; grep -vE '^\s*$' "$S/$1.txt" | tail -40
}
verdict() { echo "::error title=Secure Boot::$*"; exit 1; }
dit() { grep -qaiE "$2" "$S/$1.txt"; }
demarrer tippos "$T/noyau-tippos"; demarrer temoin "$T/noyau-temoin"; demarrer eteint "$T/noyau-tippos" non
dit tippos 'secureboot: Secure boot enabled' || verdict "Secure Boot n'était pas actif, ou le noyau de TippOS n'a pas démarré"
dit tippos '^ESSAI fini' || verdict "Le noyau de TippOS n'a pas démarré jusqu'au bout"
! dit tippos 'pilote [a-z0-9]+ ÉCHEC' || verdict "Un pilote de Fedora a été refusé"
! dit tippos 'MOK management' || verdict "L'écran d'enregistrement de clé est apparu"
dit temoin 'bad shim signature' && dit temoin '^ESSAI noyau refuse' && ! dit temoin 'ESSAI verrouillage' || verdict "Le noyau témoin aurait dû être refusé : l'essai ne prouve rien"
dit eteint '^ESSAI fini' && ! dit eteint 'Secure boot enabled' || verdict "L'image doit aussi démarrer quand Secure Boot est éteint"
echo "Secure Boot : le noyau de TippOS démarre sans clé ajoutée, celui du témoin est refusé ; l'image démarre aussi Secure Boot éteint"
