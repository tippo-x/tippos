import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PC3
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: centre
    preferredRepresentation: compactRepresentation
    switchWidth: 200; switchHeight: 200
    Plasmoid.icon: "tippos-controle-symbolic"
    toolTipMainText: t("Control Center", "Centre de contrôle", "コントロールセンター"); toolTipSubText: ""
    readonly property string langue: Qt.locale().name.slice(0, 2)
    function t(en, fr, ja) { return langue === "fr" ? fr : langue === "ja" ? ja : en; }
    function lancer(c) { exec.connectSource(c); }
    function ouvrir(kcm) { lancer("systemsettings " + kcm); expanded = false; }
    P5Support.DataSource { id: exec; engine: "executable"; onNewData: s => disconnectSource(s) }

    compactRepresentation: MouseArea {
        id: b
        hoverEnabled: true
        Layout.minimumWidth: height * 1.2
        property bool etait: false
        onPressed: etait = centre.expanded
        onClicked: centre.expanded = !etait
        Rectangle { anchors { fill: parent; margins: 3 } radius: 8; color: Kirigami.Theme.textColor; opacity: centre.expanded ? .18 : b.containsMouse ? .12 : 0 }
        Kirigami.Icon { anchors.centerIn: parent; width: 17; height: 17; source: "tippos-controle-symbolic"; isMask: true; color: Kirigami.Theme.textColor }
    }

    fullRepresentation: Item {
        id: plein
        Layout.preferredWidth: 372; Layout.minimumWidth: 372; Layout.maximumWidth: 372
        Layout.preferredHeight: col.implicitHeight + 12; Layout.minimumHeight: Layout.preferredHeight; Layout.maximumHeight: Layout.preferredHeight
        readonly property var ref: centre
        // Chaque bloc est isolé : si une interface privée de Plasma change, seul ce bloc disparaît.
        component Bloc: Loader {
            property string fichier
            property var plus: ({})
            Layout.fillWidth: true
            visible: status === Loader.Ready && item.montrer !== false
            Component.onCompleted: setSource(fichier, Object.assign({ centre: plein.ref }, plus))
        }
        component Lien: Rectangle {
            id: lien
            property string icone
            property string texte
            signal clique()
            radius: 15; implicitHeight: 30; implicitWidth: r.implicitWidth + 20
            color: Qt.alpha(Kirigami.Theme.textColor, z1.containsMouse ? .12 : 0)
            RowLayout { id: r; anchors.centerIn: parent; spacing: 7
                Kirigami.Icon { implicitWidth: 16; implicitHeight: 16; source: lien.icone; isMask: true; color: Kirigami.Theme.textColor }
                PC3.Label { text: lien.texte } }
            MouseArea { id: z1; anchors.fill: parent; hoverEnabled: true; onClicked: lien.clique() }
        }
        ColumnLayout {
            id: col
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 6 }
            spacing: 10
            RowLayout { Layout.fillWidth: true; spacing: 10; uniformCellSizes: true
                Bloc { fichier: "Reseau.qml" }
                Bloc { fichier: "Bluetooth.qml" }
            }
            RowLayout { Layout.fillWidth: true; spacing: 10; uniformCellSizes: true
                Tuile {
                    Layout.fillWidth: true; compacte: true
                    titre: centre.t("Dark mode", "Mode sombre", "ダークモード"); icone: "weather-clear-night-symbolic"
                    actif: Kirigami.ColorUtils.brightnessForColor(Kirigami.Theme.backgroundColor) === Kirigami.ColorUtils.Dark
                    onBascule: centre.lancer("/usr/libexec/tippos/apparence " + (actif ? "clair" : "sombre"))
                }
                Bloc { fichier: "NePasDeranger.qml" }
            }
            RowLayout { Layout.fillWidth: true; spacing: 10; uniformCellSizes: true
                Bloc { fichier: "Action.qml"; plus: ({ nom: "nuit", titre: centre.t("Night light", "Lumière douce", "夜間モード"), icone: "redshift-status-on-symbolic" }) }
                Bloc { fichier: "Action.qml"; plus: ({ nom: "eveil", titre: centre.t("Stay awake", "Rester éveillé", "スリープしない"), icone: "caffeine-cup-full-symbolic" }) }
            }
            Bloc { fichier: "Action.qml"; plus: ({ nom: "perf", titre: centre.t("Performance", "Performances", "パフォーマンス"), detail: centre.t("For games and heavy work", "Pour les jeux et les gros travaux", "ゲームや重い作業向け"), icone: "speedometer-symbolic" }) }
            Bloc { fichier: "Luminosite.qml" }
            Bloc { fichier: "Son.qml" }
            Bloc { fichier: "Musique.qml" }
            RowLayout { Layout.fillWidth: true; spacing: 2
                Lien { icone: "camera-photo-symbolic"; texte: centre.t("Screenshot", "Capture", "スクリーンショット"); onClique: { centre.expanded = false; centre.lancer("spectacle -r"); } }
                Lien { icone: "media-record-symbolic"; texte: centre.t("Record", "Filmer", "録画"); onClique: { centre.expanded = false; centre.lancer("spectacle -R r"); } }
                Item { Layout.fillWidth: true }
                Lien { icone: "settings-configure-symbolic"; texte: centre.t("Settings", "Réglages", "設定"); onClique: centre.ouvrir("") }
            }
        }
    }
}
