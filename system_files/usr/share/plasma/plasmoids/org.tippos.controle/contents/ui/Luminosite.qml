import QtQuick
import QtQuick.Layouts
import org.kde.plasma.private.brightnesscontrolplugin as Lum
Carte {
    id: l
    required property var centre
    readonly property bool montrer: ctrl.isBrightnessAvailable
    readonly property string titre: centre.t("Brightness", "Luminosité", "明るさ")
    Lum.ScreenBrightnessControl { id: ctrl; isSilent: true }
    Repeater {
        id: ecrans
        model: ctrl.displays
        ColumnLayout {
            id: un
            required property var model
            readonly property real valeur: model.maxBrightness > 0 ? model.brightness / model.maxBrightness : 0
            Layout.fillWidth: true
            spacing: 4
            Entete { nom: ecrans.count > 1 && un.model.label ? un.model.label : l.titre; valeur: un.valeur }
            Curseur {
                Layout.fillWidth: true
                nom: l.titre + " " + (un.model.label ?? "")
                valeur: un.valeur
                icone: "soleil"
                onRegle: v => ctrl.setBrightness(un.model.displayName, Math.max(1, Math.round(v * un.model.maxBrightness)))
            }
        }
    }
}
