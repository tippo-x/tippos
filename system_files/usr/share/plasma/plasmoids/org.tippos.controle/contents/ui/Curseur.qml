import QtQuick
import QtQuick.Window
import org.kde.kirigami as Kirigami
// Curseur fin : pictogramme à gauche dans la partie remplie, bouton blanc précis. Cible de 32 px, piste de 24.
Item {
    id: c
    property real valeur: 0            // 0..1
    property string icone
    property string nom
    signal regle(real v)
    signal icone_cliquee()
    implicitHeight: 32
    readonly property int tete: 28                       // place du pictogramme
    readonly property real borne: Math.max(0, Math.min(1, valeur))
    readonly property real course: Math.max(1, width - tete - bouton.width - 2)
    readonly property bool clair: Kirigami.Theme.textColor.hslLightness < .5
    Rectangle {
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
        height: 24; radius: 12
        color: Qt.alpha(Kirigami.Theme.textColor, c.clair ? .12 : .13)
        Rectangle {
            height: parent.height; radius: 12
            width: bouton.x + bouton.width + 2
            gradient: Gradient { GradientStop { position: 0; color: "#6a8dff" } GradientStop { position: 1; color: "#4f6dff" } }
            opacity: c.borne > 0 ? 1 : 0
            Behavior on opacity { enabled: c.Window.active; NumberAnimation { duration: Kirigami.Units.shortDuration } }
        }
        Icone { x: 7; anchors.verticalCenter: parent.verticalCenter; taille: 16; nom: c.icone; color: c.borne > 0 ? "white" : Kirigami.Theme.textColor }
        Image { anchors { centerIn: bouton; verticalCenterOffset: 1 } width: 30; height: 30; source: "../icones/ombre.svg"; sourceSize: Qt.size(30, 30) }
        Rectangle {
            id: bouton
            width: 20; height: 20; radius: 10; y: 2
            x: c.tete + c.course * c.borne
            color: "white"
            scale: souris.pressed && !souris.surIcone ? 1.1 : 1
            Behavior on x { enabled: !souris.pressed && c.Window.active; NumberAnimation { duration: Kirigami.Units.shortDuration; easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: Kirigami.Units.shortDuration } }
        }
        Rectangle { anchors { fill: parent; margins: -3 } radius: height / 2; color: "transparent"; border { width: 2; color: "#6a8dff" } visible: c.activeFocus }
    }
    MouseArea {
        id: souris
        anchors.fill: parent
        hoverEnabled: true
        function v(x) { return Math.max(0, Math.min(1, (x - c.tete - bouton.width / 2) / c.course)); }
        property bool surIcone: false
        onPressed: e => { surIcone = e.x < c.tete - 2; if (!surIcone) c.regle(v(e.x)); }
        onPositionChanged: e => { if (pressed && (!surIcone || e.x > c.tete)) { surIcone = false; c.regle(v(e.x)); } }
        onClicked: if (surIcone) c.icone_cliquee()
        onWheel: w => c.regle(Math.max(0, Math.min(1, c.valeur + (w.angleDelta.y > 0 ? .05 : -.05))))
    }
    activeFocusOnTab: true
    Keys.onRightPressed: regle(Math.min(1, valeur + .05))
    Keys.onLeftPressed: regle(Math.max(0, valeur - .05))
    // Lues par le lecteur d'écran
    readonly property int value: Math.round(borne * 100)
    readonly property int minimumValue: 0
    readonly property int maximumValue: 100
    readonly property int stepSize: 5
    Accessible.role: Accessible.Slider; Accessible.name: nom; Accessible.focusable: true
    Accessible.onIncreaseAction: regle(Math.min(1, valeur + .05)); Accessible.onDecreaseAction: regle(Math.max(0, valeur - .05))
}
