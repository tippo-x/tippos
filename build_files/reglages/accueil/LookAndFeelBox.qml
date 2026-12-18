// TippOS : vignette d'un thème. Un autre thème se choisit par le bouton qui vient au survol, ou d'un clic droit.
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Shapes
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami
import org.kde.plasma.landingpage.kcm

T.AbstractButton {
    id: root

    readonly property real echelle: Kirigami.Theme.defaultFont.pointSize / 10
    property string packageId
    property int variant
    property bool choisi: false
    property bool automatique: false
    property string choixTexte
    readonly property string nomTheme: metaData.name
    // Les thèmes TippOS ont leur dessin ; les autres montrent leur propre image
    readonly property bool sombre: packageId === "org.tippos.dark"
    // Dessinés, pas lus sur le disque : décoder une image de 4K charge tous les lecteurs d'images (HEIF, vidéo…) et retarde l'ouverture de Réglages
    readonly property bool dessine: automatique || packageId === "org.tippos.light" || sombre

    signal accepted(id: string)

    implicitWidth: Math.round(168 * echelle)
    implicitHeight: image.height + Math.round(10 * echelle) + nom.height
    hoverEnabled: true
    Accessible.role: Accessible.RadioButton
    Accessible.name: text
    Accessible.checked: choisi

    Rectangle { // anneau du thème choisi
        anchors { fill: image; margins: -4.5 }
        radius: 16.5 * root.echelle
        color: "transparent"
        border.width: 2.5
        border.color: root.choisi ? "#6a8dff" : Qt.alpha(Kirigami.Theme.highlightColor, .6)
        visible: root.choisi || root.visualFocus
    }
    Item {
        id: image
        width: parent.width
        height: Math.round(104 * root.echelle)

        Shape {
            anchors.fill: parent
            visible: root.dessine
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeWidth: -1
                fillGradient: root.automatique ? moitie : root.sombre ? nuit : clair
                PathRectangle { width: image.width; height: image.height; radius: 12 * root.echelle }
            }
        }
        LinearGradient {
            id: clair // 135 degrés
            readonly property real d: (image.width + image.height) / 4
            x1: image.width / 2 - d; y1: image.height / 2 - d; x2: image.width / 2 + d; y2: image.height / 2 + d
            GradientStop { position: 0; color: "#dfe8ff" }
            GradientStop { position: .6; color: "#b7c8ff" }
            GradientStop { position: 1; color: "#f3c9e6" }
        }
        LinearGradient {
            id: nuit // 135 degrés
            readonly property real d: (image.width + image.height) / 4
            x1: image.width / 2 - d; y1: image.height / 2 - d; x2: image.width / 2 + d; y2: image.height / 2 + d
            GradientStop { position: 0; color: "#2b2f78" }
            GradientStop { position: .6; color: "#1c1c50" }
            GradientStop { position: 1; color: "#3a2468" }
        }
        LinearGradient {
            id: moitie // 110 degrés
            readonly property real d: (image.width * .9397 + image.height * .342) / 2
            x1: image.width / 2 - d * .9397; y1: image.height / 2 - d * .342; x2: image.width / 2 + d * .9397; y2: image.height / 2 + d * .342
            GradientStop { position: 0; color: "#dfe8ff" }
            GradientStop { position: .5; color: "#dfe8ff" }
            GradientStop { position: .503; color: "#1c1c50" }
            GradientStop { position: 1; color: "#1c1c50" }
        }
        Kirigami.ShadowedImage {
            anchors.fill: parent
            visible: !root.dessine
            radius: 12 * root.echelle
            color: "transparent"
            fillMode: Image.PreserveAspectCrop
            sourceSize.width: 400
            source: root.dessine ? "" : metaData.preview
        }
        Rectangle {
            anchors.fill: parent
            radius: 12 * root.echelle
            color: Qt.rgba(1, 1, 1, root.hovered && !root.choisi ? .08 : 0)
            border.width: 1
            border.color: Qt.alpha(Kirigami.Theme.textColor, .16)
        }
        T.AbstractButton {
            id: autre
            anchors { top: parent.top; right: parent.right; margins: 6 }
            width: Math.round(26 * root.echelle)
            height: width
            hoverEnabled: true
            visible: !root.automatique
            opacity: root.hovered || hovered || visualFocus || popup.visible ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
            Accessible.role: Accessible.ButtonMenu
            Accessible.name: root.choixTexte
            QQC2.ToolTip.text: root.choixTexte
            QQC2.ToolTip.visible: hovered && !popup.visible
            QQC2.ToolTip.delay: Kirigami.Units.toolTipDelay
            onClicked: popup.open()
            background: Rectangle { radius: width / 2; color: Qt.rgba(.08, .08, .16, autre.hovered ? .78 : .6) }
            contentItem: Kirigami.Icon { source: "go-down-symbolic"; isMask: true; color: "white"; scale: .6 }
        }
    }
    Mot {
        id: nom
        anchors { top: image.bottom; topMargin: Math.round(10 * root.echelle); horizontalCenter: parent.horizontalCenter }
        width: Math.min(implicitWidth, parent.width)
        taille: 14
        font.weight: root.choisi ? 650 : 500
        text: root.text
    }

    TapHandler { acceptedButtons: Qt.RightButton; enabled: !root.automatique; onTapped: popup.open() }

    QQC2.Popup {
        id: popup
        y: image.height + 8
        x: -6
        width: root.width + 12
        height: Math.min(listView.contentHeight + 2 * padding, Math.round(330 * root.echelle))
        padding: 6
        focus: true
        contentItem: ListView {
            id: listView
            Accessible.role: Accessible.List
            Accessible.name: root.choixTexte
            clip: true
            focus: true
            spacing: 4
            delegate: T.ItemDelegate {
                id: delegate
                required property string packageId
                required property string preview
                required property string name
                width: ListView.view.width
                height: apercu.height + etiquette.height + 18
                hoverEnabled: true
                text: name
                highlighted: packageId === root.packageId
                onClicked: { root.accepted(packageId); popup.close() }
                background: Rectangle {
                    radius: 10
                    color: Qt.alpha(Kirigami.Theme.textColor, delegate.highlighted ? .13 : delegate.hovered || delegate.visualFocus ? .07 : 0)
                }
                contentItem: Item {
                    Kirigami.ShadowedImage {
                        id: apercu
                        x: 6; y: 6
                        width: parent.width - 12
                        height: width / 1.6
                        radius: 8
                        color: "transparent"
                        fillMode: Image.PreserveAspectCrop
                        source: delegate.preview
                    }
                    Mot {
                        id: etiquette
                        anchors { top: apercu.bottom; topMargin: 6; left: apercu.left; right: apercu.right }
                        taille: 13
                        horizontalAlignment: Text.AlignHCenter
                        text: delegate.text
                    }
                }
            }
        }
        // Les thèmes sont lus sur le disque seulement quand on ouvre le choix
        onAboutToShow: if (!listView.model) listView.model = modele.createObject(popup)
    }
    Component { id: modele; LookAndFeelModel { variant: root.variant } }
    LookAndFeelMetaData { id: metaData; packageId: root.packageId }
}
