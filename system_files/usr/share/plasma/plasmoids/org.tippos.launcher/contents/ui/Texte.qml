import QtQuick
import QtQuick.Window
import org.kde.kirigami as Kirigami
// Texte TippOS : taille en pixels à 100 %, suivie par le grand texte de « Confort ».
Text {
    property real px: 14
    property bool second: false
    readonly property real echelle: Math.max(1, Math.min(1.5, Kirigami.Theme.defaultFont.pointSize / 10))
    color: Kirigami.Theme.textColor
    opacity: second ? .62 : 1
    textFormat: Text.PlainText
    font.family: Kirigami.Theme.defaultFont.family
    font.pixelSize: Math.round(px * echelle)
    font.weight: 500
    font.letterSpacing: -(px >= 17 ? .02 : .006) * px * echelle
    font.features: ({ "tnum": 1 })
    renderType: Screen.devicePixelRatio % 1 === 0 ? Text.NativeRendering : Text.QtRendering
    verticalAlignment: Text.AlignVCenter
}
