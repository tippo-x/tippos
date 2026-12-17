#!/bin/bash
# Applis GTK : thème GTK 3 proche de libadwaita, aux couleurs de TippOS. À lancer avant « glib-compile-schemas » (build.sh, partie 6).
set -euxo pipefail
rpm -q adw-gtk3-theme || dnf5 -y --setopt=install_weak_deps=False install adw-gtk3-theme
# La palette est écrite dans le thème, pas dans le compte : une appli ouverte change de mode sans mélanger les deux.
couleurs() { # fichier fenêtre texte contenu colonne carte bulle erreur
  cat >> "$1" <<C

/* TippOS */
@define-color theme_button_decoration_focus_breeze #4f7cff;
@define-color accent_bg_color @theme_button_decoration_focus_breeze;
@define-color window_bg_color $2;
@define-color window_fg_color $3;
@define-color view_bg_color $4;
@define-color view_fg_color $3;
@define-color headerbar_bg_color $2;
@define-color headerbar_fg_color $3;
@define-color headerbar_backdrop_color $2;
@define-color sidebar_bg_color $5;
@define-color sidebar_fg_color $3;
@define-color sidebar_backdrop_color $5;
@define-color card_bg_color $6;
@define-color card_fg_color $3;
@define-color dialog_bg_color $7;
@define-color dialog_fg_color $3;
@define-color popover_bg_color $7;
@define-color popover_fg_color $3;
@define-color destructive_bg_color $8;
@define-color error_bg_color $8;
C
}
T=/usr/share/themes
for f in $T/adw-gtk3/gtk-3.0/gtk-dark.css $T/adw-gtk3-dark/gtk-3.0/gtk.css $T/adw-gtk3-dark/gtk-3.0/gtk-dark.css; do [ -f "$f" ] && couleurs "$f" '#1c1e26' '#f2f3f7' '#15171d' '#23252e' 'rgba(255,255,255,0.055)' '#262933' '#e5485c'; done
couleurs $T/adw-gtk3/gtk-3.0/gtk.css '#f6f7fb' '#1b1d24' '#ffffff' '#eceef5' '#ffffff' '#ffffff' '#d92d3f'
# Curseur avant que le bureau ait parlé, et pour les vieilles applis X11
printf '[Icon Theme]\nInherits=breeze_cursors\n' > /usr/share/icons/default/index.theme
systemctl --global enable tippos-gtk.path
