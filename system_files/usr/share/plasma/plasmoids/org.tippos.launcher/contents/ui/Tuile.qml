import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3
import org.kde.plasma.extras as PlasmaExtras
import "Textes.js" as Textes

// Une application dans une grille.
Item {
    id: tuile
    required property int index
    required property var model
    property var source            // modèle Kicker qui sait lancer la ligne
    property var favoris
    property bool courante: GridView.isCurrentItem && GridView.view.activeFocus
    property var tr
    signal lancee()

    width: GridView.view ? GridView.view.cellWidth : 96
    height: GridView.view ? GridView.view.cellHeight : 100

    function lancer() { if (source.trigger(index, "", null)) lancee(); else lancee(); }

    Rectangle {
        anchors { fill: parent; margins: 3 }
        radius: 14
        color: Kirigami.Theme.textColor
        opacity: souris.pressed ? .18 : (souris.containsMouse || tuile.courante ? .10 : 0)
        Behavior on opacity { NumberAnimation { duration: 90 } }
    }
    ColumnLayout {
        anchors { fill: parent; margins: 8 }
        spacing: 5
        Kirigami.Icon {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: 50; Layout.preferredHeight: 50
            roundToIconSize: false
            source: tuile.model.decoration
            scale: souris.pressed ? .92 : 1
            Behavior on scale { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
        }
        PC3.Label {
            Layout.fillWidth: true; Layout.fillHeight: true
            text: Textes.nom(tuile.model.favoriteId, tuile.model.display ?? "", Qt.locale().name)
            textFormat: Text.PlainText
            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignTop
            wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
            font.pointSize: Kirigami.Theme.defaultFont.pointSize * .9
            lineHeight: .95
        }
    }
    MouseArea {
        id: souris
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: ev => ev.button === Qt.RightButton ? menu.openRelative() : tuile.lancer()
        PC3.ToolTip { text: tuile.model.description ?? ""; visible: souris.containsMouse && text.length > 0; delay: 900 }
    }
    readonly property string favId: model.favoriteId ?? ""
    readonly property bool estFavori: favId !== "" && favoris && favoris.count >= 0 && favoris.isFavorite(favId)
    PlasmaExtras.Menu {
        id: menu
        visualParent: tuile
        placement: PlasmaExtras.Menu.BottomPosedLeftAlignedPopup
        PlasmaExtras.MenuItem {
            text: tuile.tr(tuile.estFavori ? "detacher" : "epingler")
            icon: tuile.estFavori ? "window-unpin-symbolic" : "window-pin-symbolic"
            visible: tuile.favId !== ""
            onClicked: tuile.estFavori ? tuile.favoris.removeFavorite(tuile.favId) : tuile.favoris.addFavorite(tuile.favId)
        }
    }
    Keys.onReturnPressed: lancer()
    Keys.onEnterPressed: lancer()
}
