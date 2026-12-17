cat /boot/grub2/custom.cfg; sed -i 's/set timeout=1; fi/set timeout=0; fi/' /boot/grub2/custom.cfg; grep timeout= /boot/grub2/custom.cfg
