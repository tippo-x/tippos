import QtQuick
Rectangle {
    property var pal
    implicitWidth: 20; implicitHeight: 20; radius: height / 2
    gradient: Gradient { GradientStop { position: 0; color: "#6a8dff" } GradientStop { position: 1; color: "#4f6dff" } }
    Dessin { anchors.centerIn: parent; nom: "coche"; taille: Math.round(parent.height * .6) }
}
