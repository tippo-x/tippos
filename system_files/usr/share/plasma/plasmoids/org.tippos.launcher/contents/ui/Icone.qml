import QtQuick
import QtQuick.Window
import org.kde.kirigami as Kirigami
// Pictogramme au trait de la famille TippOS (24 px, trait de 1,9) : contents/icones/blanc sur fond sombre, encre sur fond clair.
// Une Image, pas Kirigami.Icon : elle est dessinée pendant la préparation du panneau, la première ouverture n'attend rien.
// Un nom « …-symbolic » vient du thème.
Item {
    id: i
    property string nom
    property int taille: 20
    property color color: Kirigami.Theme.textColor
    readonly property bool duTheme: nom.endsWith("-symbolic")
    implicitWidth: taille; implicitHeight: taille
    width: taille; height: taille
    Image {
        anchors.fill: parent
        visible: !i.duTheme
        source: i.nom === "" || i.duTheme ? "" : "../icones/" + (i.color.hslLightness > .5 ? "blanc/" : "encre/") + i.nom + ".svg"
        sourceSize: Qt.size(Math.round(i.taille * Screen.devicePixelRatio), Math.round(i.taille * Screen.devicePixelRatio))
    }
    Loader { anchors.fill: parent; active: i.duTheme; sourceComponent: Kirigami.Icon { source: i.nom; isMask: true; color: i.color; roundToIconSize: false; animated: false } }
}
