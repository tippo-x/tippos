import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami
// Page « Performances » : les trois profils d'énergie du système (net.hadess.PowerProfiles), un seul actif à la fois.
// Les noms viennent du démon ; un profil que le PC ne propose pas n'est pas montré.
ColumnLayout {
    id: p
    required property var centre
    spacing: 12
    property string actif: ""
    property string propose: ""
    function cmd(v) { return "busctl " + v + " net.hadess.PowerProfiles /net/hadess/PowerProfiles net.hadess.PowerProfiles "; }
    readonly property var profils: [
        { id: "power-saver", icone: "ampoule", titre: centre.t("Power saver", "Économie", "省電力"), phrase: centre.t("Longer battery life and a quieter PC", "Pour tenir plus longtemps, tout en silence", "バッテリーが長持ち、動作も静かに") },
        { id: "balanced", icone: "reglages", titre: centre.t("Balanced", "Équilibré", "バランス"), phrase: centre.t("The right pace for everyday use", "Le bon rythme pour tous les jours", "ふだん使いにちょうどいい速さ") },
        { id: "performance", icone: "compteur", titre: centre.t("Performance", "Performances", "パフォーマンス"), phrase: centre.t("Full speed for games and heavy work", "Toute la puissance pour les jeux et les gros travaux", "ゲームや重い作業に全力で") }
    ]
    function lire() { d.connectSource(cmd("get-property") + "Profiles"); d.connectSource(cmd("get-property") + "ActiveProfile"); }
    function choisir(id) { actif = id; d.connectSource(cmd("set-property") + "ActiveProfile s " + id); }
    Component.onCompleted: lire()
    Connections { target: p.centre; function onExpandedChanged() { if (p.centre.expanded) p.lire(); } }
    P5Support.DataSource {
        id: d; engine: "executable"
        onNewData: (s, r) => {
            disconnectSource(s);
            const o = (r.stdout || "").trim();
            if (s.endsWith("ActiveProfile")) { if (o.startsWith("s ")) p.actif = o.slice(3, -1); }
            else if (s.endsWith("Profiles")) p.propose = o;
            else if (r["exit code"] !== 0) p.lire();
        }
    }

    RowLayout {
        Layout.fillWidth: true; spacing: 8
        Bouton { plein: false; nom: "retour"; taille: 20; bulle: p.centre.t("Back", "Retour", "戻る"); onClicked: p.centre.page = "" }
        Texte { Layout.fillWidth: true; text: p.centre.t("Performance", "Performances", "パフォーマンス"); px: 17; font.weight: 700; elide: Text.ElideRight }
    }
    Carte {
        Layout.fillWidth: true
        bord: 6; ecart: 0
        Repeater {
            model: p.profils
            Item {
                id: r
                required property var modelData
                readonly property bool choisi: p.actif === modelData.id
                Layout.fillWidth: true
                visible: p.propose.includes('"' + modelData.id + '"')
                Layout.preferredHeight: visible ? Math.max(58, ligne.implicitHeight + 20) : 0
                Rectangle { anchors.fill: parent; radius: 14; color: Kirigami.Theme.textColor; opacity: z.containsMouse ? .08 : 0; Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } } }
                RowLayout {
                    id: ligne
                    anchors { left: parent.left; right: parent.right; leftMargin: 10; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    spacing: 13
                    Rectangle {
                        Layout.preferredWidth: 42; Layout.preferredHeight: 42; radius: 21
                        color: r.choisi ? "transparent" : Qt.alpha(Kirigami.Theme.textColor, .12)
                        gradient: r.choisi ? fond : null
                        Gradient { id: fond; GradientStop { position: 0; color: "#6a8dff" } GradientStop { position: 1; color: "#4f6dff" } }
                        Icone { anchors.centerIn: parent; nom: r.modelData.icone; taille: 21; color: r.choisi ? "white" : Kirigami.Theme.textColor }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true; spacing: 1
                        Texte { Layout.fillWidth: true; text: r.modelData.titre; px: 15; font.weight: 650; wrapMode: Text.Wrap }
                        Texte { Layout.fillWidth: true; text: r.modelData.phrase; px: 13; second: true; wrapMode: Text.Wrap }
                    }
                    Icone { nom: "coche"; taille: 20; opacity: r.choisi ? 1 : 0; Layout.alignment: Qt.AlignVCenter }
                }
                MouseArea {
                    id: z; anchors.fill: parent; hoverEnabled: true; onClicked: p.choisir(r.modelData.id)
                    activeFocusOnTab: true
                    Accessible.role: Accessible.RadioButton; Accessible.name: r.modelData.titre; Accessible.description: r.modelData.phrase
                    Accessible.checkable: true; Accessible.checked: r.choisi; Accessible.onPressAction: p.choisir(r.modelData.id)
                    Keys.onPressed: ev => { if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter || ev.key === Qt.Key_Space) { p.choisir(r.modelData.id); ev.accepted = true; } }
                    Rectangle { visible: z.activeFocus; anchors { fill: parent; margins: -2 } radius: 14; color: "transparent"; border { width: 2; color: Kirigami.Theme.highlightColor } }
                }
            }
        }
    }
    Texte {
        Layout.fillWidth: true; Layout.leftMargin: 4; Layout.rightMargin: 4
        visible: p.propose === ""
        text: p.centre.t("Power profiles aren't available on this computer.", "Les profils d’énergie ne sont pas disponibles sur cet ordinateur.", "このコンピューターでは電源プロファイルを使えません。")
        px: 13; second: true; wrapMode: Text.Wrap
    }
}
