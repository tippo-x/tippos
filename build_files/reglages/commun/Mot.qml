// TippOS : un mot, à la taille de la maquette (px à 100 %), qui suit la police de la personne
import QtQuick
import QtQuick.Window
import org.kde.kirigami as Kirigami

Text {
    property real taille: 14.5
    readonly property real echelle: Kirigami.Theme.defaultFont.pointSize / 10
    color: Kirigami.Theme.textColor
    elide: Text.ElideRight
    textFormat: Text.PlainText
    renderType: Screen.devicePixelRatio % 1 === 0 ? Text.NativeRendering : Text.QtRendering
    font {
        family: Kirigami.Theme.defaultFont.family
        pixelSize: Math.round(taille * echelle)      // Qt ne dessine que des tailles entières : l'écart se rattrape entre les lettres
        weight: 500
        letterSpacing: taille >= 17 ? -.022 * taille * echelle : (taille * echelle - Math.round(taille * echelle)) * .55
        hintingPreference: Font.PreferNoHinting      // sinon chaque lettre est arrondie au pixel et les mots s'étirent
    }
}
