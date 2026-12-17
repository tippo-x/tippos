var zone = barre.addWidget("org.kde.plasma.systemtray");
zone.currentConfigGroup = ["General"];
// Déjà dans le centre de contrôle (ou inutile tous les jours) : replié, jamais perdu
zone.writeConfig("hiddenItems", ["org.kde.plasma.clipboard", "org.kde.plasma.brightness", "org.kde.plasma.bluetooth", "org.kde.plasma.mediacontroller", "org.kde.plasma.keyboardlayout", "org.kde.plasma.keyboardindicator", "org.kde.plasma.manage-inputmethod", "org.kde.kscreen", "org.kde.plasma.weather"]);
zone.writeConfig("shownItems", ["org.kde.plasma.networkmanagement", "org.kde.plasma.volume"]);
zone.writeConfig("iconSpacing", 3);
