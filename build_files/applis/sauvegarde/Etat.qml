import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.impl
// En tête de Sauvegarde : est-ce que tout va bien ? Une pastille, une phrase, et le bouton qui compte.
Item {
    id: e
    property var pal
    property string glyphe
    property color teinte
    property string titre
    property string detail
    property bool attente: false                // copie en cours
    property real pct: -1
    default property alias action: droite.data
    readonly property bool estLigne: true
    width: parent ? parent.width : 0
    implicitHeight: Math.max(104, rang.implicitHeight + 36)
    Accessible.role: Accessible.StaticText; Accessible.name: titre; Accessible.description: detail
    RowLayout {
        id: rang
        anchors { left: parent.left; right: parent.right; leftMargin: 20; rightMargin: 16; verticalCenter: parent.verticalCenter }
        spacing: 18
        Rectangle {
            implicitWidth: 56; implicitHeight: 56; radius: 28; color: Qt.alpha(e.teinte, .17); border { width: 1; color: Qt.alpha(e.teinte, .25) }
            IconImage { anchors.centerIn: parent; visible: !e.attente; width: 30; height: 30; source: e.glyphe ? "glyphes/" + e.glyphe + ".svg" : ""; sourceSize: Qt.size(60, 60); color: e.teinte }
            Attente { anchors.centerIn: parent; visible: e.attente; pal: ({ texte: e.teinte }); taille: 30 }
        }
        ColumnLayout { spacing: 4; Layout.fillWidth: true
            Text { text: e.titre; color: e.pal.texte; Layout.fillWidth: true; wrapMode: Text.Wrap; font { pixelSize: 20; weight: Font.Bold; letterSpacing: -.3; hintingPreference: Font.PreferNoHinting } }
            Text { text: e.detail; visible: text !== ""; color: Qt.alpha(e.pal.texte, e.pal.texte.hslLightness > .5 ? .68 : .78); Layout.fillWidth: true; wrapMode: Text.Wrap; font { pixelSize: 14; weight: Font.Medium; hintingPreference: Font.PreferNoHinting } }
            Barre { pal: e.pal; visible: e.attente; Layout.fillWidth: true; Layout.topMargin: 6; indeterminate: e.pct < 0; value: Math.max(0, e.pct) / 100 }
        }
        Row { id: droite; spacing: 8; Layout.alignment: Qt.AlignVCenter }
    }
}
