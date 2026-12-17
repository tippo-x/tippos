import QtQuick
import QtQuick.Window
import org.kde.kirigami as Kirigami
// Texte TippOS : taille en pixels à 100 %, suivie par le grand texte de « Confort ».
Text {
    property real px: 14
    property bool second: false
    readonly property bool clair: Kirigami.Theme.textColor.hslLightness < .5
    readonly property real echelle: Math.max(1, Math.min(1.5, Kirigami.Theme.defaultFont.pointSize / 10))
    color: Kirigami.Theme.textColor
    opacity: second ? (clair ? .72 : .62) : 1      // en clair, 4,5 pour 1 même devant un fond d'écran sombre
    textFormat: Text.PlainText
    font.family: Kirigami.Theme.defaultFont.family
    font.pixelSize: Math.round(px * echelle)
    font.weight: 500
    font.letterSpacing: -(px >= 17 ? .02 : .006) * px * echelle
    property bool chiffres: /^[\d\s.,:%]+$/.test(text)      // chiffres alignés seulement pour les nombres : cette option élargit aussi les espaces
    font.features: chiffres ? ({ "tnum": 1 }) : ({})
    font.hintingPreference: Font.PreferNoHinting      // sans cela, chaque lettre est arrondie au pixel et les mots s'étirent
    renderType: Screen.devicePixelRatio % 1 === 0 ? Text.NativeRendering : Text.QtRendering
    verticalAlignment: Text.AlignVCenter
}
