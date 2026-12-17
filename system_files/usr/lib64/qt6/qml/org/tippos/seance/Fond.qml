import QtQuick
import QtQuick.Effects
import org.kde.kirigami as Kirigami

// Le fond d'écran flou et un peu assombri, qui apparaît en fondu quand on s'apprête à taper. L'image est réduite au quart
// avant d'être floutée, et tout reste en mémoire : rien n'est recalculé ensuite.
Item {
    id: f
    property Item source
    property bool actif: true
    property real teinte: Commun.clair ? 0.46 : 0.34
    readonly property bool dessinable: GraphicsInfo.api !== GraphicsInfo.Software
    opacity: actif ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: Kirigami.Units.longDuration > 1 ? 320 : 0; easing.type: Easing.InOutQuad } }

    ShaderEffectSource {
        id: petit
        width: Math.ceil(f.width / 4); height: Math.ceil(f.height / 4)
        sourceItem: f.dessinable ? f.source : null
        textureSize: Qt.size(width, height)
        hideSource: false
        visible: false
    }
    MultiEffect {
        width: petit.width; height: petit.height
        transformOrigin: Item.TopLeft
        scale: 4
        source: petit
        visible: f.dessinable && f.source !== null
        autoPaddingEnabled: false
        blurEnabled: true
        blurMax: 64
        blur: 0.65
        saturation: Commun.clair ? 0.5 : 0.25
    }
    Rectangle { anchors.fill: parent; color: Qt.rgba(8 / 255, 8 / 255, (Commun.clair ? 64 : 24) / 255, f.dessinable ? f.teinte : 0.6) }
}
