import QtQuick
import QtQuick.Effects
import QtQuick.Shapes

// Le verre des trois écrans : une teinte, un reflet en haut, un liseré fin et une ombre large. Avec « fond » (déjà flou), ses couleurs
// ressortent au travers ; sans lui (fond dessiné par un autre programme), la teinte seule s'en approche.
Item {
    id: v
    property real rayon: Math.min(width, height) / 2
    property bool accent: false
    property Item fond
    property color voile: fond ? Qt.rgba(28 / 255, 28 / 255, 48 / 255, 0.46) : Qt.rgba(0.11, 0.11, 0.26, 0.36)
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
    Loader {
        anchors.fill: parent
        active: v.fond !== null && GraphicsInfo.api !== GraphicsInfo.Software
        visible: !v.accent
        sourceComponent: Item {
            ShaderEffectSource {
                id: morceau
                anchors.fill: parent
                visible: false
                sourceItem: v.fond
                sourceRect: { Commun.place; const p = v.mapToItem(v.fond, 0, 0); return Qt.rect(p.x, p.y, v.width, v.height); }
                textureSize: Qt.size(Math.ceil(v.width / 4), Math.ceil(v.height / 4))
            }
            Rectangle { id: forme; anchors.fill: parent; radius: v.rayon; visible: false; layer.enabled: true }
            MultiEffect {
                anchors.fill: parent
                source: morceau
                autoPaddingEnabled: false
                saturation: 0.8
                maskEnabled: true
                maskSource: forme
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1
            }
        }
    }
    Rectangle {
        anchors.fill: parent
        radius: v.rayon
        color: v.voile
        opacity: v.accent ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration * 1.2 } }
    }
    Rectangle {
        anchors.fill: parent
        radius: v.rayon
        opacity: v.accent ? 1 : 0
        gradient: Gradient {
            GradientStop { position: 0; color: "#6a8dff" }
            GradientStop { position: 1; color: "#4f6dff" }
        }
        Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration * 1.2 } }
    }
    Rectangle {
        anchors.fill: parent
        radius: v.rayon
        color: "#ffffff"
        opacity: v.lumiere
        Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration * 1.2 } }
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
