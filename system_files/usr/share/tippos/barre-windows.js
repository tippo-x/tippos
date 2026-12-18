// Remplace les panneaux (assistant de bienvenue, page Apparence).
panels().forEach(function (p) { p.remove(); });

// ---- Une seule barre en bas, comme Windows 11 : Démarrer et applis au centre, icônes et heure à droite ----
var barre = new Panel;
barre.location = "bottom";
barre.height = 2 * Math.round(gridUnit * 2.7 / 2);
barre.floating = false;
barre.lengthMode = "fill";
barre.opacity = "translucent";
barre.hiding = "none";
barre.addWidget("org.kde.plasma.panelspacer");
barre.addWidget("org.tippos.launcher");
var applis = barre.addWidget("org.kde.plasma.icontasks");
applis.currentConfigGroup = ["General"];
applis.writeConfig("launchers", ["preferred://filemanager", "preferred://browser", "applications:steam.desktop", "applications:io.github.kolunmi.Bazaar.desktop", "applications:systemsettings.desktop"]);
applis.writeConfig("fill", false);
applis.writeConfig("iconSpacing", 1);
applis.writeConfig("tipposLoupe", false);
applis.writeConfig("middleClickAction", "Close");
applis.writeConfig("maxStripes", 1);
barre.addWidget("org.kde.plasma.panelspacer");
var zone = barre.addWidget("org.kde.plasma.systemtray");          // l'essentiel : réseau, son, saisie ; le reste est dans le centre de contrôle ou sous la flèche
zone.currentConfigGroup = ["General"];
zone.writeConfig("hiddenItems", ["org.kde.plasma.clipboard", "org.kde.plasma.brightness", "org.kde.plasma.bluetooth", "org.kde.plasma.mediacontroller", "org.kde.plasma.keyboardlayout", "org.kde.plasma.keyboardindicator", "org.kde.plasma.manage-inputmethod", "org.kde.kscreen", "org.kde.plasma.weather"]);
zone.writeConfig("shownItems", ["org.kde.plasma.networkmanagement", "org.kde.plasma.volume"]);
zone.writeConfig("iconSpacing", 3);
var controle = barre.addWidget("org.tippos.controle");
controle.globalShortcut = "Meta+Ctrl+Alt+F9";          // Win+A : idem
var heure = barre.addWidget("org.tippos.horloge");
barre.addWidget("org.kde.plasma.showdesktop");
