import QtQuick
import QtQuick.Controls.impl
// Petit cercle qui tourne, pendant une attente ; à l'arrêt, il ne coûte rien
IconImage {
    id: a
    property var pal
    property int taille: 22
    source: "glyphes/attente.svg"; sourceSize: Qt.size(taille * 2, taille * 2); color: pal.texte
    width: taille; height: taille
    RotationAnimator on rotation { running: a.visible; from: 0; to: 360; duration: 1000; loops: Animation.Infinite }
    Accessible.role: Accessible.BusyIndicator
}
