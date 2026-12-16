import QtQuick
import QtQuick.Layouts
import org.kde.plasma.private.brightnesscontrolplugin as Lum
import org.kde.plasma.components as PC3
ColumnLayout {
    id: l
    required property var centre
    readonly property bool montrer: ctrl.isBrightnessAvailable
    spacing: 7
    Lum.ScreenBrightnessControl { id: ctrl; isSilent: true }
    PC3.Label { text: l.centre.t("Brightness", "Luminosité", "明るさ"); font.weight: Font.DemiBold }
    Repeater {
        model: ctrl.displays
        Curseur {
            required property var model
            Layout.fillWidth: true
            nom: model.label ?? ""
            valeur: model.maxBrightness > 0 ? model.brightness / model.maxBrightness : 0
            icone: "brightness-high-symbolic"
            onRegle: v => ctrl.setBrightness(model.displayName, Math.max(1, Math.round(v * model.maxBrightness)))
        }
    }
}
