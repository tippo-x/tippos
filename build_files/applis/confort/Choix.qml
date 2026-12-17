import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
// Une rangée de choix, un seul actif : chaque case montre un aperçu (« Aa », une flèche…) et un nom.
// options : [{ v, label, apercu, taille, famille }]
RowLayout {
    id: c
    property var pal
    property var options: []
    property string courant: ""
    property bool actif: true
    signal choisi(string v)
    spacing: 10
    Repeater {
        model: c.options
        AbstractButton {
            id: b
            required property var modelData
            readonly property bool choisie: modelData.v === c.courant
            Layout.fillWidth: true; Layout.preferredWidth: 1
            implicitHeight: 96; topPadding: 8; bottomPadding: 10; leftPadding: 8; rightPadding: 8
            enabled: c.actif
            text: modelData.label
            checkable: false
            onClicked: c.choisi(modelData.v)
            background: Rectangle {
                radius: 16
                color: b.choisie ? Qt.alpha(c.pal.accent, .20) : Qt.alpha(c.pal.texte, b.hovered ? .12 : .07)
                border { width: b.choisie ? 2 : 1; color: b.choisie ? c.pal.accent : Qt.alpha(c.pal.texte, .12) }
                opacity: b.enabled ? 1 : .55
                Rectangle { visible: b.activeFocus; anchors { fill: parent; margins: -3 } radius: 19; color: "transparent"; border { width: 2; color: Qt.alpha(c.pal.accent, .8) } }
            }
            contentItem: ColumnLayout {
                spacing: 2
                Item { Layout.fillWidth: true; Layout.fillHeight: true; visible: b.modelData.apercu !== undefined
                    Text { anchors.centerIn: parent; text: b.modelData.apercu ?? ""; color: c.pal.texte
                        font.pixelSize: b.modelData.taille ?? 24; font.family: b.modelData.famille ?? Qt.application.font.family; font.weight: Font.DemiBold }
                }
                Text { Layout.fillWidth: true; Layout.fillHeight: b.modelData.apercu === undefined; text: b.text; color: c.pal.texte; wrapMode: Text.Wrap
                    horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; font.pixelSize: 13; font.weight: b.choisie ? Font.DemiBold : Font.Normal; opacity: b.enabled ? 1 : .6 }
            }
        }
    }
}
