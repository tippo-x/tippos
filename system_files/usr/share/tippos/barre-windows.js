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
barre.addWidget("org.kde.plasma.systemtray");
var controle = barre.addWidget("org.tippos.controle");
controle.globalShortcut = "Meta+A";
var heure = barre.addWidget("org.kde.plasma.digitalclock");
heure.currentConfigGroup = ["Appearance"];
heure.writeConfig("dateDisplayFormat", "BelowTime");
barre.addWidget("org.kde.plasma.showdesktop");
