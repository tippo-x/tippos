import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.private.kicker as Kicker
import org.kde.plasma.private.sessions as Sessions
import org.kde.kirigami as Kirigami
import org.kde.kitemmodels as KItemModels

PlasmoidItem {
    id: racine
    switchWidth: 200; switchHeight: 200
    preferredRepresentation: compactRepresentation
    preloadFullRepresentation: true            // prêt avant le premier clic
    hideOnWindowDeactivate: true
    toolTipMainText: ""; toolTipSubText: ""
    Plasmoid.icon: "tippos-start"

    readonly property alias systeme: systeme
    readonly property alias session: session
    readonly property var favoris: modele.favoritesModel
    property var toutes: null

    readonly property Kicker.RootModel modele: Kicker.RootModel {
        id: modele
        autoPopulate: false
        appletInterface: racine
        appNameFormat: 0
        flat: true
        sorted: true
        showSeparators: false
        showAllApps: true
        showAllAppsCategorized: false
        showTopLevelItems: true
        showRecentApps: false
        showRecentDocs: false
        showPowerSession: false
        showFavoritesPlaceholder: false
        Component.onCompleted: {
            favoritesModel.initForClient("org.tippos.launcher.favoris-" + Plasmoid.id);
            if (!Plasmoid.configuration.favorisInstalles) {
                if (favoritesModel.count < 1)
                    favoritesModel.portOldFavorites(["preferred://browser", "org.kde.dolphin.desktop", "steam.desktop", "io.github.kolunmi.Bazaar.desktop", "systemsettings.desktop", "org.kde.kate.desktop", "org.kde.kcalc.desktop", "org.kde.gwenview.desktop", "org.kde.haruna.desktop", "org.kde.spectacle.desktop", "org.kde.plasma-systemmonitor.desktop", "org.kde.konsole.desktop"]);
                Plasmoid.configuration.favorisInstalles = true;
            }
            refresh();
        }
        onRefreshed: racine.choisirToutes()
        onCountChanged: racine.choisirToutes()
    }
    // La liste plate « toutes les applications » est la rubrique la plus fournie.
    function choisirToutes() {
        let choix = null, n = -1;
        for (let i = 0; i < modele.count; i++) { const m = modele.modelForRow(i); if (m && m !== favoris && m.count > n) { n = m.count; choix = m; } }
        toutes = choix;
        relireEpingles();
    }
    // Le reste des applis : celles qui ne sont pas déjà épinglées juste au-dessus.
    readonly property int roleId: Qt.UserRole + 3
    readonly property int roleAdresse: Qt.UserRole + 10
    property var adresses: ({})
    readonly property alias reste: filtre
    KItemModels.KSortFilterProxyModel {
        id: filtre
        sourceModel: racine.toutes
        filterRowCallback: (ligne, parent) => {
            const m = racine.toutes;
            if (!m) return true;
            const i = m.index(ligne, 0, parent), id = m.data(i, racine.roleId) ?? "", a = String(m.data(i, racine.roleAdresse) ?? "");
            return !(id !== "" && racine.favoris.isFavorite(id)) && !(a !== "" && racine.adresses[a]);
        }
    }
    function relireEpingles() {
        const a = {};
        for (let i = 0; i < favoris.count; i++) { const u = String(favoris.data(favoris.index(i, 0), roleAdresse) ?? ""); if (u !== "") a[u] = true; }
        adresses = a;
        filtre.invalidate();
    }
    Connections { target: racine.favoris; function onCountChanged() { racine.relireEpingles(); } function onFavoritesChanged() { racine.relireEpingles(); } }
    function lancer(source, ligne) {
        if (source === filtre) toutes.trigger(filtre.mapToSource(filtre.index(ligne, 0)).row, "", null);
        else source.trigger(ligne, "", null);
    }
    // Un espace de code (distrobox) se présente avec l'icône de TippOS, pas celle de la distribution qu'il contient.
    function estEspace(description) { return String(description ?? "").startsWith("Terminal entering"); }
    function iconeDe(description, icone) { return estEspace(description) ? Qt.resolvedUrl("../icones/conteneur.svg") : icone; }
    Sessions.SessionManagement { id: session }
    MenuSysteme { id: systeme; ancre: racine.compactRepresentationItem; placement: PlasmaExtras.Menu.TopPosedLeftAlignedPopup }

    compactRepresentation: MouseArea {
        id: bouton
        readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
        Layout.minimumWidth: vertical ? -1 : height
        Layout.maximumWidth: vertical ? -1 : height
        Layout.minimumHeight: vertical ? width : -1
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        property bool etaitOuvert: false
        onPressed: etaitOuvert = racine.expanded
        onClicked: ev => ev.button === Qt.RightButton ? systeme.ouvrir() : racine.expanded = !etaitOuvert
        Rectangle { anchors { fill: parent; margins: 3 } radius: 14; color: Kirigami.Theme.textColor; opacity: racine.expanded ? .13 : 0; Behavior on opacity { NumberAnimation { duration: 100 } } }
        Kirigami.Icon {
            // Même loupe que les applis du Dock (build_files/dock.py)
            readonly property real repos: Math.round(Math.min(parent.width, parent.height) * 1.02)          // même taille que les autres icônes du Dock
            anchors.centerIn: parent
            width: repos * 1.22; height: width
            source: "tippos-start"; roundToIconSize: false
            scale: (bouton.containsMouse ? 1 : 1 / 1.22) * (bouton.pressed ? .88 : 1)
            Behavior on scale { SpringAnimation { spring: 6; damping: .42; mass: .7; epsilon: .002 } }
        }
    }
    fullRepresentation: Plein { id: plein; racine: racineRef }
    readonly property var racineRef: racine
}
