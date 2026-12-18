import QtQuick
// Texte de l’assistant : lettres placées au plus juste, titres serrés ; `h` est la hauteur de ligne
Text {
    id: t
    property var pal
    property int px: 15
    property bool second: false
    property real h: 0
    color: second ? Qt.alpha(pal.texte, pal.texte.hslLightness > .5 ? .62 : .78) : pal.texte
    textFormat: Text.PlainText
    font { pixelSize: px; weight: Font.Medium; letterSpacing: px >= 24 ? -.024 * px : 0; hintingPreference: Font.PreferNoHinting }
    lineHeightMode: h > 0 ? Text.FixedHeight : Text.ProportionalHeight
    lineHeight: h > 0 ? h : 1
    wrapMode: Text.Wrap
    // Ligne de base au milieu exact de la ligne, quelle que soit la police de secours (le japonais descendait de 2 à 4 px)
    FontMetrics { id: mesure; font: t.font }
    transform: Translate { y: t.h > 0 ? Math.round((t.h - mesure.ascent - mesure.descent) / 2 + mesure.ascent - t.baselineOffset) : 0 }
}
