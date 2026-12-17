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
barre.height = 2 * Math.round(gridUnit * 1.55 / 2);
barre.floating = false;
barre.opacity = "translucent";
var menu = barre.addWidget("org.tippos.menu");
menu.globalShortcut = "Meta+X";
barre.addWidget("org.kde.plasma.panelspacer");
barre.addWidget("org.kde.plasma.systemtray");
var controle = barre.addWidget("org.tippos.controle");
controle.globalShortcut = "Meta+A";
var heure = barre.addWidget("org.kde.plasma.digitalclock");
heure.currentConfigGroup = ["Appearance"];
heure.writeConfig("dateDisplayFormat", "BesideTime");
heure.writeConfig("dateFormat", "custom");
heure.writeConfig("customDateFormat", "ddd d MMM");
heure.writeConfig("autoFontAndSize", false);
heure.writeConfig("fontFamily", "Google Sans Flex");
heure.writeConfig("fontWeight", 500);
heure.writeConfig("fontSize", 10);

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
