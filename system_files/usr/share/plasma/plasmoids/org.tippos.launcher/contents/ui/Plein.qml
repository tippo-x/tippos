import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.components as PC3
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami
import org.kde.coreaddons as KCoreAddons
import org.kde.plasma.plasmoid
import "Textes.js" as Textes

FocusScope {
    id: page
    required property var racine
    readonly property int colonnes: 6
    readonly property int cellule: 100
    function tr(cle) { return Textes.t(cle, Qt.locale().name); }

    Layout.preferredWidth: colonnes * cellule + 36
    Layout.preferredHeight: Math.max(460, Math.min(680, colonne.height + 156))
    Layout.minimumWidth: Layout.preferredWidth
    Layout.minimumHeight: 460
    focus: true

    readonly property bool cherche: champ.text.length > 0
    function fermer() { racine.expanded = false; }
    Connections {
        target: page.racine
        function onExpandedChanged() {
            if (page.racine.expanded) { champ.text = ""; defile.contentY = 0; champ.forceActiveFocus(); }
        }
    }

    ColumnLayout {
        anchors { fill: parent; margins: 8 }
        spacing: 12

        // Recherche
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 42
            radius: 21
            color: Qt.alpha(Kirigami.Theme.textColor, .08)
            border { width: 1; color: Qt.alpha(champ.activeFocus ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor, champ.activeFocus ? .7 : .10) }
            Kirigami.Icon { id: loupe; anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter } width: 18; height: 18; source: "search-symbolic"; isMask: true; color: Kirigami.Theme.textColor; opacity: .7 }
            QQC2.TextField {
                id: champ
                anchors { left: loupe.right; leftMargin: 8; right: parent.right; rightMargin: 14; top: parent.top; bottom: parent.bottom }
                background: null
                color: Kirigami.Theme.textColor
                placeholderText: page.tr("rechercher")
                placeholderTextColor: Qt.alpha(Kirigami.Theme.textColor, .55)
                font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.1
                verticalAlignment: Text.AlignVCenter
                focus: true
                onTextChanged: { page.racine.runnerModel.query = text; resultats.currentIndex = 0; }
                Keys.onDownPressed: page.cherche ? resultats.incrementCurrentIndex() : (epingles.count > 0 ? (epingles.currentIndex = 0, epingles.forceActiveFocus()) : (toutes.currentIndex = 0, toutes.forceActiveFocus()))
                Keys.onUpPressed: if (page.cherche) resultats.decrementCurrentIndex()
                Keys.onEscapePressed: text.length > 0 ? text = "" : page.fermer()
                Keys.onReturnPressed: page.valider()
                Keys.onEnterPressed: page.valider()
            }
        }

        // Accueil : épinglées puis toutes les applis
        Flickable {
            id: defile
            visible: !page.cherche
            Layout.fillWidth: true; Layout.fillHeight: true
            contentWidth: width; contentHeight: colonne.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            QQC2.ScrollBar.vertical: PC3.ScrollBar { }
            Column {
                id: colonne
                width: defile.width
                spacing: 6
                PC3.Label { leftPadding: 12; text: page.tr("epinglees"); font.weight: Font.DemiBold; visible: epingles.count > 0 }
                GridView {
                    id: epingles
                    width: page.colonnes * page.cellule; height: Math.ceil(count / page.colonnes) * cellHeight
                    interactive: false
                    cellWidth: page.cellule; cellHeight: 104
                    model: page.racine.favoris
                    keyNavigationEnabled: true
                    highlightFollowsCurrentItem: false
                    delegate: Tuile { source: epingles.model; favoris: page.racine.favoris; tr: page.tr; onLancee: page.fermer() }
                    Keys.onPressed: ev => page.clavierGrille(ev, epingles)
                }
                Item { width: 1; height: 4 }
                PC3.Label { leftPadding: 12; text: page.tr("toutes"); font.weight: Font.DemiBold }
                GridView {
                    id: toutes
                    width: page.colonnes * page.cellule; height: Math.ceil(count / page.colonnes) * cellHeight
                    interactive: false
                    cellWidth: page.cellule; cellHeight: 104
                    model: page.racine.toutes
                    highlightFollowsCurrentItem: false
                    delegate: Tuile { source: toutes.model; favoris: page.racine.favoris; tr: page.tr; onLancee: page.fermer() }
                    onCurrentItemChanged: if (activeFocus && currentItem) { const y = currentItem.mapToItem(colonne, 0, 0).y; if (y < defile.contentY) defile.contentY = y; else if (y + cellHeight > defile.contentY + defile.height) defile.contentY = y + cellHeight - defile.height; }
                    Keys.onPressed: ev => page.clavierGrille(ev, toutes)
                }
            }
        }

        // Résultats de recherche
        ListView {
            id: resultats
            visible: page.cherche
            Layout.fillWidth: true; Layout.fillHeight: true
            clip: true
            spacing: 2
            model: page.racine.runnerModel.count > 0 ? page.racine.runnerModel.modelForRow(0) : null
            boundsBehavior: Flickable.StopAtBounds
            QQC2.ScrollBar.vertical: PC3.ScrollBar { }
            highlightMoveDuration: 0
            delegate: Item {
                id: ligne
                required property int index
                required property var model
                width: resultats.width; height: 52
                function lancer() { resultats.model.trigger(index, "", null); page.fermer(); }
                Rectangle { anchors.fill: parent; radius: 12; color: ligne.ListView.isCurrentItem ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor; opacity: ligne.ListView.isCurrentItem ? .55 : (zone.containsMouse ? .08 : 0) }
                RowLayout {
                    anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                    spacing: 12
                    Kirigami.Icon { Layout.preferredWidth: 32; Layout.preferredHeight: 32; source: ligne.model.decoration }
                    ColumnLayout {
                        Layout.fillWidth: true; spacing: 0
                        PC3.Label { Layout.fillWidth: true; text: ligne.model.display ?? ""; elide: Text.ElideRight; textFormat: Text.PlainText; maximumLineCount: 1 }
                        PC3.Label { Layout.fillWidth: true; visible: text.length > 0; text: ligne.model.description ?? ""; elide: Text.ElideRight; textFormat: Text.PlainText; maximumLineCount: 1; opacity: .65; font: Kirigami.Theme.smallFont }
                    }
                    PC3.Label { text: ligne.model.group ?? ""; opacity: .5; font: Kirigami.Theme.smallFont }
                }
                MouseArea { id: zone; anchors.fill: parent; hoverEnabled: true; onClicked: ligne.lancer() }
            }
            PlasmaExtras.PlaceholderMessage { anchors.centerIn: parent; visible: resultats.count === 0 && !page.racine.runnerModel.querying; iconName: "search-symbolic"; text: page.tr("rien") }
        }

        // Pied : utilisateur à gauche, raccourcis et alimentation à droite
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 6; Layout.rightMargin: 4
            spacing: 4
            KCoreAddons.KUser { id: utilisateur }
            PC3.ToolButton {
                id: compte
                implicitHeight: 40
                onClicked: { page.racine.systeme.lancer("systemsettings kcm_users"); page.fermer(); }
                contentItem: RowLayout {
                    spacing: 10
                    Rectangle {
                        implicitWidth: 28; implicitHeight: 28; radius: 14
                        gradient: Gradient { GradientStop { position: 0; color: "#5b8cff" } GradientStop { position: 1; color: "#8a5bff" } }
                        PC3.Label { anchors.centerIn: parent; color: "white"; font.weight: Font.DemiBold; text: (utilisateur.fullName || utilisateur.loginName || "?").charAt(0).toUpperCase() }
                    }
                    PC3.Label { text: utilisateur.fullName || utilisateur.loginName; font.weight: Font.Medium; rightPadding: 6 }
                }
            }
            Item { Layout.fillWidth: true }
            PC3.ToolButton { icon.name: "folder-symbolic"; display: PC3.AbstractButton.IconOnly; text: page.tr("fichiers"); PC3.ToolTip { text: parent.text } onClicked: { page.racine.systeme.lancer("dolphin"); page.fermer(); } }
            PC3.ToolButton { icon.name: "settings-configure-symbolic"; display: PC3.AbstractButton.IconOnly; text: page.tr("reglages"); PC3.ToolTip { text: parent.text } onClicked: { page.racine.systeme.lancer("systemsettings"); page.fermer(); } }
            PC3.ToolButton {
                id: marche
                icon.name: "system-shutdown-symbolic"; display: PC3.AbstractButton.IconOnly; text: page.tr("eteindre")
                PC3.ToolTip { text: parent.text }
                onClicked: alimentation.openRelative()
                PlasmaExtras.Menu {
                    id: alimentation
                    visualParent: marche
                    placement: PlasmaExtras.Menu.TopPosedRightAlignedPopup
                    PlasmaExtras.MenuItem { text: page.tr("verrouiller"); icon: "system-lock-screen-symbolic"; onClicked: page.racine.session.lock() }
                    PlasmaExtras.MenuItem { text: page.tr("deconnexion"); icon: "system-log-out-symbolic"; onClicked: page.racine.session.requestLogout() }
                    PlasmaExtras.MenuItem { text: page.tr("veille"); icon: "system-suspend-symbolic"; onClicked: page.racine.session.suspend() }
                    PlasmaExtras.MenuItem { text: page.tr("redemarrer"); icon: "system-reboot-symbolic"; onClicked: page.racine.session.requestReboot() }
                    PlasmaExtras.MenuItem { text: page.tr("windows"); icon: "system-reboot-symbolic"; visible: page.racine.systeme.aWindows; onClicked: page.racine.systeme.versWindows() }
                    PlasmaExtras.MenuItem { text: page.tr("eteindre"); icon: "system-shutdown-symbolic"; onClicked: page.racine.session.requestShutdown() }
                }
            }
        }
    }
    function valider() { if (cherche && resultats.currentItem) resultats.currentItem.lancer(); }
    function clavierGrille(ev, grille) {
        if (ev.key === Qt.Key_Escape) { champ.forceActiveFocus(); ev.accepted = true; }
        else if (ev.key === Qt.Key_Down && grille === epingles && grille.currentIndex + colonnes >= grille.count) { toutes.currentIndex = 0; toutes.forceActiveFocus(); ev.accepted = true; }
        else if (ev.key === Qt.Key_Up && grille.currentIndex < colonnes) { if (grille === toutes && epingles.count > 0) { epingles.currentIndex = epingles.count - 1; epingles.forceActiveFocus(); } else champ.forceActiveFocus(); ev.accepted = true; }
        else if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) { if (grille.currentItem) grille.currentItem.lancer(); ev.accepted = true; }
        else if (ev.text.length === 1 && ev.text.charCodeAt(0) > 32) { champ.forceActiveFocus(); champ.text += ev.text; ev.accepted = true; }
    }
}
