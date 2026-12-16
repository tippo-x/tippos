# Avant le bureau : raccourcis Windows et réglages par compte (une fois par version, en quelques millisecondes).
[ -x /usr/libexec/tippos/preparer-session ] && /usr/libexec/tippos/preparer-session >/dev/null 2>&1
[ -e "${XDG_STATE_HOME:-$HOME/.local/state}/tippos/clavier.json" ] && [ -e "${XDG_CONFIG_HOME:-$HOME/.config}/fcitx5/profile" ] || /usr/bin/tippos-clavier preparer >/dev/null 2>&1
