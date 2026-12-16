import QtQuick
// Transition douce entre la connexion et le bureau : le logo respire sur le fond d'écran.
Rectangle {
    id: r
    property int stage
    color: "#070a14"
    onStageChanged: if (stage === 6) sortie.start()
    Image { anchors.fill: parent; source: "file:///usr/share/wallpapers/TippOS/contents/images_dark/3840x2160.jpg"; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: 1920; opacity: status === Image.Ready ? .55 : 0; Behavior on opacity { NumberAnimation { duration: 500 } } }
    Image { id: logo; anchors.centerIn: parent; width: 112; height: 112; sourceSize: Qt.size(224, 224); source: "file:///usr/share/icons/hicolor/scalable/apps/tippos.svg"
        SequentialAnimation on scale { running: true; loops: Animation.Infinite; NumberAnimation { to: 1.05; duration: 1100; easing.type: Easing.InOutSine } NumberAnimation { to: 1; duration: 1100; easing.type: Easing.InOutSine } } }
    OpacityAnimator { id: sortie; target: r; from: 1; to: 0; duration: 350; easing.type: Easing.InCubic }
}
