"""Bulles TippOS : notifications et affichage du volume de KDE, redessinés (même programme, autre dessin).
  notifications.py <sources de plasma-workspace> <version>
Seuls le dessin, la place et le mouvement changent. Si KDE a modifié les passages visés, on s'arrête là et l'image garde l'affichage d'origine."""
import re, sys
S, V = sys.argv[1], sys.argv[2]; N = f"{S}/applets/notifications"
def lire(f): return open(f, encoding="utf-8").read()
def ecrire(f, s): open(f, "w", encoding="utf-8", newline="\n").write(s)
def changer(f, *paires):
    s = lire(f)
    for a, b in paires:
        if s.count(a) != 1: sys.exit(f"{f} a changé : {a[:70]!r} trouvé {s.count(a)} fois")
        s = s.replace(a, b)
    ecrire(f, s)
def exiger(f, *noms):                                # ce que nos dessins attendent du programme d'origine
    s = lire(f)
    for n in noms:
        if not re.search(rf"\b{n}\b", s): sys.exit(f"{f} a changé : {n!r} introuvable")

exiger(f"{N}/components/ModelInterface.qml", *"""notificationType applicationIconSource applicationName summary accessibleDescription time dismissable closable body icon urls urgency
  jobState percentage jobError suspendable killable jobDetails actionNames actionLabels hasDefaultAction hasReplyAction replyActionLabel replyPlaceholderText replySubmitButtonText replying hasPendingReply
  closeClicked dismissClicked actionInvoked replied openUrl fileActionInvoked forceActiveFocusRequested suspendJobClicked resumeJobClicked killJobClicked""".split())
exiger(f"{N}/NotificationPopup.qml", "Delegates.DelegatePopup", r"notificationItem\.dragging", r"notificationItem\.menuOpen", r"notificationItem\.modelInterface")
exiger(f"{N}/fileinfo.h", "openAction", "error")
exiger(f"{N}/thumbnailer.h", "hasPreview", "image", "size", "iconName", "busy")
exiger(f"{N}/filemenu.h", "visualParent", "visible", "actionTriggered")
exiger(f"{S}/shell/osd.cpp", "osdMaxValue", "osdValue", "osdAdditionalText", "showingProgress", "icon", "timeout", r"org\.kde\.plasma\.workspace\.osd")
exiger(f"{S}/shell/qml/Osd.qml", "OsdWindow", "OsdItem")

# ---- Le verre des bulles : « solid/dialogs/background » du thème TippOS (rayon 20, marges 14 et 16) ----
FOCUS = "    PlasmaShellWaylandIntegration::get(this)->setTakesFocus(false);\n"
for f in (f"{N}/notificationwindow.cpp", f"{S}/shell/osdwindow.cpp"):
    changer(f, (FOCUS, FOCUS + "    setBackgroundHints(SolidBackground); // TippOS\n"))

# ---- Place : 12 px sous la barre, 14 px du bord, 10 px entre deux bulles ; elles glissent quand la pile bouge ----
changer(f"{N}/global/Globals.qml",
 ("    property int popupWidth: (popupLocation & Qt.AlignHCenter) && !Kirigami.Settings.isMobile ? Kirigami.Units.gridUnit * 22 : Kirigami.Units.gridUnit * 18\n",
  "    readonly property real tipposEchelle: Math.max(.8, Kirigami.Theme.defaultFont.pointSize / 10)\n    property int popupWidth: Math.round(368 * tipposEchelle)\n"),
 ("    property int popupEdgeDistance: Kirigami.Units.gridUnit * 2\n", "    property int popupEdgeDistance: 14\n    readonly property int tipposHaut: 12\n"),
 ("    property int popupSpacing: (popupLocation & Qt.AlignHCenter) && !Kirigami.Settings.isMobile ? Kirigami.Units.smallSpacing : Kirigami.Units.gridUnit\n", "    property int popupSpacing: 10\n"),
 ("        } else {\n            y += popupEdgeDistance;\n        }\n", "        } else {\n            y += tipposHaut;\n        }\n"),
 ("                popup.y = y;\n                // If the popup isn't ready yet", "                popup.y = y;\n                popup.tipposY = y;\n                // If the popup isn't ready yet"),
 ("                popup.y = y;\n                if (popup.height > 0) {", "                popup.y = y;\n                popup.tipposY = y;\n                if (popup.height > 0) {"),
 ("visible = (popup.y + popup.height <", "visible = (popup.tipposY + popup.height <"),
 ("visible = (popup.y > screenRect.y", "visible = (popup.tipposY > screenRect.y"))
