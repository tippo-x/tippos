#!/usr/bin/env bash
# Disque qui imite un PC Windows (GPT, ESP, partition réservée, NTFS « Windows », récupération) avec de vraies données.
#   faux-windows.sh <fichier>       à lancer en root ; crée aussi <fichier>.temoin, la copie qui sert de référence
set -euo pipefail
D=$1; M=$(mktemp -d); rm -f "$D"; truncate -s 64G "$D"
sgdisk -n1:0:+100M -t1:EF00 -c1:"EFI system partition" -n2:0:+16M -t2:0C01 -c2:"Microsoft reserved partition" \
  -n3:0:+62G -t3:0700 -c3:"Basic data partition" -n4:0:+700M -t4:2700 "$D" >/dev/null
L=$(losetup -fP --show "$D"); trap 'umount "$M" 2>/dev/null || true; losetup -d "$L"' EXIT; udevadm settle
mkfs.vfat -F32 -n SYSTEM "${L}p1" >/dev/null; mkntfs -Q -q -L Windows "${L}p3"; mkntfs -Q -q -L Recuperation "${L}p4"
mount "${L}p1" "$M"; mkdir -p "$M/EFI/Microsoft/Boot"; head -c 2M /dev/urandom > "$M/EFI/Microsoft/Boot/bootmgfw.efi"; umount "$M"
ntfs-3g "${L}p3" "$M"; mkdir -p "$M/Windows/System32" "$M/Users/Essai/Documents"
echo "Si ce fichier change, l'installateur a touché au mauvais disque." > "$M/Users/Essai/Documents/temoin.txt"
head -c 300M /dev/urandom > "$M/Windows/System32/donnees.bin"; umount "$M"
sync; trap - EXIT; losetup -d "$L"; cp --sparse=always "$D" "$D.temoin"; sgdisk -p "$D" | tail -5
