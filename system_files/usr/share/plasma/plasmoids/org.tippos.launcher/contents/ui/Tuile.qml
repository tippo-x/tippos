import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3
import "Textes.js" as Textes

// Une application dans une grille : icône de 56 px, nom sur deux lignes au plus (resserré plutôt que coupé).
Item {
    id: tuile
    required property int index
    required property var model
    required property var hote     // la page du menu
    property var source            // modèle qui sait lancer la ligne
    property bool proche: true     // bientôt visible : on peut charger l'icône
    readonly property bool courante: GridView.isCurrentItem && GridView.view.activeFocus
    readonly property string favId: model.favoriteId ?? ""

    width: GridView.view ? GridView.view.cellWidth : 120
    height: GridView.view ? GridView.view.cellHeight : 124

    function lancer() { hote.racine.lancer(source, index); hote.fermer(); }

    Rectangle {
        anchors { fill: parent; margins: 3 }
        radius: 18
        color: Kirigami.Theme.textColor
        opacity: souris.pressed ? .16 : (souris.containsMouse || tuile.courante ? .10 : 0)
        Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
    }
    Rectangle { anchors { fill: parent; margins: 3 } radius: 18; color: "transparent"; border { width: 2; color: "#6a8dff" } visible: tuile.courante }
    Kirigami.Icon {
        id: icone
        anchors { top: parent.top; topMargin: 14; horizontalCenter: parent.horizontalCenter }
        width: tuile.hote.cote; height: width
        roundToIconSize: false; animated: false
        source: tuile.proche ? tuile.hote.racine.iconeDe(tuile.model.description, tuile.model.decoration) : ""
        scale: souris.pressed ? .93 : souris.containsMouse ? 1.05 : 1
        Behavior on scale { NumberAnimation { duration: Kirigami.Units.shortDuration; easing.type: Easing.OutCubic } }
    }
    Texte {
        property bool serre: false
        anchors { top: icone.bottom; topMargin: 8; left: parent.left; right: parent.right; leftMargin: 5; rightMargin: 5 }
        height: tuile.hote.deuxLignes
        text: Textes.souder(Textes.nom(tuile.favId, tuile.model.display ?? "", Qt.locale().name))
        onTextChanged: serre = false
        onTruncatedChanged: if (truncated) serre = true
        px: serre ? 12 : 13.4
        font.letterSpacing: serre ? -.2 : 0
        font.weight: 550
        horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignTop
        wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
    }
    MouseArea {
        id: souris
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: ev => ev.button === Qt.RightButton ? tuile.hote.menuDe(tuile) : tuile.lancer()
        PC3.ToolTip.text: tuile.model.description ?? ""
        PC3.ToolTip.visible: containsMouse && !pressed && (tuile.model.description ?? "") !== ""
        PC3.ToolTip.delay: 900
    }
    Accessible.role: Accessible.Button
    Accessible.name: tuile.model.display ?? ""
    Accessible.onPressAction: lancer()
}