# ---- Écran : les bulles s'ouvrent sur l'écran de la souris (KWin : écran actif), pas toujours sur l'écran principal ----
changer(f"{N}/global/Globals.qml", ("import QtQml\n", "import QtQml\nimport org.kde.plasma.plasma5support as P5Support\n"))
changer(f"{N}/global/Globals.qml",
 ("    // Sorts plasmoids based on a heuristic to find a suitable plasmoid to follow when placing popups\n    function ratePlasmoids() {\n",
  """    // TippOS : l'écran actif de KWin (celui de la souris), demandé à chaque nouvelle bulle ; la bulle suit l'élément de cet écran
    property string tipposEcran: ""
    function tipposSurEcran(r) {
        const e = Qt.application.screens;
        for (let i = 0; i < e.length; i++) if (e[i].name === tipposEcran) return e[i].geometry.x === r.x && e[i].geometry.y === r.y;
        return false;
    }
    function tipposDemander() { if (Qt.application.screens.length > 1) tipposQuestion.connectSource("qdbus-qt6 org.kde.KWin /KWin activeOutputName"); }
    property var tipposQuestion: P5Support.DataSource {
        engine: "executable"
        onNewData: (source, data) => {
            disconnectSource(source);
            const n = String(data.stdout || "").trim();
            if (n !== "" && n !== globals.tipposEcran) { globals.tipposEcran = n; globals.ratePlasmoids(); }
        }
    }
    property Connections tipposQuand: Connections {
        target: globals.popupNotificationsModel
        function onRowsAboutToBeInserted() { globals.tipposDemander(); }
    }

    // Sorts plasmoids based on a heuristic to find a suitable plasmoid to follow when placing popups
    function ratePlasmoids() {
"""),
 ("            // Prefer plasmoids on primary screen\n            if (plasmoid && plasmoid.containment.screen === 0) {\n                ++score;\n            }\n",
  "            // Prefer plasmoids on primary screen, then (TippOS) the one on the pointer's screen\n            if (plasmoid && plasmoid.containment.screen === 0) {\n                ++score;\n            }\n            if (plasmoid && globals.tipposSurEcran(plasmoid.containment.screenGeometry)) score += 10;\n"))
changer(f"{N}/NotificationPopup.qml",
 ("    property int popupWidth\n", """    property int popupWidth
    property real tipposY: 0        // place visée (y peut être en train de glisser vers elle)
    Behavior on y {
        enabled: notificationPopup.visible
        NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic }
    }
"""),
 ("topMargin: notificationPopup.modelInterface.closable || notificationPopup.modelInterface.dismissable || notificationPopup.modelInterface.configurable ? -notificationPopup.topPadding : 0", "topMargin: 0"))
# Historique : mêmes icônes au trait, jamais de croix rouge
changer(f"{N}/components/HeadingButtons.qml", ('icon.name: "window-close"\n', 'icon.name: "window-close-symbolic"\n'), ('icon.name: "configure"\n', 'icon.name: "configure-symbolic"\n'))

# Barre du haut, travail en cours : anneau fin, petit chiffre au centre
changer(f"{N}/CompactRepresentation.qml", ("            thickness: 5\n", "            thickness: 2\n"))

# ---- Pièces ----
ecrire(f"{N}/components/TipposGlyphe.qml", r'''// TippOS : petit dessin au trait, 1,9 px pour 24
import QtQuick
import QtQuick.Shapes
import org.kde.kirigami as Kirigami

Item {
    id: glyphe
    property string trace
    property color couleur: Kirigami.Theme.textColor
    property real trait: 1.9
    Shape {
        width: 24; height: 24
        scale: glyphe.width / 24
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: glyphe.couleur; strokeWidth: glyphe.trait; fillColor: "transparent"
            capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
            PathSvg { path: glyphe.trace }
        }
    }
}
''')
ecrire(f"{N}/components/TipposRond.qml", r'''// TippOS : bouton rond (fermer, pause, arrêter, envoyer). Cible de 32 px, disque plus petit.
import QtQuick
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami

T.Button {
    id: rond
    property string trace
    property real echelle: 1
    property real disque: 24
    property bool accent: false
    implicitWidth: Math.round(32 * echelle)
    implicitHeight: implicitWidth
    hoverEnabled: true
    focusPolicy: Qt.TabFocus
    contentItem: Item {
        TipposGlyphe {
            anchors.centerIn: parent
            width: Math.round(rond.disque * rond.echelle * .62); height: width
            trace: rond.trace
            trait: 2.5
            couleur: rond.accent ? "#ffffff" : Kirigami.Theme.textColor
        }
    }
    background: Item {
        Rectangle {
            anchors.centerIn: parent
            width: Math.round(rond.disque * rond.echelle); height: width; radius: width / 2
            color: Qt.alpha(Kirigami.Theme.textColor, rond.down ? .26 : rond.hovered ? .20 : .12)
            gradient: rond.accent ? degrade : null
            border.width: rond.visualFocus ? 2 : 0
            border.color: "#6a8dff"
            opacity: rond.enabled ? 1 : .4
            scale: rond.down ? .92 : 1
            Behavior on scale { NumberAnimation { duration: Kirigami.Units.shortDuration; easing.type: Easing.OutCubic } }
            Gradient {
                id: degrade
                GradientStop { position: 0; color: "#6a8dff" }
                GradientStop { position: 1; color: "#4f6dff" }
            }
        }
    }
}
''')
ecrire(f"{N}/components/TipposPilule.qml", r'''// TippOS : bouton d'action en pilule
import QtQuick
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami

T.Button {
    id: pilule
    property real echelle: 1
    property real maxi: 10000
    implicitHeight: Math.round(32 * echelle)
    implicitWidth: Math.min(maxi, Math.max(Math.round(64 * echelle), Math.ceil(mot.implicitWidth) + leftPadding + rightPadding))
    leftPadding: Math.round(14 * echelle); rightPadding: leftPadding
    topPadding: 0; bottomPadding: 0
    hoverEnabled: true
    focusPolicy: Qt.TabFocus
    contentItem: Text {
        id: mot
        text: pilule.text.replace(/&(?=\S)/g, "")
        textFormat: Text.PlainText
        color: Kirigami.Theme.textColor
        font.family: Kirigami.Theme.defaultFont.family
        font.pixelSize: Math.round(13.5 * pilule.echelle)
        font.weight: 600
        elide: Text.ElideRight
        horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
    }
    background: Rectangle {
        radius: height / 2
        color: Qt.alpha(Kirigami.Theme.textColor, pilule.down ? .24 : pilule.hovered ? .18 : .11)
        border.width: pilule.visualFocus ? 2 : 0
        border.color: "#6a8dff"
        Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
    }
}
''')

