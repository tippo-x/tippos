// TippOS : une barre fine en haut, un dock de verre en bas.
var ecrans = desktops();
for (var i = 0; i < ecrans.length; i++) {
    ecrans[i].wallpaperPlugin = "org.kde.image";
    ecrans[i].currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
    ecrans[i].writeConfig("Image", "file:///usr/share/wallpapers/TippOS/");
    ecrans[i].writeConfig("FillMode", 2);
}

// ---- Barre du haut : menu TippOS, fenêtre active, icônes système, heure ----
var barre = new Panel;
barre.location = "top";
barre.height = 2 * Math.round(gridUnit * 2.125 / 2);
barre.floating = false;
barre.opacity = "translucent";
var menu = barre.addWidget("org.tippos.menu");
menu.globalShortcut = "Meta+Ctrl+Alt+F10";          // Win+X : posé par le script de KWin tippos_ecran_actif (écran de la souris)
barre.addWidget("org.kde.plasma.panelspacer");
var zone = barre.addWidget("org.kde.plasma.systemtray");          // l'essentiel : réseau, son, saisie ; le reste est dans le centre de contrôle ou sous la flèche
zone.currentConfigGroup = ["General"];
zone.writeConfig("hiddenItems", ["org.kde.plasma.clipboard", "org.kde.plasma.brightness", "org.kde.plasma.bluetooth", "org.kde.plasma.mediacontroller", "org.kde.plasma.keyboardlayout", "org.kde.plasma.keyboardindicator", "org.kde.plasma.manage-inputmethod", "org.kde.kscreen", "org.kde.plasma.weather"]);
zone.writeConfig("shownItems", ["org.kde.plasma.networkmanagement", "org.kde.plasma.volume"]);
zone.writeConfig("iconSpacing", 3);
var controle = barre.addWidget("org.tippos.controle");
controle.globalShortcut = "Meta+Ctrl+Alt+F9";          // Win+A : idem
var heure = barre.addWidget("org.tippos.horloge");

// ---- Dock : bouton Démarrer, applis, corbeille ----
var dock = new Panel;
dock.location = "bottom";
dock.alignment = "center";
dock.lengthMode = "fit";
dock.floating = true;
dock.opacity = "translucent";
dock.height = 2 * Math.round(gridUnit * 3.9 / 2);
dock.hiding = "none";
dock.addWidget("org.tippos.launcher");
var applis = dock.addWidget("org.kde.plasma.icontasks");
applis.currentConfigGroup = ["General"];
applis.writeConfig("launchers", [
    "preferred://filemanager",
    "preferred://browser",
    "applications:steam.desktop",
    "applications:io.github.kolunmi.Bazaar.desktop",
    "applications:systemsettings.desktop"
]);
applis.writeConfig("indicateAudioStreams", true);
applis.writeConfig("iconSpacing", 1);
applis.writeConfig("middleClickAction", "Close");
applis.writeConfig("wheelEnabled", "TaskOnly");
applis.writeConfig("maxStripes", 1);
