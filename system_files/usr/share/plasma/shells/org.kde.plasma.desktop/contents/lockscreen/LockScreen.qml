import QtQuick
import org.kde.kirigami as Kirigami          // même durée que tout le reste (0 si les animations sont réduites)

// Écran de verrouillage. Celui de TippOS d'abord ; s'il ne se charge pas (mise à jour de Plasma…), celui de KDE, laissé intact à côté ;
// en dernier recours, celui qui est dans le programme. Personne ne reste enfermé dehors.
Item {
    id: root
    property bool debug: false
    property string notification
    signal clearPassword()
    signal notificationRepeated()

    // Propriétés que kscreenlocker cherche
    property bool viewVisible: false
    property bool locked: false

    LayoutMirroring.enabled: Application.layoutDirection === Qt.RightToLeft
    LayoutMirroring.childrenInherit: true
    implicitWidth: 800
    implicitHeight: 600

    // Le premier dessin arrive en fondu : KWin montre du noir tant que ce programme démarre, et le fond d'écran sautait à l'écran d'un coup
    opacity: 0
    Behavior on opacity { NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic } }
    Component.onCompleted: opacity = 1

    Loader {
        id: ecran
        readonly property var choix: ["TipposVerrou.qml", "LockScreenUi.qml", "qrc:/fallbacktheme/LockScreen.qml"]
        property int rang: 0
        anchors.fill: parent
        focus: true
        // Chargé à côté : le fond d'écran (posé sous cet écran par kscreenlocker) s'affiche sans attendre l'heure, le champ et les boutons.
        // Le verrou recompile tout son QML à chaque Win+L ; synchrone, cela retardait la première image d'environ 120 ms, sur du noir.
        asynchronous: true
        source: choix[rang]
        onStatusChanged: if (status === Loader.Error) Qt.callLater(suivant)
        function suivant() {                   // une boucle : d'une erreur à l'autre, « status » ne change pas et n'avertit donc pas
            while (status === Loader.Error && rang < choix.length - 1) {
                console.warn("TippOS : écran de verrouillage", choix[rang], "illisible, suivant");
                rang++;
            }
        }
        onLoaded: if (rang === 2) item.locked = Qt.binding(() => root.locked)
    }
}
