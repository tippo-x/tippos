import QtQuick

Text {
    property real taille: 14
    color: "#ffffff"
    textFormat: Text.PlainText
    font { family: Commun.police; pixelSize: taille * Commun.u; weight: 500; hintingPreference: Font.PreferNoHinting }
    renderType: Screen.devicePixelRatio % 1 === 0 ? Text.NativeRendering : Text.QtRendering
}
