import QtQuick
import QtQuick.Effects
import org.kde.kirigami as Kirigami

// La photo du compte ; sans photo, son initiale sur le dégradé de TippOS
Item {
    id: a
    property string image
    property string nom
    property real taille: 88
    readonly property bool photo: image !== "" && !image.startsWith("qrc:") && essai.status === Image.Ready
    width: taille * Commun.u
    height: width

    RectangularShadow {
        anchors.fill: parent
        offset: Qt.vector2d(0, 14 * Commun.u); blur: 40 * Commun.u; radius: width / 2
        color: Qt.rgba(0, 0, 0.12, 0.4)
        cached: true
    }
    Rectangle {
        anchors.fill: parent
        radius: width / 2
        visible: !a.photo
        gradient: Gradient {
            GradientStop { position: 0; color: "#8ea8ff" }
            GradientStop { position: 1; color: "#4f6dff" }
        }
        Texte {
            anchors.centerIn: parent
            text: (Array.from(a.nom.trim())[0] ?? "").toLocaleUpperCase()
            taille: a.taille * 38 / 88
            font { weight: 690; letterSpacing: -0.02 * a.taille * 38 / 88 * Commun.u }
        }
    }
    Image { id: essai; visible: false; asynchronous: false; source: a.image.startsWith("qrc:") ? "" : a.image; sourceSize: Qt.size(a.width * Screen.devicePixelRatio, a.width * Screen.devicePixelRatio); fillMode: Image.PreserveAspectCrop }
    Kirigami.ShadowedImage {
        anchors.fill: parent
        visible: a.photo
        source: a.photo ? a.image : ""
        sourceSize: essai.sourceSize
        fillMode: Image.PreserveAspectCrop
        radius: width / 2
        color: "transparent"
    }
    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: "transparent"
        border { width: 1; color: Qt.rgba(1, 1, 1, 0.28) }
    }
}
