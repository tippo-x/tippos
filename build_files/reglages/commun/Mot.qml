// TippOS : un mot, à la taille de la maquette (px à 100 %), qui suit la police de la personne
import QtQuick
import org.kde.kirigami as Kirigami

Text {
    property real taille: 14.5
    readonly property real echelle: Kirigami.Theme.defaultFont.pointSize / 10
    color: Kirigami.Theme.textColor
    elide: Text.ElideRight
    textFormat: Text.PlainText
    font {
        family: Kirigami.Theme.defaultFont.family
        pointSize: taille * .75 * echelle
        weight: 500
        hintingPreference: Font.PreferNoHinting
    }
}
