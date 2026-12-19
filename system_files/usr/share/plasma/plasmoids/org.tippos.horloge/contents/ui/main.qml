import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.clock as PlasmaClock
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami
import "Formats.js" as F

PlasmoidItem {
    id: appli
    preferredRepresentation: compactRepresentation
    preloadFullRepresentation: true            // prêt avant le premier clic
    switchWidth: 200; switchHeight: 200
    Plasmoid.icon: "preferences-system-time"
    readonly property var loc: Qt.locale()
    function t(en, fr, ja) { const l = F.langue(loc); return l === "fr" ? fr : l === "ja" ? ja : en; }
    function reglages() { expanded = false; KCM.KCMLauncher.openSystemSettings("kcm_clock"); }

    // L'horloge de Plasma : se réveille à la minute exacte, suit les changements d'heure, de fuseau et la sortie de veille
    PlasmaClock.Clock { id: horloge }
    readonly property date maintenant: horloge.dateTime
    toolTipMainText: maintenant.toLocaleDateString(loc, Locale.LongFormat); toolTipSubText: F.heure(maintenant, loc)
    // Le lecteur d'écran dit l'heure ET la date, dans le nom : « 14:32, vendredi 19 décembre 2026 » (le conteneur de la barre reprend ce nom, pas celui du bouton)
    readonly property string annonce: F.heure(maintenant, loc) + (loc.name.startsWith("ja") ? "、" : ", ") + maintenant.toLocaleDateString(loc, Locale.LongFormat)
    Accessible.role: Accessible.Button; Accessible.name: annonce

    Plasmoid.contextualActions: [
        PlasmaCore.Action { text: appli.t("Date and time settings", "Régler la date et l’heure", "日付と時刻の設定"); icon.name: "preferences-system-time"; onTriggered: appli.reglages() }
    ]
    // Le grand texte de « Confort » agrandit tout le calendrier, tant qu'il tient dans l'écran
    readonly property real echelle: Math.max(1, Math.min(1.5, Kirigami.Theme.defaultFont.pointSize / 10, (Screen.height - 84) / 400))
    Detache { id: detachement; contenu: appli.fullRepresentationItem; bouton: appli.compactRepresentationItem; largeur: Math.round(344 * appli.echelle) }
    onExpandedChanged: if (appli.expanded) { detachement.placer(); if (fullRepresentationItem) fullRepresentationItem.ouvrir(); }

    compactRepresentation: MouseArea {
        id: b
        hoverEnabled: true
        readonly property bool debout: Plasmoid.formFactor === PlasmaCore.Types.Vertical
        Layout.minimumWidth: debout ? 0 : Math.ceil(rang.width) + 16
        Layout.minimumHeight: debout ? ligne.implicitHeight + 12 : 0
        property bool etait: false
        onPressed: etait = appli.expanded
        onClicked: appli.expanded = !etait
        Accessible.role: Accessible.Button
        Accessible.name: appli.annonce
        Accessible.description: appli.t("Opens the calendar", "Ouvre le calendrier", "カレンダーを開く")
        Accessible.onPressAction: appli.expanded = !appli.expanded
        Rectangle {
            anchors { fill: parent; topMargin: 4; bottomMargin: 4; leftMargin: 1; rightMargin: 1 }
            radius: 8; color: Kirigami.Theme.textColor
            opacity: b.pressed ? .20 : appli.expanded ? .16 : b.containsMouse ? .10 : 0
            Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
        }
        // La date et l'heure à part : les chiffres alignés élargissent aussi les espaces, la date semblait écrite trop large
        Row {
            id: rang
            anchors.centerIn: parent
            spacing: 8
        Texte { id: jour; visible: !b.debout; taille: 14; font.weight: 600; color: Kirigami.Theme.textColor; text: F.court(appli.maintenant, appli.loc) }
        Texte {
            id: ligne
            colonnes: true
            anchors.baseline: b.debout ? undefined : jour.baseline          // une date en japonais est plus haute que l'heure : même ligne de base quand même
            horizontalAlignment: Text.AlignHCenter
            taille: b.debout ? 12 : 14; font.weight: 600; color: Kirigami.Theme.textColor
            text: b.debout ? F.heure(appli.maintenant, appli.loc).replace(/[:\s]+/g, "\n") : F.heure(appli.maintenant, appli.loc)
        }
        }
    }

    fullRepresentation: Calendrier { racine: appli; detache: detachement }
}
