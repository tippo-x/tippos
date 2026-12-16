.pragma library
var ACTIONS = {
 "magasin": {
  "cmd": [
   "gtk-launch",
   "io.github.kolunmi.Bazaar"
  ]
 },
 "wifi": {
  "cmd": [
   "kcmshell6",
   "kcm_networkmanagement"
  ]
 },
 "japonais": {
  "cmd": [
   "fcitx5-configtool"
  ]
 },
 "exe": {
  "cmd": [
   "flatpak",
   "run",
   "io.github.Faugus.faugus-launcher"
  ],
  "flatpak": "io.github.Faugus.faugus-launcher"
 },
 "texte-ecran": {
  "cmd": [
   "/usr/libexec/tippos/texte-ecran"
  ]
 },
 "filmer": {
  "cmd": [
   "spectacle",
   "-R",
   "region"
  ]
 },
 "capture": {
  "cmd": [
   "spectacle"
  ]
 },
 "versions": {
  "cmd": [
   "tippos-versions"
  ]
 },
 "fond": {
  "cmd": [
   "kcmshell6",
   "kcm_wallpaper"
  ]
 },
 "connexion": {
  "cmd": [
   "tippos-bienvenue",
   "--connexion"
  ]
 },
 "ecrans": {
  "cmd": [
   "kcmshell6",
   "kcm_kscreen"
  ]
 },
 "imprimer": {
  "cmd": [
   "kcmshell6",
   "kcm_printer_manager"
  ]
 },
 "steam": {
  "cmd": [
   "steam"
  ]
 },
 "espace": {
  "cmd": [
   "filelight"
  ]
 },
 "nettoyer": {
  "cmd": [
   "konsole",
   "--hold",
   "-e",
   "ujust",
   "clean-system"
  ]
 },
 "moniteur": {
  "cmd": [
   "plasma-systemmonitor"
  ]
 },
 "terminal": {
  "cmd": [
   "konsole"
  ]
 },
 "dev": {
  "cmd": [
   "konsole",
   "--hold",
   "-e",
   "ujust",
   "distrobox-new"
  ]
 },
 "bluetooth": {
  "cmd": [
   "kcmshell6",
   "kcm_bluetooth"
  ]
 },
 "manette": {
  "cmd": [
   "kcmshell6",
   "kcm_gamecontroller"
  ]
 }
};
