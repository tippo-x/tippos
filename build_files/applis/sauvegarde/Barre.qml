import QtQuick
// Barre d'avancement (ou de remplissage) : value de 0 à 1, ou indeterminate quand on ne sait pas encore
Item {
    id: b
    property var pal
    property bool indeterminate: false
    property real value: 0
    property bool alerte: false
    implicitHeight: 6; clip: true
    Rectangle { anchors.fill: parent; radius: height / 2; color: Qt.alpha(b.pal.texte, .13) }
    property real va: 0
    SequentialAnimation on va { running: b.indeterminate && b.visible && Systeme.animations; loops: Animation.Infinite
        NumberAnimation { from: 0; to: 1; duration: 1100; easing.type: Easing.InOutSine } NumberAnimation { to: 0; duration: 1100; easing.type: Easing.InOutSine } }
    Rectangle { radius: height / 2; height: parent.height
        width: b.indeterminate ? parent.width * .3 : Math.max(height, parent.width * Math.min(1, b.value)); x: b.indeterminate ? b.va * parent.width * .7 : 0
        color: b.pal.alerte
        gradient: b.alerte ? null : plein
        Gradient { id: plein; GradientStop { position: 0; color: "#6a8dff" } GradientStop { position: 1; color: "#4f6dff" } } }
}
