import QtQuick
import org.kde.kirigami as Kirigami
// Curseur épais à remplissage, icône à l'intérieur.
Item {
    id: c
    property real valeur: 0            // 0..1
    property string icone
    property string nom
    signal regle(real v)
    signal icone_cliquee()
    implicitHeight: 34
    Rectangle {
        id: piste
        anchors.fill: parent; radius: height / 2; clip: false
        color: Qt.alpha(Kirigami.Theme.textColor, .12)
        border { width: 1; color: Qt.alpha(Kirigami.Theme.textColor, .08) }
        Rectangle {
            height: parent.height; radius: height / 2
            width: height + (parent.width - height) * Math.max(0, Math.min(1, c.valeur))
            color: Qt.rgba(1, 1, 1, .92)
            Behavior on width { enabled: !souris.pressed; NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
        }
        Kirigami.Icon { x: 8; anchors.verticalCenter: parent.verticalCenter; width: 18; height: 18; source: c.icone; isMask: true; color: "#1c1e26" }
    }
    MouseArea {
        id: souris
        anchors.fill: parent
        function v(x) { return Math.max(0, Math.min(1, (x - height / 2) / (width - height))); }
        property bool surIcone: false
        onPressed: e => { surIcone = e.x < height; if (!surIcone) c.regle(v(e.x)); }
        onPositionChanged: e => { if (pressed && (!surIcone || e.x > height)) { surIcone = false; c.regle(v(e.x)); } }
        onClicked: if (surIcone) c.icone_cliquee()
        onWheel: w => c.regle(Math.max(0, Math.min(1, c.valeur + (w.angleDelta.y > 0 ? .05 : -.05))))
    }
    activeFocusOnTab: true
    Keys.onRightPressed: regle(Math.min(1, valeur + .05))
    Keys.onLeftPressed: regle(Math.max(0, valeur - .05))
    Accessible.role: Accessible.Slider; Accessible.name: nom
}