# ---- La bulle ----
ecrire(f"{N}/delegates/DelegatePopup.qml", r'''/*
    SPDX-FileCopyrightText: 2018-2019 Kai Uwe Broulik <kde@privat.broulik.de>
    SPDX-FileCopyrightText: 2024 Marco Martin <mart@kde.org>
    SPDX-FileCopyrightText: TippOS (nouveau dessin)

    SPDX-License-Identifier: GPL-2.0-only OR GPL-3.0-only OR LicenseRef-KDE-Accepted-GPL
*/
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T

import org.kde.coreaddons as KCoreAddons
import org.kde.kirigami as Kirigami
import org.kde.kquickcontrolsaddons as KQCAddons
import org.kde.notificationmanager as NotificationManager
import plasma.applet.org.kde.plasma.notifications as Notifications

import "../components" as Components

Item {
    id: bulle

    property Components.ModelInterface modelInterface: Components.ModelInterface {}
    readonly property bool menuOpen: menuFichier.visible
    readonly property bool dragging: vignette.item ? vignette.item.dragging : false

    readonly property real e: Notifications.Globals.tipposEchelle
    readonly property color encre: Kirigami.Theme.textColor
    readonly property string police: Kirigami.Theme.defaultFont.family
    readonly property string langue: Qt.locale().name.slice(0, 2)

    readonly property bool travail: modelInterface.notificationType === NotificationManager.Notifications.JobType
    readonly property bool fini: travail && modelInterface.jobState === NotificationManager.Notifications.JobStateStopped
    readonly property bool enPause: travail && modelInterface.jobState === NotificationManager.Notifications.JobStateSuspended
    readonly property bool critique: modelInterface.urgency === NotificationManager.Notifications.CriticalUrgency
    readonly property bool avecImage: !travail && modelInterface.urls.length > 0
    readonly property string corps: modelInterface.body.replace(travail ? /<\?xml[^>]*\?>|<\/?html>|<\/?a\b[^>]*>/g : /<\?xml[^>]*\?>|<\/?html>/g, "").trim().replace(/\n/g, "<br>")

    readonly property int cote: Math.round(40 * e)                 // icône
    readonly property int retrait: cote + Math.round(13 * e)       // début du texte
    readonly property int large: Notifications.Globals.popupWidth  // connue d'avance : la bulle ne change pas de taille en s'affichant
    readonly property int largeTexte: large - retrait

    implicitWidth: large
    implicitHeight: Math.max(cote + 2, colonne.implicitHeight)

    Accessible.role: Accessible.Notification
    Accessible.name: modelInterface.summary
    Accessible.description: modelInterface.accessibleDescription

    property string quand
    function dater() {
        const t = modelInterface.time;
        if ((travail && !fini) || !t || isNaN(t.getTime())) { quand = ""; return; }
        const mn = Math.floor((Date.now() - t.getTime()) / 60000);
        if (mn < 1) quand = ({fr: "maint.", ja: "今", de: "jetzt", es: "ahora", it: "ora", pt: "agora", nl: "nu", ko: "지금", zh: "刚刚"})[langue] ?? "now";
        else if (mn < 60) quand = langue === "ja" ? mn + "分前" : mn + " min";
        else if (mn < 60 * 22) quand = Qt.formatTime(t, Qt.locale().timeFormat(Locale.ShortFormat).replace(/.ss?/i, ""));
        else quand = KCoreAddons.Format.formatRelativeDate(t, Locale.ShortFormat);
    }
    function reste() {
        const d = modelInterface.jobDetails;
        if (!travail || fini || enPause || !d || !d.speed) return "";
        const s = (d.totalBytes - d.processedBytes) / d.speed;
        if (!(s >= .5) || s >= 18000) return "";
        if (s < 60) return i18ndcp("plasma_applet_org.kde.plasma.notifications", "seconds remaining, keep short", "%1 s remaining", "%1 s remaining", Math.round(s));
        if (s < 3600) return i18ndcp("plasma_applet_org.kde.plasma.notifications", "minutes remaining, keep short", "%1 min remaining", "%1 min remaining", Math.round(s / 60));
        return i18ndcp("plasma_applet_org.kde.plasma.notifications", "hours remaining, keep short", "%1 h remaining", "%1 h remaining", Math.round(s / 3600));
    }
    Component.onCompleted: dater()
    onFiniChanged: dater()
    Connections { target: bulle.modelInterface; function onTimeChanged() { bulle.dater(); } }
    Connections { target: Notifications.Globals; function onTimeChanged() { bulle.dater(); } }

    HoverHandler { id: survol }

    // ---- Icône : celle de l'appli, ou l'image envoyée (avatar, pochette) avec l'appli en pastille ----
    Item {
        id: icones
        y: 1
        width: bulle.cote; height: bulle.cote
        readonly property var recue: bulle.modelInterface.icon
        readonly property bool image: recue !== undefined && recue !== null && typeof recue !== "string"
        readonly property string secours: typeof recue === "string" ? recue : ""
        readonly property string appli: bulle.modelInterface.applicationIconSource || ""
        Kirigami.Icon {
            anchors.fill: parent
            roundToIconSize: false
            animated: false
            source: icones.image ? icones.recue : (icones.appli || icones.secours || "tippos-notification")
            fallback: "tippos-notification"          // appli sans icône : une cloche, jamais un trou
        }
        Kirigami.Icon {
            visible: icones.image && icones.appli !== "" && valid
            width: Math.round(18 * bulle.e); height: width
            x: parent.width - width + 4; y: parent.height - height + 4
            roundToIconSize: false
            animated: false
            source: icones.appli
        }
    }

    Column {
        id: colonne
        x: bulle.retrait
        width: bulle.largeTexte

        Item {
            width: parent.width
            height: titre.height
            Text {
                id: titre
                width: parent.width - Math.max(heure.visible ? heure.implicitWidth + 10 : 0, Math.round(26 * bulle.e))
                text: {
                    const s = bulle.modelInterface.summary || bulle.modelInterface.applicationName;
                    if (bulle.enPause) return i18ndc("plasma_applet_org.kde.plasma.notifications", "Job name, e.g. Copying is paused", "%1 (Paused)", s);
                    if (bulle.fini && bulle.modelInterface.jobError) return i18ndc("plasma_applet_org.kde.plasma.notifications", "Job name, e.g. Copying has failed", "%1 (Failed)", s);
                    if (bulle.fini) return i18ndc("plasma_applet_org.kde.plasma.notifications", "Job name, e.g. Copying has finished", "%1 (Finished)", s);
                    return s;
                }
                textFormat: Text.PlainText
                color: bulle.encre
                font.family: bulle.police
                font.pixelSize: Math.round(15 * bulle.e)
                font.weight: 700
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
                lineHeightMode: Text.FixedHeight
                lineHeight: Math.round(20 * bulle.e)
            }
            Text {
                id: heure
                anchors.right: parent.right
                y: Math.round(2 * bulle.e)
                visible: text !== ""
                opacity: fermer.opacity > 0 ? 0 : 1
                text: bulle.quand || bulle.reste()      // un travail en cours : le temps qu'il reste
                textFormat: Text.PlainText
                color: bulle.critique ? Kirigami.Theme.neutralTextColor : Qt.alpha(bulle.encre, bulle.encre.hslLightness > .5 ? .55 : .72)
                font.family: bulle.police
                font.pixelSize: Math.round(12.5 * bulle.e)
                font.weight: 500
                font.features: { "tnum": 1 }
            }
        }

        Text {
            id: texte
            property bool deplie: false
            width: parent.width
            visible: text !== ""
            topPadding: 2
            text: bulle.corps
            textFormat: Text.StyledText
            color: Qt.alpha(bulle.encre, .78)
            linkColor: Kirigami.Theme.linkColor
            font.family: bulle.police
            font.pixelSize: Math.round(14 * bulle.e)
            font.weight: 500
            wrapMode: Text.Wrap
            maximumLineCount: deplie ? 14 : bulle.travail ? 2 : 3
            elide: Text.ElideRight
            lineHeightMode: Text.FixedHeight
            lineHeight: Math.round(19 * bulle.e)
            onLinkActivated: lien => Qt.openUrlExternally(lien)
            HoverHandler { enabled: texte.hoveredLink !== "" || texte.truncated || bulle.modelInterface.hasDefaultAction; cursorShape: Qt.PointingHandCursor }
            TapHandler { enabled: !bulle.modelInterface.hasDefaultAction && (texte.truncated || texte.deplie); onTapped: texte.deplie = !texte.deplie }
        }

        // ---- Travail en cours : barre fine, pourcentage, pause, arrêt ----
        RowLayout {
            width: parent.width + 4
            height: Math.round(32 * bulle.e)
            visible: bulle.travail && !bulle.fini
            spacing: 0
            Item {
                id: jauge
                Layout.fillWidth: true
                Layout.preferredHeight: 4
                readonly property var d: bulle.modelInterface.jobDetails
                readonly property bool inconnu: bulle.travail && bulle.modelInterface.percentage < 1 && bulle.modelInterface.jobState === NotificationManager.Notifications.JobStateRunning
                        && !(d && (d.processedBytes > 0 || d.processedFiles > 0))
                Rectangle { anchors.fill: parent; radius: 2; color: Qt.alpha(bulle.encre, .14) }
                Rectangle {
                    property real va: 0
                    x: jauge.inconnu ? va * (jauge.width - width) : 0
                    width: jauge.inconnu ? jauge.width * .28 : Math.max(bulle.modelInterface.percentage > 0 ? 4 : 0, jauge.width * Math.min(100, bulle.modelInterface.percentage) / 100)
                    height: 4; radius: 2
                    opacity: bulle.enPause ? .45 : 1
                    gradient: Gradient {
                        GradientStop { position: 0; color: "#6a8dff" }
                        GradientStop { position: 1; color: "#4f6dff" }
                    }
                    Behavior on width { enabled: !jauge.inconnu; NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic } }
                    SequentialAnimation on va {
                        running: jauge.inconnu && jauge.visible && Kirigami.Units.longDuration > 1
                        loops: Animation.Infinite
                        NumberAnimation { to: 1; duration: 1100; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 0; duration: 1100; easing.type: Easing.InOutSine }
                    }
                }
            }
            Text {
                Layout.leftMargin: Math.round(12 * bulle.e)
                Layout.rightMargin: Math.round(4 * bulle.e)
                Layout.preferredWidth: Math.ceil(cent.advanceWidth)
                horizontalAlignment: Text.AlignRight
                opacity: jauge.inconnu ? 0 : 1
                text: i18ndc("plasma_applet_org.kde.plasma.notifications", "Percentage of a job", "%1%", bulle.modelInterface.percentage || "0")
                textFormat: Text.PlainText
                color: Qt.alpha(bulle.encre, .78)
                font: cent.font
                TextMetrics {
                    id: cent
                    text: "100 %"
                    font.family: bulle.police; font.pixelSize: Math.round(13 * bulle.e); font.weight: 600; font.features: { "tnum": 1 }
                }
            }
            Components.TipposRond {
                visible: bulle.modelInterface.suspendable
                echelle: bulle.e
                trace: bulle.enPause ? "M8.5 5.5v13l10-6.5z" : "M8.5 6v12M15.5 6v12"
                Accessible.name: bulle.enPause ? i18ndc("plasma_applet_org.kde.plasma.notifications", "Resume paused job", "Resume") : i18ndc("plasma_applet_org.kde.plasma.notifications", "Pause running job", "Pause")
                onClicked: bulle.enPause ? bulle.modelInterface.resumeJobClicked() : bulle.modelInterface.suspendJobClicked()
            }
            Components.TipposRond {
                visible: bulle.modelInterface.killable
                echelle: bulle.e
                trace: "M7 7l10 10M17 7L7 17"
                Accessible.name: i18ndc("plasma_applet_org.kde.plasma.notifications", "Cancel running job", "Cancel")
                onClicked: bulle.modelInterface.killJobClicked()
            }
        }

        // ---- Image jointe (capture d'écran…) : se glisse, s'ouvre d'un clic ----
        Loader {
            id: vignette
            width: parent.width
            active: bulle.avecImage
            visible: active
            sourceComponent: zoneImage
        }

        // ---- Actions et réponse ----
        Item { width: 1; height: Math.round(10 * bulle.e); visible: actions.visible || reponse.visible }
        Flow {
            id: actions
            width: parent.width
            spacing: Math.round(8 * bulle.e)
            readonly property bool repondre: bulle.modelInterface.hasReplyAction && !reponse.visible
            readonly property string cible: bulle.fini && bulle.modelInterface.jobDetails ? String(bulle.modelInterface.jobDetails.effectiveDestUrl) : ""
            readonly property bool fichierFini: cible !== "" && !fichier.error
            visible: !reponse.visible && (bulle.modelInterface.actionNames.length > 0 || repondre || fichierFini || bulle.avecImage)
            Components.TipposPilule {
                visible: actions.repondre
                echelle: bulle.e
                maxi: actions.width
                text: bulle.modelInterface.replyActionLabel || i18ndc("plasma_applet_org.kde.plasma.notifications", "Reply to message", "Reply")
                onClicked: bulle.ecrireReponse()
            }
            Repeater {
                model: bulle.modelInterface.actionNames.length
                Components.TipposPilule {
                    required property int index
                    echelle: bulle.e
                    maxi: actions.width
                    text: bulle.modelInterface.actionLabels[index] || ""
                    onClicked: bulle.modelInterface.actionInvoked(bulle.modelInterface.actionNames[index])
                }
            }
            Components.TipposPilule {
                readonly property bool seul: bulle.modelInterface.jobDetails ? bulle.modelInterface.jobDetails.totalFiles === 1 : false
                visible: actions.fichierFini
                echelle: bulle.e
                maxi: actions.width - Math.round(40 * bulle.e)
                text: !seul ? i18nd("plasma_applet_org.kde.plasma.notifications", "Open Containing Folder")
                      : fichier.openAction ? fichier.openAction.text : i18nd("plasma_applet_org.kde.plasma.notifications", "Open")
                onClicked: {
                    if (seul && fichier.openAction) { fichier.openAction.trigger(); bulle.modelInterface.fileActionInvoked(fichier.openAction); }
                    else bulle.modelInterface.openUrl(actions.cible);
                }
            }
            Components.TipposRond {
                id: plus
                visible: bulle.avecImage || actions.fichierFini
                echelle: bulle.e
                disque: 32
                trace: "M6 12h.01M12 12h.01M18 12h.01"
                Accessible.name: i18nd("plasma_applet_org.kde.plasma.notifications", "More Options…")
                onClicked: { menuFichier.visualParent = plus; menuFichier.open(-1, -1); }
            }
        }
        Rectangle {
            id: reponse
            width: parent.width
            height: Math.round(36 * bulle.e)
            radius: height / 2
            visible: bulle.modelInterface.hasReplyAction && (bulle.modelInterface.replying || bulle.modelInterface.actionNames.length === 0)
            color: Qt.alpha(bulle.encre, .10)
            border.width: 1
            border.color: champ.activeFocus ? "#6a8dff" : Qt.alpha(bulle.encre, .12)
            T.TextField {
                id: champ
                anchors.fill: parent
                leftPadding: Math.round(14 * bulle.e); rightPadding: Math.round(38 * bulle.e)
                verticalAlignment: TextInput.AlignVCenter
                color: bulle.encre
                selectionColor: "#4f6dff"; selectedTextColor: "#ffffff"
                font.family: bulle.police; font.pixelSize: Math.round(14 * bulle.e); font.weight: 500
                placeholderText: bulle.modelInterface.replyPlaceholderText || i18ndc("plasma_applet_org.kde.plasma.notifications", "Text field placeholder", "Type a reply…")
                Accessible.name: placeholderText
                onAccepted: if (text !== "") bulle.modelInterface.replied(text)
                onTextChanged: bulle.modelInterface.hasPendingReply = text !== ""
                Text {
                    x: champ.leftPadding
                    width: champ.width - champ.leftPadding - champ.rightPadding
                    anchors.verticalCenter: parent.verticalCenter
                    visible: champ.text === "" && champ.preeditText === ""
                    text: champ.placeholderText
                    textFormat: Text.PlainText
                    color: Qt.alpha(bulle.encre, bulle.encre.hslLightness > .5 ? .55 : .72)
                    font: champ.font
                    elide: Text.ElideRight
                }
                MouseArea {          // la bulle ne prend le clavier que si l'on touche au champ
                    anchors.fill: parent
                    visible: !bulle.modelInterface.replying
                    cursorShape: Qt.IBeamCursor
                    onClicked: bulle.ecrireReponse()
                }
            }
            Components.TipposRond {
                anchors { right: parent.right; rightMargin: 2; verticalCenter: parent.verticalCenter }
                echelle: bulle.e
                disque: 26
                accent: true
                enabled: champ.text !== ""
                trace: "M12 18.5V5.5M6.5 11L12 5.5l5.5 5.5"
                Accessible.name: bulle.modelInterface.replySubmitButtonText || i18ndc("plasma_applet_org.kde.plasma.notifications", "@action:button", "Send")
                onClicked: bulle.modelInterface.replied(champ.text)
            }
        }
    }
    function ecrireReponse() {
        modelInterface.replying = true;
        modelInterface.forceActiveFocusRequested();
        champ.forceActiveFocus(Qt.ActiveWindowFocusReason);
    }

    // ---- Fermer : seulement au survol, à la place de l'heure ----
    Components.TipposRond {
        id: fermer
        readonly property bool ranger: bulle.travail && !bulle.fini          // un travail en cours se range, il ne s'arrête pas
        visible: opacity > 0 && (ranger ? bulle.modelInterface.dismissable : bulle.modelInterface.closable)
        opacity: survol.hovered || visualFocus ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration * 1.2; easing.type: Easing.OutCubic } }
        x: bulle.large - width + 5
        y: Math.round(-5 * bulle.e)
        echelle: bulle.e
        disque: 22
        trace: ranger ? "M6.5 12h11" : "M7 7l10 10M17 7L7 17"
        Accessible.name: ranger ? i18nd("plasma_applet_org.kde.plasma.notifications", "Minimize") : i18nd("plasma_applet_org.kde.plasma.notifications", "Close")
        onClicked: ranger ? bulle.modelInterface.dismissClicked() : bulle.modelInterface.closeClicked()
    }

    Notifications.FileInfo { id: fichier; url: bulle.travail && bulle.modelInterface.jobDetails && bulle.modelInterface.jobDetails.totalFiles === 1 ? bulle.modelInterface.jobDetails.effectiveDestUrl : "" }
    Notifications.FileMenu {
        id: menuFichier
        url: bulle.avecImage ? bulle.modelInterface.urls[0] : actions.cible
        onActionTriggered: action => bulle.modelInterface.fileActionInvoked(action)
    }

    Component {
        id: zoneImage
        Item {
            readonly property bool dragging: glisser.dragging
            implicitHeight: Math.round(150 * bulle.e)
            Notifications.Thumbnailer { id: apercu; url: bulle.modelInterface.urls[0]; size: Qt.size(Notifications.Globals.popupWidth, Notifications.Globals.popupWidth) }
            Rectangle {
                id: cadre
                y: Math.round(10 * bulle.e)
                width: parent.width; height: parent.height - y
                radius: 12
                color: Qt.alpha(bulle.encre, .07)
                Components.DraggableFileArea {
                    id: glisser
                    anchors.fill: parent
                    dragParent: icone
                    dragPixmapSize: 96
                    dragImage: apercu.hasPreview ? apercu.image : apercu.iconName
                    dragUrl: apercu.url
                    onActivated: bulle.modelInterface.openUrl(apercu.url)
                    onContextMenuRequested: pos => { menuFichier.visualParent = glisser; menuFichier.open(pos.x, pos.y); }
                    KQCAddons.QImageItem {
                        readonly property real k: nativeWidth > 0 ? Math.min((cadre.width - 12) / nativeWidth, (cadre.height - 12) / nativeHeight) : 0
                        anchors.centerIn: parent
                        width: Math.round(nativeWidth * k); height: Math.round(nativeHeight * k)
                        image: apercu.image
                        smooth: true
                    }
                    Kirigami.Icon { id: icone; anchors.centerIn: parent; width: 48; height: 48; source: !apercu.busy && !apercu.hasPreview ? apercu.iconName : "" }
                }
            }
        }
    }
}
''')
changer(f"{N}/CMakeLists.txt", ("    components/ThumbnailStrip.qml\n", "    components/ThumbnailStrip.qml\n    components/TipposGlyphe.qml\n    components/TipposPilule.qml\n    components/TipposRond.qml\n"))

