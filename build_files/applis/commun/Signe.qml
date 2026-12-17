import QtQuick
import QtQuick.Controls.impl
// Petit rond d'état à droite d'une Ligne : etat = ok, regarder, probleme, inconnu, absent ; "" garde la place sans rien montrer
Item {
    id: s
    property var pal
    property string etat: "ok"
    property string mot                  // dit par le lecteur d'écran
    readonly property bool sombre: pal.texte.hslLightness > .5
    readonly property color couleur: etat === "ok" ? (sombre ? "#7fe0b0" : "#0b7a4b") : etat === "regarder" ? (sombre ? "#ffc274" : "#a85d00") : etat === "probleme" ? (sombre ? "#ff8f8f" : "#c22f2f") : Qt.alpha(pal.texte, .55)
    implicitWidth: 26; implicitHeight: 26
    Accessible.role: Accessible.StaticText; Accessible.name: mot; Accessible.ignored: mot === ""
    Rectangle { anchors.fill: parent; visible: s.etat !== ""; radius: 13; color: s.etat === "ok" ? Qt.alpha(s.sombre ? "#5ad696" : "#0b7a4b", s.sombre ? .18 : .13) : Qt.alpha(s.couleur, s.etat === "regarder" || s.etat === "probleme" ? .20 : .10) }
    IconImage { anchors.centerIn: parent; width: 14; height: 14; visible: s.etat !== ""; source: s.etat ? "glyphes/signe-" + s.etat + ".svg" : ""; color: s.couleur; sourceSize: Qt.size(28, 28) }
}
