import QtQuick
import QtQuick.Layouts
import org.kde.plasma.private.volume as PA
import org.kde.plasma.components as PC3
import org.kde.kirigami as Kirigami
ColumnLayout {
    id: s
    required property var centre
    readonly property var sortie: PA.PreferredDevice.sink
    readonly property real maxi: 65536
    spacing: 7
    RowLayout {
        PC3.Label { text: s.centre.t("Sound", "Son", "サウンド"); font.weight: Font.DemiBold }
        Item { Layout.fillWidth: true }
        PC3.ToolButton { text: s.sortie ? s.sortie.description : ""; font: Kirigami.Theme.smallFont; opacity: .75; Layout.maximumWidth: 240; onClicked: s.centre.ouvrir("kcm_pulseaudio") }
    }
    Curseur {
        Layout.fillWidth: true
        nom: s.centre.t("Volume", "Volume", "音量")
        valeur: s.sortie && !s.sortie.muted ? s.sortie.volume / s.maxi : 0
        icone: !s.sortie || s.sortie.muted || valeur === 0 ? "audio-volume-muted-symbolic" : valeur < .34 ? "audio-volume-low-symbolic" : valeur < .67 ? "audio-volume-medium-symbolic" : "audio-volume-high-symbolic"
        onRegle: v => { if (s.sortie) { s.sortie.muted = false; s.sortie.volume = Math.round(v * s.maxi); } }
        onIcone_cliquee: if (s.sortie) s.sortie.muted = !s.sortie.muted
    }
}
