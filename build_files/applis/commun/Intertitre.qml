import QtQuick
Text {
    property var pal
    color: Qt.alpha(pal.texte, pal.texte.hslLightness > .5 ? .62 : .72); leftPadding: 4; topPadding: 10
    font { pixelSize: 14; weight: Font.DemiBold; hintingPreference: Font.PreferNoHinting }
    Accessible.role: Accessible.Heading; Accessible.name: text
}
