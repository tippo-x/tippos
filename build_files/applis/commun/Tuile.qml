import QtQuick
import QtQuick.Controls.impl
// Petite icône d'une ligne : celle d'une vraie appli (icone), ou un dessin blanc de commun/glyphes sur une couleur de la famille TippOS (glyphe et teinte)
Item {
    id: t
    property string icone
    property string glyphe
    property string teinte: "bleu"
    property int taille: 40
    readonly property var teintes: ({ bleu: ["#7aa2ff", "#4a66f0"], violet: ["#b08cff", "#7a4df0"], rose: ["#ff9ad2", "#e04fa8"], nuit: ["#5b6b94", "#2c3554"], orange: ["#ffb978", "#f07a3c"], lagon: ["#63d8d0", "#2596b8"], gris: ["#9aa3bd", "#5f6885"] })
    implicitWidth: taille; implicitHeight: taille
    // une icône d'appli porte 5 % de marge pour son ombre : agrandie d'autant, son carré fait la même taille que nos tuiles
    IconImage { anchors { fill: parent; margins: -Math.round(t.taille * .06) } visible: t.icone !== ""; name: t.icone; sourceSize: Qt.size(t.taille * 2, t.taille * 2) }
    Rectangle {
        anchors.fill: parent; visible: t.icone === ""; radius: t.taille * .275
        gradient: Gradient { GradientStop { position: 0; color: t.teintes[t.teinte][0] } GradientStop { position: 1; color: t.teintes[t.teinte][1] } }
        Rectangle { anchors { fill: parent; margins: .5 } radius: parent.radius; color: "transparent"; border { width: 1; color: Qt.alpha("white", .22) } }
        IconImage { anchors.centerIn: parent; width: Math.round(t.taille * .55); height: width; source: t.glyphe ? "glyphes/" + t.glyphe + ".svg" : ""; sourceSize: Qt.size(width * 2, width * 2) }
    }
}
