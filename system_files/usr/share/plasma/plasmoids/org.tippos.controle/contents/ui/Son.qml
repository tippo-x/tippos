import QtQuick
import QtQuick.Layouts
import org.kde.plasma.private.volume as PA
import org.kde.kirigami as Kirigami
Carte {
    id: s
    required property var centre
    readonly property var sortie: PA.PreferredDevice.sink
    readonly property real maxi: 65536
    readonly property real valeur: sortie && !sortie.muted ? sortie.volume / maxi : 0
    ecart: 4
    // « Audio interne Stéréo analogique » est le nom du pilote : on dit « Haut-parleurs ». Les autres noms (casque USB, écran HDMI…) restent tels quels.
    function nomSimple(d: string): string {
        if (/^(Audio interne|Built-in Audio|内蔵オーディオ)\s+(Stéréo analogique|Analog Stereo|アナログ ?ステレオ)$/i.test(d.trim()))
            return centre.t("Speakers", "Haut-parleurs", "スピーカー");
        return d;
    }
    Entete { nom: s.centre.t("Sound", "Son", "サウンド"); valeur: s.valeur }
    Curseur {
        Layout.fillWidth: true
        nom: s.centre.t("Volume", "Volume", "音量")
        valeur: s.valeur
        icone: s.valeur === 0 ? "son-0" : s.valeur < .5 ? "son-1" : "son-2"
        onRegle: v => { if (s.sortie) { s.sortie.muted = false; s.sortie.volume = Math.round(v * s.maxi); } }
        onIcone_cliquee: if (s.sortie) s.sortie.muted = !s.sortie.muted
    }
    // La sortie utilisée : ouvre ses réglages
    Item {
        Layout.fillWidth: true
        visible: s.sortie !== null && appareil.text !== ""
        implicitHeight: Math.max(28, appareil.implicitHeight + 8)
        Texte { id: appareil; anchors { left: parent.left; right: vers.left; rightMargin: 8; verticalCenter: parent.verticalCenter } text: s.nomSimple(s.sortie ? s.sortie.description : "");  px: 13; opacity: z.containsMouse ? .95 : clair ? .72 : .8; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight }
        Icone { id: vers; nom: "chevron"; taille: 16; opacity: z.containsMouse ? .8 : .58; anchors { right: parent.right; rightMargin: -3; verticalCenter: parent.verticalCenter } }
        MouseArea {
            id: z; anchors.fill: parent; hoverEnabled: true; onClicked: s.centre.ouvrir("kcm_pulseaudio")
            activeFocusOnTab: true
            Accessible.role: Accessible.Button
            Accessible.name: appareil.text !== "" ? appareil.text : s.centre.t("Sound output", "Sortie du son", "サウンド出力")
            Accessible.description: s.centre.t("Open sound settings", "Ouvrir les réglages du son", "サウンド設定を開く")
            Accessible.onPressAction: s.centre.ouvrir("kcm_pulseaudio")
            Keys.onPressed: ev => { if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter || ev.key === Qt.Key_Space) { s.centre.ouvrir("kcm_pulseaudio"); ev.accepted = true; } }
            Rectangle { visible: z.activeFocus; anchors { fill: parent; margins: -2 } radius: 8; color: "transparent"; border { width: 2; color: Kirigami.Theme.highlightColor } }
        }
    }
}
