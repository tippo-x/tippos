poser; session sombre
for a in gwenview okular; do x "flatpak run --command=sh org.kde.$a -c 'find /run/host/usr/share/tippos/flatpak -type f; head -c 300 /run/host/usr/share/tippos/flatpak/kxmlgui5/$a/*.rc'"; done
x "flatpak run --env=QT_LOGGING_RULES='kf.xmlgui*=true' org.kde.gwenview ~/Images/lac.png" > /captures/debug-gv.txt 2>&1 & sleep 9; photo x-gv; pkill -u tippo -f gwenview
sed 's/version="71"/version="72"/' -i /usr/share/tippos/flatpak/kxmlgui5/gwenview/gwenviewui.rc
(x "exec flatpak run org.kde.gwenview ~/Images/lac.png" &) ; sleep 8; photo x-gv72; action gwenview hamburger_menu; photo x-gv72-menu; action gwenview options_configure; photo x-gv72-conf; fenetres gwenview; pkill -u tippo -f gwenview; sleep 1
(x "exec kwrite ~/Documents/notes.txt" &) ; sleep 5; photo x-kwrite; action kwrite hamburger_menu; photo x-kwrite-menu; action kwrite options_configure; fenetres kwrite; pkill -u tippo kwrite; sleep 1
(x "exec flatpak run org.kde.kcalc" &) ; sleep 5; action kcalc options_configure; photo x-kcalc-conf; fenetres kcalc; pkill -u tippo -f kcalc; sleep 1
(x "exec ark ~/Documents/vacances.zip" &) ; sleep 5; photo x-ark; action ark hamburger_menu; photo x-ark-menu; action ark options_configure; fenetres ark; pkill -u tippo ark; sleep 1
(x "exec flatpak run org.kde.okular ~/Documents/guide.pdf" &) ; sleep 8; photo x-okular; x 'qdbus-qt6 | grep -i okular'; action okular hamburger_menu; photo x-okular-menu; pkill -u tippo -f okular
x 'strings -a $(readlink -f /var/lib/flatpak/app/org.kde.gwenview/current/active/files/bin/gwenview) | grep -i "kxmlgui\|gwenviewui" | head'; ls /var/lib/flatpak/runtime/org.kde.Platform/x86_64/6.11/active/files/lib/*XmlGui* /var/lib/flatpak/runtime/org.kde.Platform/x86_64/6.11/active/files/lib/x86_64-linux-gnu/*XmlGui*
find /var/home/tippo/.config /var/home/tippo/.var -name "kwin*" -o -name "gwenviewrc" -o -name okularrc | while read f; do echo "== $f"; cat "$f"; done