# ---- Volume, luminosité, micro, clavier ----
changer(f"{S}/shell/qml/Osd.qml", ("    width: Math.max(Math.min(Screen.desktopAvailableWidth / 2, mainItem.implicitWidth), Kirigami.Units.gridUnit * 15) +  leftPadding + rightPadding\n",
                                   "    width: Math.min(Screen.desktopAvailableWidth / 2, mainItem.implicitWidth) + leftPadding + rightPadding\n"))
ecrire(f"{S}/shell/qml/OsdItem.qml", r'''/*
    SPDX-FileCopyrightText: 2014 Martin Klapetek <mklapetek@kde.org>
    SPDX-FileCopyrightText: TippOS (nouveau dessin)

    SPDX-License-Identifier: GPL-2.0-or-later
*/
import QtQuick
import QtQuick.Window
import org.kde.kirigami as Kirigami

Item {
    id: root

    property int timeout: 1600
    property var osdValue
    property int osdMaxValue: 100
    property string osdAdditionalText: ""
    property string icon
    property bool showingProgress: false

    readonly property real e: Math.max(.8, Kirigami.Theme.defaultFont.pointSize / 10)
    readonly property color encre: Kirigami.Theme.textColor
    readonly property real valeur: Number(osdValue) || 0
    readonly property bool nomme: showingProgress && osdAdditionalText !== ""
    readonly property int retrait: Math.round(38 * e)

    implicitWidth: showingProgress ? Math.round(264 * e) : retrait + Math.ceil(Math.min(mot.implicitWidth, 420 * e)) + 2
    implicitHeight: Math.round((nomme ? 42 : 26) * e)

    Kirigami.Icon {
        anchors.verticalCenter: parent.verticalCenter
        width: Math.round(28 * root.e); height: width
        roundToIconSize: false
        animated: false
        source: root.icon + (Application.layoutDirection === Qt.RightToLeft ? "-rtl" : "")
    }

    Text {          // texte seul (clavier, mode avion…) ou nom de la sortie
        id: mot
        x: root.retrait
        width: root.width - x
        y: root.nomme ? 0 : Math.round((root.height - height) / 2)
        visible: text !== ""
        text: (root.showingProgress ? root.osdAdditionalText : root.osdValue) || ""
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: root.showingProgress ? Qt.alpha(root.encre, .6) : root.encre
        font.family: Kirigami.Theme.defaultFont.family
        font.pixelSize: Math.round((root.showingProgress ? 13 : 15) * root.e)
        font.weight: root.showingProgress ? 500 : 600
    }

    Item {
        visible: root.showingProgress
        x: root.retrait
        width: root.width - x
        height: Math.round(24 * root.e)
        y: root.nomme ? root.height - height : Math.round((root.height - height) / 2)
        Rectangle {
            anchors { left: parent.left; right: cent.left; rightMargin: Math.round(12 * root.e); verticalCenter: parent.verticalCenter }
            height: 6; radius: 3
            color: Qt.alpha(root.encre, .16)
            Rectangle {
                readonly property real part: Math.max(0, Math.min(1, root.valeur / Math.max(1, root.osdMaxValue)))
                width: part > 0 ? Math.max(6, Math.round(parent.width * part)) : 0
                height: 6; radius: 3
                gradient: Gradient {
                    GradientStop { position: 0; color: root.valeur > 100 ? Kirigami.Theme.neutralTextColor : "#6a8dff" }
                    GradientStop { position: 1; color: root.valeur > 100 ? Kirigami.Theme.neutralTextColor : "#4f6dff" }
                }
                Behavior on width { enabled: root.Window.window ? root.Window.window.visible : false; NumberAnimation { duration: Kirigami.Units.shortDuration; easing.type: Easing.OutCubic } }
            }
        }
        Text {
            id: cent
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            width: Math.ceil(large.advanceWidth)
            horizontalAlignment: Text.AlignRight
            text: Math.round(root.valeur)
            textFormat: Text.PlainText
            color: root.valeur > 100 ? Kirigami.Theme.neutralTextColor : root.encre
            font: large.font
            TextMetrics {
                id: large
                text: "100"
                font.family: Kirigami.Theme.defaultFont.family; font.pixelSize: Math.round(14 * root.e); font.weight: 600; font.features: { "tnum": 1 }
            }
        }
    }
}
''')

