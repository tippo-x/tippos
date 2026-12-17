import QtQuick
Text {
    property var pal
    color: Qt.alpha(pal.texte, .62); leftPadding: 4; topPadding: 8
    font { pixelSize: 14; weight: Font.DemiBold; hintingPreference: Font.PreferNoHinting }
    Accessible.role: Accessible.Heading; Accessible.name: text
}
