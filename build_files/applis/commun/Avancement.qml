import QtQuick
// Barre fine : valeur de 0 à 1, ou va-et-vient quand on ne connaît pas la durée (occupe)
Item {
    id: a
    property var pal
    property real valeur: 0
    property bool occupe: false
    property color couleur: "#5f80ff"
    implicitHeight: 6; clip: true
    Accessible.role: Accessible.ProgressBar; Accessible.name: occupe ? "" : Math.round(valeur * 100) + " %"
    Rectangle { anchors.fill: parent; radius: 3; color: Qt.alpha(a.pal.texte, .12) }
    property real va: 0
    SequentialAnimation on va { running: a.occupe && a.visible && Systeme.animations; loops: Animation.Infinite
        NumberAnimation { from: 0; to: 1; duration: 1100; easing.type: Easing.InOutSine } NumberAnimation { to: 0; duration: 1100; easing.type: Easing.InOutSine } }
    Rectangle { radius: 3; height: parent.height; color: a.couleur; visible: a.occupe || a.valeur > 0
        width: a.occupe ? a.width * .3 : Math.max(height, a.width * Math.min(1, a.valeur)); x: a.occupe ? a.va * a.width * .7 : 0
        Behavior on width { enabled: !a.occupe; NumberAnimation { duration: Systeme.entree; easing.type: Easing.OutCubic } } }
}
