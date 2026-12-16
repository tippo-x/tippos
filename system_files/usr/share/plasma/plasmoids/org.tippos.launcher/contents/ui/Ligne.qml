import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PC3
import org.kde.kirigami as Kirigami

// Une ligne de résultat. « grand » : le meilleur résultat ; « reponse » : le résultat d'un calcul ou d'une conversion.
Item {
    id: ligne
    property string titre
    property string sous
    property var icone
    property bool grand: false
    property bool reponse: false
    property bool courant: false
    property string aide
    signal active()
    signal montrer(var item)
    signal devient()
    signal part()

    implicitHeight: grand ? (reponse ? 92 : 72) : 52
    height: implicitHeight
    onCourantChanged: if (courant) { devient(); montrer(ligne); }
    Component.onCompleted: if (courant) devient()
    Component.onDestruction: part()

    Rectangle {
        anchors.fill: parent
        radius: grand ? 16 : 12
        color: ligne.courant ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor
        opacity: ligne.courant ? .55 : (zone.containsMouse ? .08 : (ligne.grand ? .06 : 0))
    }
    RowLayout {
        anchors { fill: parent; leftMargin: ligne.grand ? 16 : 12; rightMargin: 12 }
        spacing: 12
        Kirigami.Icon { Layout.preferredWidth: ligne.grand ? 48 : 32; Layout.preferredHeight: Layout.preferredWidth; source: ligne.icone; visible: valid }
        ColumnLayout {
            Layout.fillWidth: true; spacing: 0
            PC3.Label {
                Layout.fillWidth: true
                text: ligne.titre
                elide: Text.ElideRight; textFormat: Text.PlainText; maximumLineCount: 1
                font.pointSize: Kirigami.Theme.defaultFont.pointSize * (ligne.reponse ? 2.2 : (ligne.grand ? 1.25 : 1))
                font.weight: ligne.grand ? Font.DemiBold : Font.Normal
            }
            PC3.Label { Layout.fillWidth: true; visible: text.length > 0; text: ligne.sous; elide: Text.ElideRight; textFormat: Text.PlainText; maximumLineCount: 1; opacity: .65; font: Kirigami.Theme.smallFont }
        }
        PC3.Label { text: ligne.aide; visible: text.length > 0; opacity: .6; font: Kirigami.Theme.smallFont }
    }
    MouseArea { id: zone; anchors.fill: parent; hoverEnabled: true; onClicked: ligne.active() }
}
