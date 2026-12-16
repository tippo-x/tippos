import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3
// Une commande : rond coloré = actif. Clic sur le rond = activer ; clic sur le texte = ouvrir les réglages.
Rectangle {
    id: t
    property string titre
    property string detail
    property string icone
    property bool actif: false
    property bool compacte: false
    signal bascule()
    signal details()
    radius: 18
    implicitHeight: 62
    color: Qt.alpha(Kirigami.Theme.textColor, zone.containsMouse ? .12 : .07)
    border { width: 1; color: Qt.alpha(Kirigami.Theme.textColor, .09) }
    MouseArea { id: zone; anchors.fill: parent; hoverEnabled: true; onClicked: t.compacte ? t.bascule() : t.details() }
    RowLayout {
        anchors { fill: parent; leftMargin: 12; rightMargin: 10 }
        spacing: 11
        Rectangle {
            implicitWidth: 36; implicitHeight: 36; radius: 18
            color: t.actif ? Kirigami.Theme.highlightColor : Qt.alpha(Kirigami.Theme.textColor, .14)
            scale: rond.pressed ? .9 : 1
            Behavior on color { ColorAnimation { duration: 140 } }
            Behavior on scale { NumberAnimation { duration: 90 } }
            Kirigami.Icon { anchors.centerIn: parent; width: 18; height: 18; source: t.icone; isMask: true; color: t.actif ? "white" : Kirigami.Theme.textColor }
            MouseArea { id: rond; anchors.fill: parent; onClicked: t.bascule() }
            activeFocusOnTab: true
            Keys.onSpacePressed: t.bascule()
            Accessible.role: Accessible.CheckBox; Accessible.name: t.titre; Accessible.checked: t.actif; Accessible.onPressAction: t.bascule()
        }
        ColumnLayout {
            Layout.fillWidth: true; spacing: 0
            PC3.Label { Layout.fillWidth: true; text: t.titre; font.weight: Font.DemiBold; elide: Text.ElideRight; maximumLineCount: 1 }
            PC3.Label { Layout.fillWidth: true; visible: text.length > 0; text: t.detail; opacity: .65; font: Kirigami.Theme.smallFont; elide: Text.ElideRight; maximumLineCount: 1; textFormat: Text.PlainText }
        }
    }
}
