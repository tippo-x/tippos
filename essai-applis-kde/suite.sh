poser; session sombre
ouvrir() { (x "exec $1" > /captures/$2.log 2>&1 &); sleep $3; }
fin() { pkill -u tippo -f "$1"; sleep 2; }
ouvrir "flatpak run org.kde.gwenview ~/Images/lac.png" gv 8; photo y-gwenview; action gwenview browse; photo y-gwenview-dossier; action gwenview options_configure 2>/dev/null; photo y-gwenview-conf; fenetres gwenview; fin gwenview
ouvrir "kwrite ~/Documents/notes.txt" kw 5; photo y-kwrite; action kwrite options_configure 2>/dev/null; fenetres kwrite; fin kwrite
ouvrir "flatpak run org.kde.kcalc" kc 5; action kcalc options_configure 2>/dev/null; photo y-kcalc-conf; fenetres kcalc; fin kcalc
ouvrir "ark ~/Documents/vacances.zip" ark 5; photo y-ark; action ark options_configure 2>/dev/null; fenetres ark; fin ark
ouvrir "flatpak run org.kde.okular ~/Documents/guide.pdf" ok 8; photo y-okular; fenetres okular; x 'qdbus-qt6 | grep -iE "okular|gwenview|kcalc"'; fin okular
ouvrir "plasma-systemmonitor --page-name Processus" sm 9; photo y-processus; fin systemmonitor
# Le bouton de menu, cliqué pour de vrai (les mêmes applis par Xwayland, seul moyen de cliquer ici)
A=$(ls /tmp/.X11-unix | sed 's/X/:/' | head -1); XA=$(ls /run/user/1000/xauth* 2>/dev/null | head -1); echo "X : $A $XA"
clic() { x "export DISPLAY=$A XAUTHORITY=$XA; w=\$(xdotool search --onlyvisible --class $1 | tail -1); eval \$(xdotool getwindowgeometry --shell \$w); echo \$WIDTH \$HEIGHT; xdotool mousemove --window \$w \$((WIDTH $2)) $3 click 1"; sleep 2; }
ouvrir "env DISPLAY=$A XAUTHORITY=$XA QT_QPA_PLATFORM=xcb kwrite ~/Documents/notes.txt" kwx 6; clic kwrite "- 18" 18; photo y-kwrite-menu; fin kwrite
ouvrir "env DISPLAY=$A XAUTHORITY=$XA QT_QPA_PLATFORM=xcb ark ~/Documents/vacances.zip" arx 6; clic ark "- 18" 18; photo y-ark-menu; fin ark
ouvrir "env DISPLAY=$A XAUTHORITY=$XA flatpak run --socket=x11 --nosocket=wayland --env=QT_QPA_PLATFORM=xcb org.kde.okular ~/Documents/guide.pdf" okx 9; clic okular "- 18" 18; photo y-okular-menu; fin okular
ouvrir "env DISPLAY=$A XAUTHORITY=$XA flatpak run --socket=x11 --nosocket=wayland --env=QT_QPA_PLATFORM=xcb org.kde.gwenview ~/Images/lac.png" gvx 9; clic gwenview "- 18" 18; photo y-gwenview-menu; fin gwenview
