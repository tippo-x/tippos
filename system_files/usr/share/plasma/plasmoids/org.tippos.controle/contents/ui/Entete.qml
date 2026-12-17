import QtQuick
import QtQuick.Layouts
// Nom d'un réglage à gauche, sa valeur à droite.
RowLayout {
    id: e
    property string nom
    property real valeur: 0
    Layout.fillWidth: true
    spacing: 12
    Texte { Layout.fillWidth: true; text: e.nom; px: 14.5; font.weight: 650; wrapMode: Text.Wrap }
    Texte { text: Math.round(e.valeur * 100) + (Qt.locale().name.startsWith("fr") ? "\u00a0%" : "%"); px: 13; second: true; Layout.alignment: Qt.AlignRight }
}
