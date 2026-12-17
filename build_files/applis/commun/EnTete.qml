import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.impl
// En haut de chaque appli : l'icône, le nom, et une seule phrase
RowLayout {
    id: e
    property var pal
    property string icone
    property string titre
    property string phrase
    default property alias action: droite.data
    spacing: 16
    IconImage { name: e.icone; visible: e.icone !== ""; sourceSize: Qt.size(112, 112); Layout.preferredWidth: 56; Layout.preferredHeight: 56; Layout.leftMargin: -3 }
    ColumnLayout { spacing: 3; Layout.fillWidth: true
        Text { text: e.titre; color: e.pal.texte; font { pixelSize: 27; weight: Font.Bold; letterSpacing: -.6; hintingPreference: Font.PreferNoHinting } Layout.fillWidth: true; elide: Text.ElideRight; Accessible.role: Accessible.Heading; Accessible.name: text }
        Text { text: e.phrase; visible: text !== ""; color: Qt.alpha(e.pal.texte, e.pal.texte.hslLightness > .5 ? .62 : .72); font { pixelSize: 15; weight: Font.Medium; hintingPreference: Font.PreferNoHinting } Layout.fillWidth: true; wrapMode: Text.Wrap }
    }
    Row { id: droite; spacing: 10 }
}
