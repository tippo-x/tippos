import QtQuick
import QtQuick.Window
import org.kde.kirigami as Kirigami

// Texte dans la police du système, à une taille en pixels qui peut être un demi (15,5).
Text {
    property real taille: 14
    property bool colonnes: false              // chiffres de même largeur, là où ils s'alignent ou changent
    font.family: Kirigami.Theme.defaultFont.family
    font.pointSize: taille * 72 / (Screen.logicalPixelDensity > 0 ? Math.round(Screen.logicalPixelDensity * 25.4) : 96)
    font.features: colonnes ? ({ "tnum": 1 }) : ({})
    font.hintingPreference: Font.PreferNoHinting  // espacement fidèle au dessin de la police
    textFormat: Text.PlainText
    renderType: Screen.devicePixelRatio % 1 === 0 && Kirigami.Theme.defaultFont.pointSize <= 10 ? Text.NativeRendering : Text.QtRendering
}
