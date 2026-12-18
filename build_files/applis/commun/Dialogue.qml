import QtQuick
import QtQuick.Controls.Basic
// Question avant un geste important, au milieu de la fenêtre. « Annuler » a le clavier d'abord ; Échap et un clic à côté annulent.
//   ouvert : lié à l'état de l'appli ; signaux accepte() et annule()
Popup {
    id: d
    property var pal
    property bool ouvert: false
    property string glyphe
    property string teinte: "bleu"
    property string titre
    property string texte
    property string oui
    property string non
    signal accepte()
    signal annule()
    property bool repondu: false
    readonly property bool sombre: pal.texte.hslLightness > .5
    parent: Overlay.overlay; anchors.centerIn: parent
    // Lecteur d'écran : la question est annoncée à l'ouverture, avec son explication
    Accessible.role: Accessible.AlertMessage; Accessible.name: titre; Accessible.description: texte
    width: Math.min(380, parent ? parent.width - 48 : 380); padding: 24
    modal: true; focus: true; closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    onOuvertChanged: ouvert ? open() : close()
    onOpened: bNon.forceActiveFocus(Qt.PopupFocusReason)
    onAboutToShow: repondu = false
    onClosed: if (!repondu) annule()
    function repondre(o) { repondu = true; o ? accepte() : annule(); }
    // Le voile naît sous la barre de titre, que l'appli ne peut pas assombrir : pas de coupure nette
    readonly property color voile: Qt.alpha("#080816", d.sombre ? .46 : .26)
    Overlay.modal: Rectangle { gradient: Gradient { GradientStop { position: 0; color: Qt.alpha(d.voile, 0) } GradientStop { position: .22; color: d.voile } } Behavior on opacity { NumberAnimation { duration: Systeme.entree } } }
    enter: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Systeme.entree; easing.type: Easing.OutCubic } }
    exit: Transition { NumberAnimation { property: "opacity"; to: 0; duration: Systeme.sortie } }
    background: Rectangle { radius: 24; color: d.sombre ? "#26263f" : "#fbfbff"; border { width: 1; color: Qt.alpha(d.pal.texte, d.sombre ? .18 : .10) } }
    contentItem: Column {
        spacing: 8
        Tuile { glyphe: d.glyphe; teinte: d.teinte; taille: 48; anchors.horizontalCenter: parent.horizontalCenter }
        Item { width: 1; height: 2 }
        Text { width: parent.width; text: d.titre; color: d.pal.texte; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; font { pixelSize: 18; weight: Font.Bold; letterSpacing: -.3; hintingPreference: Font.PreferNoHinting } Accessible.role: Accessible.Heading; Accessible.name: text }
        Text { width: parent.width; text: d.texte; color: Qt.alpha(d.pal.texte, d.pal.texte.hslLightness > .5 ? .66 : .78); horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; lineHeight: 1.12; font { pixelSize: 14; weight: Font.Medium; hintingPreference: Font.PreferNoHinting } }
        Item { width: 1; height: 6 }
        Row { width: parent.width; spacing: 10
            Bouton { id: bNon; pal: d.pal; text: d.non; width: (parent.width - 10) / 2; height: 38; onClicked: d.repondre(false) }
            Bouton { pal: d.pal; principal: true; text: d.oui; width: (parent.width - 10) / 2; height: 38; onClicked: d.repondre(true) }
        }
    }
}
