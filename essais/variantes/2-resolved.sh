sed -E '/^Before=/s/ ?sysinit\.target//' /usr/lib/systemd/system/systemd-resolved.service > /etc/systemd/system/systemd-resolved.service
grep -E '^(Before|After|DefaultDep|WantedBy)' /etc/systemd/system/systemd-resolved.service; restorecon -R /etc/systemd/system
