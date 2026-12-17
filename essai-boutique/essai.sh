#!/bin/bash
# Sonde temporaire : ce que contient vraiment l'image
cd /captures; exec > sonde.txt 2>&1; set -x
rpm -q bazaar konsole libadwaita gtk4 glib2 kwin konsole-part bash starship fish zsh krunner-bazaar spectacle
rpm -ql bazaar | grep -v locale
cat /usr/share/applications/io.github.kolunmi.Bazaar.desktop /usr/share/dbus-1/services/*azaar* /usr/lib/systemd/user/*azaar*
grep -rl -i bazaar /etc /usr/share/ublue-os /usr/lib/systemd /usr/share/glib-2.0/schemas /usr/libexec /usr/share/xdg* /usr/bin 2>/dev/null | head -40
ls -la /usr/bin/bazaar*
which gresource glib-compile-resources glib-compile-schemas blueprint-compiler
mkdir -p bz; for b in /usr/bin/bazaar /usr/bin/bazaar-daemon; do [ -f $b ] && file $b; done
strings -n 6 /usr/bin/bazaar* | grep -iE '\.ya?ml|/etc/|/usr/' | sort -u | head -40
for f in $(gresource list /usr/bin/bazaar-daemon || gresource list /usr/bin/bazaar); do echo $f; done | head -400 > bz/liste.txt
for f in $(grep -vE '\.(png|jpg|webp|svg|json)$' bz/liste.txt); do mkdir -p bz/r$(dirname $f); gresource extract /usr/bin/bazaar-daemon $f > bz/r$f 2>/dev/null || gresource extract /usr/bin/bazaar $f > bz/r$f; done
for d in /etc/bazaar /usr/share/ublue-os/bazaar /run/host/etc/bazaar /etc/ublue-os; do [ -d $d ] && cp -r $d bz/conf$(tr / _ <<< $d); done
cp /usr/share/locale/fr/LC_MESSAGES/bazaar.mo bz/fr.mo; cp /usr/share/locale/ja/LC_MESSAGES/bazaar.mo bz/ja.mo
ls /etc/gtk-4.0 /usr/share/gtk-4.0 /etc/dconf/db /etc/dconf/db/* /usr/share/glib-2.0/schemas/*override*
cat /etc/gtk-4.0/settings.ini /usr/share/gtk-4.0/settings.ini
fc-list :spacing=mono family | sort -u; fc-list | grep -iE 'mono|code' | head -40; fc-match monospace; fc-match sans-serif
ls /etc/profile.d /etc/bashrc* /etc/skel -a; cat /etc/bashrc /etc/profile.d/*prompt* /etc/skel/.bashrc /etc/profile.d/*color*
bash -lic 'echo "PS1=$PS1"; echo "PC=$PROMPT_COMMAND"; alias'
ls /usr/share/konsole /usr/share/kxmlgui5/konsole /usr/share/kxmlgui6/konsole; strings /usr/lib64/libkonsoleprivate.so* | grep -iE '^(TabBar|NewTab|CloseTab|Expand|CloseTabB|ShowTerminalSize|TerminalMargin|TerminalCenter|LineSpacing|Hide|ShowWindowTitle|Remember|CursorShape|Split|SearchTab|TabWidth|Bold|Antialias|UseFont|Blink|Cursor|Highlight|Dim|Invert|Margin|Underline|Word|Icon|Line|Semantic|Error|Vertical|AlternateS|Auto)' | sort -u
cat /usr/share/config.kcfg/konsole.kcfg | head -200
ls /usr/bin/{cage,labwc,kwin_wayland,spectacle,grim,xdotool,wtype,weston,gdbus} 
