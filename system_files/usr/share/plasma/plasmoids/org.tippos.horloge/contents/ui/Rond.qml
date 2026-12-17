// Petit bouton rond avec un dessin au trait.
import QtQuick
import QtQuick.Shapes

MouseArea {
    id: b
    property string trace
    property string nom
    property color encre
    readonly property bool clair: encre.hslLightness < .5
    property bool discret: false               // sans fond, plus pâle : l'accès aux réglages
    implicitWidth: 32; implicitHeight: 32      // cible ; le rond visible fait 30
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    activeFocusOnTab: true
    Keys.onSpacePressed: b.clicked(null)
    Keys.onReturnPressed: b.clicked(null)
    Keys.onEnterPressed: b.clicked(null)
    Accessible.role: Accessible.Button; Accessible.name: nom; Accessible.focusable: true; Accessible.onPressAction: b.clicked(null)
    Rectangle { anchors.centerIn: parent; width: 34; height: 34; radius: 17; color: "transparent"; border { width: 2; color: "#6a8dff" } visible: b.activeFocus }
    Rectangle {
        anchors.centerIn: parent; width: 30; height: 30; radius: 15; color: b.encre
        opacity: (b.discret ? 0 : b.clair ? .08 : .10) + (b.pressed ? .12 : b.containsMouse ? .07 : 0)
    }
    Shape {
        anchors.centerIn: parent; width: 24; height: 24
        preferredRendererType: Shape.CurveRenderer
        opacity: b.discret && !b.containsMouse ? (b.clair ? .62 : .42) : 1
        ShapePath {
            strokeColor: b.encre; strokeWidth: 1.9; fillColor: "transparent"; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
            PathSvg { path: b.trace }
        }
    }
}
