import QtQuick
import QtQuick.Layouts

// Une fiche « Comment faire » : un titre, 2 à 5 lignes, et des boutons qui ouvrent le bon endroit
Carte {
    id: c
    property var app
    property var fiche
    pal: app.pal
    implicitHeight: col.implicitHeight + 36
    border.color: hov.hovered ? Qt.alpha(app.pal.accent, .75) : Qt.alpha(app.pal.texte, .10)
    Behavior on border.color { ColorAnimation { duration: 140 } }
    HoverHandler { id: hov }
    ColumnLayout {
        id: col
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 18 }
        spacing: 9
        Text { Layout.fillWidth: true; text: c.app.tr(c.fiche.titre); color: c.app.pal.texte; font.pixelSize: 17; font.weight: Font.Bold; wrapMode: Text.Wrap }
        Repeater {
            model: c.app.tr(c.fiche.etapes)
            delegate: RowLayout {
                required property string modelData
                required property int index
                Layout.fillWidth: true; spacing: 10
                Rectangle { Layout.alignment: Qt.AlignTop; Layout.topMargin: 1; width: 22; height: 22; radius: 11; color: Qt.alpha(c.app.pal.accent, .22)
                    Text { anchors.centerIn: parent; text: index + 1; font.pixelSize: 12; font.weight: Font.Bold; color: c.app.pal.texte } }
                Text { Layout.fillWidth: true; text: modelData; wrapMode: Text.Wrap; color: Qt.alpha(c.app.pal.texte, .88); font.pixelSize: 14; lineHeight: 1.1 }
            }
        }
        Flow {
            Layout.fillWidth: true; Layout.topMargin: 4; spacing: 8
            Repeater {
                model: c.fiche.actions
                delegate: Bouton {
                    required property var modelData
                    required property int index
                    pal: c.app.pal; principal: index === 0
                    text: c.app.tr(modelData.label)
                    onClicked: c.app.lancer(modelData.id)
                }
            }
        }
    }
}
