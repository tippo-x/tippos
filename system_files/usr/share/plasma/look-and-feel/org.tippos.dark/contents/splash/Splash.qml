import QtQuick
import org.kde.kirigami as Kirigami
// Entre la connexion et le bureau : le logo, au même endroit que sur l'écran de démarrage, puis un fondu vers le bureau.
// Volontairement immobile : une animation redessinait tout l'écran 60 fois par seconde et prenait près d'un cœur au bureau qui se charge derrière (mesuré le 2026-12-17).
Rectangle {
    id: r
    property int stage
    color: "#070a14"
    onStageChanged: if (stage === 6) sortie.start()
    Image { anchors.centerIn: parent; width: 112; height: 112; sourceSize: Qt.size(224, 224); source: "file:///usr/share/icons/hicolor/scalable/apps/tippos.svg" }
    OpacityAnimator { id: sortie; target: r; from: 1; to: 0; duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic }
}
