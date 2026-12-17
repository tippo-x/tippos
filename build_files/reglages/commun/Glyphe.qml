// TippOS : petit dessin au trait, 1,9 px pour 24 (un chevron, si rien d'autre n'est demandé)
import QtQuick
import QtQuick.Shapes
import org.kde.kirigami as Kirigami

Item {
    id: glyphe
    property real taille: 20
    property bool retour: false
    property string trace: "m9.5 6 6 6-6 6"
    property real trait: 1.9
    implicitWidth: taille
    implicitHeight: taille
    Shape {
        width: 24
        height: 24
        anchors.centerIn: parent
        scale: glyphe.width / 24
        rotation: glyphe.retour !== glyphe.LayoutMirroring.enabled && glyphe.trace.startsWith("m9.5") ? 180 : 0
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: Kirigami.Theme.textColor
            strokeWidth: glyphe.trait
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: glyphe.trace }
        }
    }
}
