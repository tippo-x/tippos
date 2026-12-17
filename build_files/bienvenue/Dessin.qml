import QtQuick
import QtQuick.Controls.impl
// Un dessin au trait de dessins/, net à toutes les échelles
IconImage {
    property string nom
    property int taille: 22
    width: taille; height: taille
    source: nom ? "dessins/" + nom + ".svg" : ""
    sourceSize: Qt.size(taille * 2, taille * 2)
}
