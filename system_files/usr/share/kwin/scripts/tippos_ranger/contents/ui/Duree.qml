// Durée d'animation de la session : 0 quand « réduire les animations » est actif (AnimationDurationFactor=0).
import QtQuick
import org.kde.kirigami as Kirigami

QtObject {
    readonly property int longue: Kirigami.Units.longDuration
}
