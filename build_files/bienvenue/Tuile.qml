import QtQuick
// Dessin blanc sur une couleur de la famille TippOS
Rectangle {
    id: t
    property string nom
    property alias taille: trait.taille
    property var teinte: ["#7aa2ff", "#4a66f0"]
    implicitWidth: 40; implicitHeight: 40; radius: 11
    gradient: Gradient { GradientStop { position: 0; color: t.teinte[0] } GradientStop { position: 1; color: t.teinte[1] } }
    Rectangle { anchors { fill: parent; margins: .5 } radius: parent.radius; color: "transparent"; border { width: 1; color: Qt.alpha("white", .22) } }
    Dessin { id: trait; anchors.centerIn: parent; nom: t.nom }
}
