import QtQuick
import QtQuick.Layouts

// Un geste de la visite « Découvrir » : à essayer, puis à cocher
Carte {
    id: c
    property var app
    property var geste
    property int numero: 1
    readonly property bool fait: app.faits.indexOf(geste.id) >= 0
    pal: app.pal
    implicitHeight: ligne.implicitHeight + 36
    border.color: fait ? "#3ddc97" : Qt.alpha(app.pal.texte, .10)
    Behavior on border.color { ColorAnimation { duration: 200 } }
    RowLayout {
        id: ligne
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 18 }
        spacing: 16
        Rectangle {
            Layout.alignment: Qt.AlignTop
            width: 38; height: 38; radius: 19
            color: c.fait ? "#3ddc97" : Qt.alpha(c.app.pal.accent, .22)
            Behavior on color { ColorAnimation { duration: 200 } }
            Text { visible: !c.fait; anchors.centerIn: parent; text: c.numero; font.pixelSize: 17; font.weight: Font.Bold; color: c.app.pal.texte }
            Item { visible: c.fait; anchors.centerIn: parent; width: 18; height: 14
                Rectangle { x: 1; y: 6.2; width: 7; height: 3; radius: 1.5; color: "white"; rotation: 45; transformOrigin: Item.Left }
                Rectangle { x: 6; y: 10.2; width: 14; height: 3; radius: 1.5; color: "white"; rotation: -45; transformOrigin: Item.Left } }
        }
        ColumnLayout {
            Layout.fillWidth: true; spacing: 6
            Text { Layout.fillWidth: true; text: c.app.tr(c.geste.titre); color: c.app.pal.texte; font.pixelSize: 17; font.weight: Font.Bold; wrapMode: Text.Wrap }
            Text { Layout.fillWidth: true; text: c.app.tr(c.geste.texte); color: Qt.alpha(c.app.pal.texte, .88); font.pixelSize: 14; wrapMode: Text.Wrap; lineHeight: 1.1 }
            Row {
                spacing: 14; Layout.topMargin: 2
                Repeater {
                    model: c.geste.touches
                    delegate: Touches { required property string modelData; app: c.app; combo: modelData }
                }
            }
        }
        Bouton {
            Layout.alignment: Qt.AlignVCenter
            pal: c.app.pal; principal: !c.fait
            text: c.fait ? c.app.t("Done!", "C'est fait !", "できた！") : c.app.t("I tried it", "Je l'ai essayé", "試してみた")
            onClicked: c.app.basculer(c.geste.id)
        }
    }
}
