import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import QtQuick.Window
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: centre
    preferredRepresentation: compactRepresentation
    preloadFullRepresentation: true            // prêt avant le premier clic
    switchWidth: 200; switchHeight: 200
    Plasmoid.icon: "tippos-controle-symbolic"
    toolTipMainText: t("Control Center", "Centre de contrôle", "コントロールセンター"); toolTipSubText: ""
    readonly property string langue: Qt.locale().name.slice(0, 2)
    function t(en, fr, ja) { return langue === "fr" ? fr : langue === "ja" ? ja : en; }
    property string page: ""                    // "" = le centre ; "perf" = la page des profils d'énergie
    function lancer(c) { exec.connectSource(c); }
    function ouvrir(kcm) { lancer("systemsettings " + kcm); expanded = false; }
    P5Support.DataSource { id: exec; engine: "executable"; onNewData: s => disconnectSource(s) }

    // Panneau à 12 px sous la barre et 14 px du bord ; plus large avec le grand texte de « Confort »
    Detache { id: detache; contenu: centre.fullRepresentationItem; bouton: centre.compactRepresentationItem; largeur: Math.round(340 * Math.max(1, Math.min(1.5, Kirigami.Theme.defaultFont.pointSize / 10))) + 40 }
    onExpandedChanged: () => { if (centre.expanded) detache.placer(); }

    compactRepresentation: MouseArea {
        id: b
        hoverEnabled: true
        Layout.minimumWidth: height * 1.06
        property bool etait: false
        onPressed: etait = centre.expanded
        onClicked: centre.expanded = !etait
        // Clavier et lecteur d'écran : un vrai bouton (Tab, Entrée, Espace), avec un nom et un anneau de focus
        activeFocusOnTab: true
        Accessible.role: Accessible.Button
        Accessible.name: centre.t("Control Center", "Centre de contrôle", "コントロールセンター")
        Accessible.description: centre.t("Network, sound, brightness and quick settings", "Réseau, son, luminosité et réglages rapides", "ネットワーク、サウンド、明るさ、クイック設定")
        Accessible.onPressAction: centre.expanded = !centre.expanded
        Keys.onPressed: ev => { if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter || ev.key === Qt.Key_Space) { centre.expanded = !centre.expanded; ev.accepted = true; } }
        Rectangle { anchors { fill: parent; margins: 3 } radius: height / 2; color: Kirigami.Theme.textColor; opacity: centre.expanded ? .18 : b.containsMouse ? .12 : 0; Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } } }
        Rectangle { visible: b.activeFocus; anchors { fill: parent; margins: 2 } radius: height / 2; color: "transparent"; border { width: 2; color: Kirigami.Theme.highlightColor } }
        Kirigami.Icon { anchors.centerIn: parent; width: 18; height: 18; source: "tippos-controle-symbolic"; isMask: true; color: Kirigami.Theme.textColor }
    }

    fullRepresentation: Item {
        id: plein
        readonly property var ref: centre
        // Le verre du thème a déjà sa marge : on la complète à 20 px.
        readonly property int marge: Math.max(0, 20 - detache.margeG)
        readonly property int hauteur: Math.min((centre.page === "" ? col.implicitHeight : pagePerf.implicitHeight) + 2 * marge, Screen.height - 84)
        Layout.preferredWidth: detache.largeurUtile; Layout.minimumWidth: detache.largeurUtile; Layout.maximumWidth: detache.largeurUtile
        Layout.preferredHeight: hauteur; Layout.minimumHeight: hauteur; Layout.maximumHeight: hauteur
        Connections { target: centre; function onExpandedChanged() { if (!centre.expanded) { vue.contentY = 0; centre.page = ""; } } }

        // Chaque bloc est isolé : si une interface privée de Plasma change, seul ce bloc disparaît.
        component Bloc: Loader {
            property string fichier
            property var plus: ({})
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
            visible: status === Loader.Ready && item.montrer !== false
            Component.onCompleted: setSource(fichier, Object.assign({ centre: plein.ref }, plus))
        }
        Flickable {
            id: vue
            anchors { fill: parent; margins: plein.marge }
            contentWidth: width; contentHeight: centre.page === "" ? col.implicitHeight : pagePerf.implicitHeight
            interactive: contentHeight > height + 1
            clip: interactive
            boundsBehavior: Flickable.StopAtBounds
            ColumnLayout {
                id: col
                visible: centre.page === ""
                opacity: visible ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic } }
                width: vue.width
                spacing: 12
                Carte {
                    Layout.fillWidth: true
                    bord: 6; ecart: 0
                    Bloc { fichier: "Reseau.qml" }
                    Bloc { fichier: "Bluetooth.qml" }
                    Bloc { fichier: "Action.qml"; plus: ({ nom: "perf", compacte: false, titre: centre.t("Performance", "Performances", "パフォーマンス"), detail: centre.t("For games and heavy work", "Pour les jeux et les gros travaux", "ゲームや重い作業向け"), icone: "compteur" }) }
                }
                RowLayout {
                    Layout.fillWidth: true; Layout.topMargin: 6; Layout.bottomMargin: 4
                    spacing: 4; uniformCellSizes: true
                    Tuile {
                        Layout.fillWidth: true; Layout.alignment: Qt.AlignTop
                        compacte: true; ronde: true
                        titre: centre.t("Dark mode", "Mode sombre", "ダークモード"); icone: "lune"
                        actif: Kirigami.ColorUtils.brightnessForColor(Kirigami.Theme.backgroundColor) === Kirigami.ColorUtils.Dark
                        onBascule: centre.lancer("/usr/libexec/tippos/apparence " + (actif ? "clair" : "sombre"))
                    }
                    Bloc { fichier: "NePasDeranger.qml" }
                    Bloc { fichier: "Action.qml"; plus: ({ nom: "nuit", ronde: true, titre: centre.t("Night light", "Lumière douce", "夜間モード"), icone: "ampoule" }) }
                    Bloc { fichier: "Action.qml"; plus: ({ nom: "eveil", ronde: true, titre: centre.t("Stay awake", "Rester éveillé", "スリープ防止"), icone: "tasse" }) }
                }
                Bloc { fichier: "Luminosite.qml" }
                Bloc { fichier: "Son.qml" }
                Bloc { fichier: "Musique.qml" }
                // Deux gestes courants, puis les réglages en retrait
                RowLayout {
                    Layout.fillWidth: true; Layout.topMargin: 4; spacing: 8
                    Bouton { Layout.fillWidth: true; Layout.preferredWidth: 1; nom: "camera"; text: centre.t("Capture", "Capture", "画面を撮影"); onClicked: { centre.expanded = false; centre.lancer("spectacle -r"); } }
                    Bouton { Layout.fillWidth: true; Layout.preferredWidth: 1; nom: "filmer"; text: centre.t("Record", "Filmer", "録画"); onClicked: { centre.expanded = false; centre.lancer("spectacle -R r"); } }
                    Bouton { plein: false; nom: "reglages"; taille: 20; bulle: centre.t("Settings", "Réglages", "設定"); onClicked: centre.ouvrir("") }
                }
            }
            Performances { id: pagePerf; centre: plein.ref; width: vue.width; visible: centre.page === "perf" }
        }
    }
}