# ---- Ne compiler que ces deux morceaux ----
m = re.search(r"ecm_add_qml_module\(plasmashell_osd\n.*?\n\)\n.*?target_link_libraries\(plasmashell_osd PRIVATE\n.*?\n\)\n", lire(f"{S}/shell/CMakeLists.txt"), re.S)
if not m: sys.exit("shell/CMakeLists.txt a changé : module plasmashell_osd introuvable")
ecrire(f"{S}/shell/CMakeLists.txt", m[0] + """qt6_generate_wayland_protocol_client_sources(plasmashell_osd
    PRIVATE_CODE
    FILES
        ${PLASMA_WAYLAND_PROTOCOLS_DIR}/plasma-shell.xml
        ${Wayland_DATADIR}/wayland.xml
)
""")
ecrire(f"{S}/CMakeLists.txt", f'''cmake_minimum_required(VERSION 3.16)
project(tippos-bulles)
set(PROJECT_VERSION "{V}")
set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
find_package(ECM 6.30 REQUIRED NO_MODULE)
set(CMAKE_MODULE_PATH ${{ECM_MODULE_PATH}} ${{CMAKE_CURRENT_SOURCE_DIR}}/cmake/modules)
include(KDEInstallDirs)
include(KDECMakeSettings)
include(KDECompilerSettings NO_POLICY_SCOPE)
include(ECMQtDeclareLoggingCategory)
include(ECMQmlModule)
find_package(Qt6 6.11 CONFIG REQUIRED COMPONENTS Core Gui Quick Qml DBus Widgets WaylandClient)
find_package(Qt6WaylandClientPrivate QUIET NO_MODULE)
find_package(KF6 6.30 REQUIRED COMPONENTS Config I18n KIO Notifications GlobalAccel CoreAddons Service WindowSystem Package)
find_package(Plasma REQUIRED)
find_package(PlasmaQuick REQUIRED)
find_package(LibNotificationManager REQUIRED)
find_package(PlasmaWaylandProtocols REQUIRED)
find_package(Wayland REQUIRED COMPONENTS Client)
add_definitions(-DQT_NO_URL_CAST_FROM_STRING)
add_subdirectory(applets/notifications)
add_subdirectory(shell)
''')
print("Bulles TippOS : sources prêtes")
