# Invite de TippOS : « ~/Projets main ❯ ». Le dossier, la branche git s'il y en a une, et c'est tout.
# Le nom du PC n'apparaît qu'à distance (ssh) ou dans un conteneur ; la flèche devient rouge après une erreur.
# Pour la tienne : mets ton PS1 dans ~/.bashrc, il passe après. Pour retrouver celle de Fedora : tippos_invite=non avant la ligne /etc/bashrc.
if [ -n "$BASH_VERSION" ] && [ "${tippos_invite:-oui}" = oui ]; then case $- in *i*)
  __tippos_branche() {                                                 # sans lancer git : instantané, même dans un très gros projet
    local d=$PWD t; while [ -n "$d" ]; do
      if [ -f "$d/.git" ]; then read -r t < "$d/.git"; t=${t#gitdir: }; case $t in /*) ;; *) t=$d/$t ;; esac
      elif [ -d "$d/.git" ]; then t=$d/.git; else d=${d%/*}; continue; fi
      read -r t 2>/dev/null < "$t/HEAD" || return
      case $t in 'ref: refs/heads/'*) t=${t#ref: refs/heads/} ;; *) t=${t:0:7} ;; esac
      printf ' %s' "${t//[^[:alnum:]._\/+#@-]/?}"; return
    done; }
  __tippos_fleche() { [ "$1" = 0 ] && printf '\001\e[34m\002' || printf '\001\e[31m\002'; }
  __tippos_c='❯'; [ "$TERM" = linux ] && __tippos_c='>'                # la console sans bureau n'a pas cette flèche
  __tippos_ou=; if [ -n "$SSH_CONNECTION" ]; then __tippos_ou='\[\e[35m\]\u@\h '; elif [ -n "$container" ]; then __tippos_ou='\[\e[35m\]⬢ '; fi
  [ "$EUID" = 0 ] && __tippos_ou="$__tippos_ou"'\[\e[33m\]admin '
  # /home est un raccourci vers /var/home : sans ça, le dossier personnel s'affichait en toutes lettres au lieu de « ~ »
  case $PWD/ in "/var$HOME/"*) cd "${PWD#/var}" 2>/dev/null ;; esac
  PROMPT_DIRTRIM=3
  PS1='\[\e[0m\]'"$__tippos_ou"'\[\e[94m\]\w\[\e[90m\]$(__tippos_e=$?; __tippos_branche; exit $__tippos_e) $(__tippos_fleche $?)'"$__tippos_c"'\[\e[0m\] '
  unset __tippos_c __tippos_ou
;; esac; fi
