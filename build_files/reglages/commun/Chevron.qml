// TippOS : chevron au trait, 1,9 px pour 24
import QtQuick
import QtQuick.Shapes
import org.kde.kirigami as Kirigami

Item {
    id: chevron
    property real taille: 20
    property bool retour: false
    implicitWidth: taille
    implicitHeight: taille
    Shape {
        width: 24
        height: 24
        anchors.centerIn: parent
        scale: chevron.width / 24
        rotation: chevron.retour !== chevron.LayoutMirroring.enabled ? 180 : 0
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: Kirigami.Theme.textColor
            strokeWidth: 1.9
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: "m9.5 6 6 6-6 6" }
        }
    }
}
