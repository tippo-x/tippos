mkdir -p /etc/systemd/user/plasma-ksplash.service.d; printf '[Service]\nEnvironment=TIPPOS_CALME=4\n' > /etc/systemd/user/plasma-ksplash.service.d/20-essai.conf; restorecon -R /etc/systemd/user
