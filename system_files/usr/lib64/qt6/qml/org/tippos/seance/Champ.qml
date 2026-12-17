import QtQuick
import QtQuick.Templates as T
import org.kde.config as KConfig
import org.kde.ki18n

// La pilule de verre où l'on tape : mot de passe, code ou nom d'utilisateur
FocusScope {
    id: c
    property alias texte: saisie
    property alias text: saisie.text
    property string invite
    property bool secret: true
    property bool montrer: false
    property bool fleche: true
    property string nomFleche
    property Item fond
    signal valide()
    width: 300 * Commun.u
    height: 46 * Commun.u
    implicitWidth: width
    implicitHeight: height
    opacity: enabled ? 1 : 0.6
    Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration * 1.2 } }

    Verre { anchors.fill: parent; fond: c.fond; voile: c.fond ? Qt.rgba(28 / 255, 28 / 255, 48 / 255, 0.46) : Qt.rgba(0.05, 0.13, 0.5, 0.42) }
    MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onPressed: saisie.forceActiveFocus() }
    Texte {
        anchors { left: saisie.left; right: saisie.right; verticalCenter: parent.verticalCenter; verticalCenterOffset: 1.5 * Commun.u }
        visible: saisie.text === "" && saisie.preeditText === ""
        text: c.invite
        taille: 15.5
        elide: Text.ElideRight
        opacity: 0.62
    }
    T.TextField {
        id: saisie
        anchors { left: parent.left; leftMargin: 20 * Commun.u; right: oeil.visible ? oeil.left : parent.right; rightMargin: (oeil.visible ? 8 : 20) * Commun.u; verticalCenter: parent.verticalCenter }
        height: parent.height - 8 * Commun.u
        focus: true
        clip: true
        verticalAlignment: Text.AlignVCenter
        topPadding: 2 * Commun.u
        color: "#ffffff"
        selectionColor: Qt.rgba(1, 1, 1, 0.28)
        selectedTextColor: "#ffffff"
        selectByMouse: true
        font { family: Commun.police; pixelSize: (points ? 22 : 15.5) * Commun.u; weight: points ? 700 : 560; letterSpacing: points ? 1.5 * Commun.u : 0; hintingPreference: Font.PreferNoHinting }
        readonly property bool points: c.secret && !c.montrer && text !== ""
        renderType: Screen.devicePixelRatio % 1 === 0 ? Text.NativeRendering : Text.QtRendering
        echoMode: c.secret && !c.montrer ? TextInput.Password : TextInput.Normal
        passwordCharacter: "•"
        inputMethodHints: Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText | (c.secret ? Qt.ImhSensitiveData : 0)
        Accessible.name: c.invite
        Accessible.passwordEdit: c.secret
        cursorVisible: visible                 // ne clignote pas : rien à redessiner pendant l'attente
        cursorDelegate: Rectangle { width: 1.5; radius: 1; color: "#ffffff"; visible: saisie.activeFocus && saisie.text !== "" }
        onAccepted: c.valide()
        Keys.onPressed: event => {
            if (event.matches(StandardKey.Undo)) event.accepted = true;      // QTBUG-103934 : pas d'annulation sur un mot de passe
        }
        Shortcut { sequence: "Ctrl+Shift+U"; enabled: saisie.activeFocus; onActivated: saisie.clear() }
    }
    T.Button {
        id: oeil
        visible: c.secret && KConfig.KAuthorized.authorize("lineedit_reveal_password")
        anchors { right: c.fleche ? aller.left : parent.right; rightMargin: (c.fleche ? 5 : 12) * Commun.u; verticalCenter: parent.verticalCenter }
        width: 32 * Commun.u; height: width
        focusPolicy: Qt.TabFocus
        hoverEnabled: true
        Accessible.name: c.montrer ? KI18n.i18ndc("libplasma6", "@action:button in text field, tooltip/accessible only, displays placeholders for characters", "Hide Password")
                                   : KI18n.i18ndc("libplasma6", "@action:button in text field, tooltip/accessible only, reveals password chracters", "Show Password")
        onClicked: { c.montrer = !c.montrer; saisie.forceActiveFocus(); }
        Keys.onEnterPressed: click()
        Keys.onReturnPressed: click()
        background: Rectangle { radius: width / 2; color: "transparent"; border { width: oeil.visualFocus ? 2 : 0; color: Qt.rgba(1, 1, 1, 0.85) } }
        contentItem: Item { Icone { anchors.centerIn: parent; nom: c.montrer ? "oeil-non" : "oeil"; opacity: oeil.hovered ? 1 : 0.7 } }
    }
    T.Button {
        id: aller
        visible: c.fleche
        anchors { right: parent.right; rightMargin: 5 * Commun.u; verticalCenter: parent.verticalCenter }
        width: 36 * Commun.u; height: width
        focusPolicy: Qt.TabFocus
        hoverEnabled: true
        Accessible.name: c.nomFleche
        onClicked: c.valide()
        Keys.onEnterPressed: click()
        Keys.onReturnPressed: click()
        background: Rectangle {
            radius: width / 2
            gradient: Gradient {
                GradientStop { position: 0; color: "#6a8dff" }
                GradientStop { position: 1; color: "#4f6dff" }
            }
            Rectangle { anchors.fill: parent; radius: width / 2; color: "#ffffff"; opacity: aller.down ? 0.2 : aller.hovered ? 0.12 : 0 }
            Rectangle { anchors.fill: parent; radius: width / 2; color: "transparent"; border { width: aller.visualFocus ? 2 : 0; color: Qt.rgba(1, 1, 1, 0.9) } }
        }
        contentItem: Item { Icone { anchors.centerIn: parent; nom: "fleche"; taille: 18; mirror: c.LayoutMirroring.enabled } }
    }
    function forceActiveFocusSaisie(): void { saisie.forceActiveFocus(Qt.TabFocusReason); }
}
