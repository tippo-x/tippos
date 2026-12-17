import QtQuick
import QtQuick.Effects
import QtQuick.Shapes

// Le verre des trois écrans. Le fond est déjà flou : une teinte, un reflet en haut, un liseré fin et une ombre large.
Item {
    id: v
    property real rayon: Math.min(width, height) / 2
    property bool accent: false
    property real lumiere: 0                        // survol, appui
    readonly property real trait: Math.max(0.75, 1 / Screen.devicePixelRatio)

    RectangularShadow {
        anchors.fill: parent
        offset: Qt.vector2d(0, 14 * Commun.u)
        blur: 40 * Commun.u
        radius: v.rayon
        color: Qt.rgba(0, 0, 0.08, 0.32)
        cached: true
    }
    Rectangle {
        anchors.fill: parent
        radius: v.rayon
        color: Qt.rgba(0.15, 0.15, 0.26, 0.34)
        opacity: v.accent ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 120 } }
    }
    Rectangle {
        anchors.fill: parent
        radius: v.rayon
        opacity: v.accent ? 1 : 0
        gradient: Gradient {
            GradientStop { position: 0; color: "#6a8dff" }
            GradientStop { position: 1; color: "#4f6dff" }
        }
        Behavior on opacity { NumberAnimation { duration: 120 } }
    }
    Rectangle {
        anchors.fill: parent
        radius: v.rayon
        color: "#ffffff"
        opacity: v.lumiere
        Behavior on opacity { NumberAnimation { duration: 120 } }
    }
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1
            fillRule: ShapePath.OddEvenFill
            fillGradient: LinearGradient {
                y1: 0; y2: v.height
                GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0.30) }
                GradientStop { position: 0.35; color: Qt.rgba(1, 1, 1, 0.15) }
                GradientStop { position: 1; color: Qt.rgba(1, 1, 1, 0.13) }
            }
            PathRectangle { width: v.width; height: v.height; radius: v.rayon }
            PathRectangle { x: v.trait; y: v.trait; width: v.width - 2 * v.trait; height: v.height - 2 * v.trait; radius: v.rayon - v.trait }
        }
    }
}
