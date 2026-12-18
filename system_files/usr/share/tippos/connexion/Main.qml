// Écran de connexion TippOS, ouvert par plasma-login-greeter (voir build_files/verrou.py). Le déroulement est celui de Main.qml et Login.qml de
// Plasma Login Manager 6.8 : SPDX-FileCopyrightText: Oliver Beard, David Edmundson ; SPDX-License-Identifier: LGPL-2.0-or-later
// S'il ne se charge pas, l'écran de KDE s'ouvre à la place.
import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.keyboardindicator as KeyboardIndicator
import org.kde.plasma.workspace.keyboardlayout as Keyboards
import org.kde.plasma.login as PlasmaLogin
import org.tippos.seance

Item {
    id: root
    anchors.fill: parent
    readonly property real u: Commun.u
    readonly property var etat: PlasmaLogin.GreeterState
    property string notificationMessage
    property bool enCours: false               // mot de passe envoyé, réponse attendue
    property bool entre: false                 // accepté : tout s'efface
    readonly property bool parNom: etat.loginState === PlasmaLogin.GreeterState.LoginState.UserPrompt || etat.beyondUserLimit
    readonly property bool avecMotDePasse: parNom || (liste.currentItem?.needsPassword ?? true)
    readonly property bool reveille: etat.activeWindow === Window.window

    LayoutMirroring.enabled: Qt.application.layoutDirection === Qt.RightToLeft
    LayoutMirroring.childrenInherit: true

    function viser() {
        (parNom && !compte.text ? compte.texte : avecMotDePasse ? secret.texte : entrer).forceActiveFocus(Qt.TabFocusReason);
    }
    function connecter() {
        if (!reveille || enCours) return;
        const nom = parNom ? compte.text : liste.currentItem?.nomCompte ?? "";
        const mot = avecMotDePasse ? secret.text : "";
        if (!nom) { viser(); return; }
        enCours = true;
        notificationMessage = "";
        etat.handleLoginRequest(nom, mot);
    }
    // Plusieurs écrans : chacun a sa fenêtre, GreeterState leur fait partager ce qui est tapé
    function recevoir() {
        secret.text = parNom ? etat.userPromptPassword : etat.userListPassword;
        if (parNom) compte.text = etat.userPromptUsername || PlasmaLogin.StateConfig.lastLoggedInUser;
    }
    onParNomChanged: { notificationMessage = ""; recevoir(); Qt.callLater(viser); }
    onReveilleChanged: if (reveille) Qt.callLater(viser)
    Component.onCompleted: { recevoir(); secret.montrer = etat.showPassword; viser(); }

    Connections {
        target: root.etat
        function onUserListPasswordChanged() { if (!root.parNom && secret.text !== root.etat.userListPassword) secret.text = root.etat.userListPassword; }
        function onUserPromptPasswordChanged() { if (root.parNom && secret.text !== root.etat.userPromptPassword) secret.text = root.etat.userPromptPassword; }
        function onUserPromptUsernameChanged() { if (root.parNom && compte.text !== root.etat.userPromptUsername) compte.text = root.etat.userPromptUsername; }
        function onUserListIndexChanged() { if (liste.currentIndex !== root.etat.userListIndex) liste.currentIndex = root.etat.userListIndex; }
        function onShowPasswordChanged() { if (secret.montrer !== root.etat.showPassword) secret.montrer = root.etat.showPassword; }
    }
    Connections {
        target: PlasmaLogin.Authenticator
        function onInformationMessage(message) { notificationResetTimer.stop(); root.notificationMessage = message; }
        function onLoginFailed() {
            root.notificationMessage = Commun.t("That is not it. Try again.", "Ce n'est pas ça. Réessaie.", "違うようです。もう一度入力してください。", i18nd("plasma_login", "Login Failed"));
            notificationResetTimer.restart();
            root.enCours = false;
            if (Kirigami.Units.longDuration > 0) refus.restart();
            root.viser();
        }
        function onLoginSucceeded() { root.entre = true; }
    }
    Timer { id: notificationResetTimer; interval: 3000; onTriggered: root.notificationMessage = "" }
    KeyboardIndicator.KeyState { id: capsLockState; key: Qt.Key_CapsLock }

    PlasmaLogin.GreeterEventFilter {
        window: root.Window.window
        // plus tard : sinon la touche Entrée qui réveille l'écran enverrait aussi le mot de passe
        onKeyPressed: Qt.callLater(() => root.etat.activateWindow(root.Window.window))
        onEscapeKeyPressed: {
            root.etat.timeoutWindow(root.Window.window);
            if (Keyboards.KWinVirtualKeyboard.visible) Keyboards.KWinVirtualKeyboard.active = false;
            root.etat.clearPasswords();
            menuSession.ouvert = false;
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.reveille ? Qt.ArrowCursor : Qt.BlankCursor
        onPressed: { root.etat.activateWindow(Window.window); menuSession.ouvert = false; }
        onPositionChanged: root.etat.activateWindow(Window.window)

        Horloge {
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.round(parent.height * 88 / 1080)
            visible: PlasmaLogin.Settings.showClock && opacity > 0
            opacity: root.entre || (root.reveille && y + height + 12 * root.u > centre.y) ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: Kirigami.Units.longDuration } }
        }

        FocusScope {
            id: centre
            focus: true
            enabled: !root.enCours
            width: parent.width
            height: 202 * root.u + (compte.visible ? 58 * root.u : 0)
            readonly property real bas: parent.height - 154 * root.u - height
            y: Math.round(Keyboards.KWinVirtualKeyboard.visible ? Math.min(bas, parent.height * 0.5 - height) : bas)
            Behavior on y { NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic } }
            opacity: root.reveille && !root.entre ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Kirigami.Units.longDuration } }
            transform: Translate { id: decalage }
            SequentialAnimation {
                id: refus
                NumberAnimation { target: decalage; property: "x"; to: -12 * root.u; duration: 60; easing.type: Easing.OutQuad }
                NumberAnimation { target: decalage; property: "x"; to: 10 * root.u; duration: 80; easing.type: Easing.InOutQuad }
                NumberAnimation { target: decalage; property: "x"; to: -6 * root.u; duration: 80; easing.type: Easing.InOutQuad }
                NumberAnimation { target: decalage; property: "x"; to: 0; duration: 90; easing.type: Easing.InOutQuad }
            }

            // Les comptes : celui du milieu est choisi, les autres sont plus petits, de chaque côté
            ListView {
                id: liste
                visible: !root.parNom
                width: parent.width
                height: 146 * root.u
                orientation: ListView.Horizontal
                interactive: count > 1
                model: PlasmaLogin.UserModel
                readonly property real pas: 160 * root.u
                highlightRangeMode: ListView.StrictlyEnforceRange
                preferredHighlightBegin: width / 2 - pas / 2
                preferredHighlightEnd: preferredHighlightBegin
                highlightMoveDuration: Kirigami.Units.longDuration
                currentIndex: root.etat.userListIndex
                onCurrentIndexChanged: if (currentIndex >= 0 && root.etat.userListIndex !== currentIndex) root.etat.userListIndex = currentIndex
                delegate: Item {
                    id: d
                    required property int index
                    required property var model
                    readonly property string nomCompte: model.name
                    readonly property string nomComplet: model.realName || model.name
                    readonly property bool needsPassword: model.needsPassword ?? true
                    readonly property bool choisi: ListView.isCurrentItem
                    width: liste.pas
                    height: liste.height
                    opacity: choisi ? 1 : survol.containsMouse ? 0.85 : 0.6
                    Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration * 1.2 } }
                    Avatar {
                        id: tete
                        anchors.horizontalCenter: parent.horizontalCenter
                        nom: d.nomComplet
                        image: d.model.icon || ""
                        scale: d.choisi ? 1 : 0.7
                        Behavior on scale { NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic } }
                    }
                    Texte {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 106 * root.u
                        width: Math.min(implicitWidth, liste.count > 1 ? d.width - 12 : liste.width - 48)
                        elide: Text.ElideRight
                        text: d.nomComplet
                        taille: d.choisi ? 22 : 16
                        font { weight: 700; letterSpacing: -0.264 * root.u }
                    }
                    MouseArea { id: survol; anchors.fill: parent; hoverEnabled: !d.choisi; enabled: !d.choisi; onClicked: { liste.currentIndex = d.index; secret.text = ""; root.viser(); } }
                }
            }
            Avatar { visible: root.parNom; anchors.horizontalCenter: parent.horizontalCenter; nom: compte.text || "?" }
            Texte {
                visible: root.parNom
                anchors.horizontalCenter: parent.horizontalCenter
                y: 106 * root.u
                taille: 22
                font { weight: 700; letterSpacing: -0.264 * root.u }
                text: Commun.t("Other account", "Autre compte", "別のアカウント", i18nd("plasma_login", "Type in Username and Password"))
            }
            Champ {
                id: compte
                visible: root.parNom
                anchors.horizontalCenter: parent.horizontalCenter
                y: 156 * root.u
                secret: false
                fleche: false
                invite: i18nd("plasma_login", "Username")
                onTextChanged: if (root.parNom && root.etat.userPromptUsername !== text) root.etat.userPromptUsername = text
                onValide: secret.texte.forceActiveFocus()
            }
            Champ {
                id: secret
                visible: root.avecMotDePasse
                anchors.horizontalCenter: parent.horizontalCenter
                y: (compte.visible ? 214 : 156) * root.u
                focus: true
                invite: i18nd("plasma_login", "Password")
                nomFleche: i18nd("plasma_login", "Log In")
                onTextChanged: {
                    if (root.parNom) { if (root.etat.userPromptPassword !== text) root.etat.userPromptPassword = text; }
                    else if (root.etat.userListPassword !== text) root.etat.userListPassword = text;
                }
                onMontrerChanged: if (root.etat.showPassword !== montrer) root.etat.showPassword = montrer
                onValide: root.connecter()
                // champ vide : les flèches changent de compte
                texte.Keys.onLeftPressed: event => { if (text || root.parNom) event.accepted = false; else liste.decrementCurrentIndex(); }
                texte.Keys.onRightPressed: event => { if (text || root.parNom) event.accepted = false; else liste.incrementCurrentIndex(); }
            }
            Bouton {
                id: entrer
                visible: !root.avecMotDePasse
                anchors.horizontalCenter: parent.horizontalCenter
                y: 156 * root.u
                text: i18nd("plasma_login", "Log In")
                onClicked: root.connecter()
            }
            Texte {
                anchors.horizontalCenter: parent.horizontalCenter
                y: centre.height + 14 * root.u
                width: Math.min(440 * root.u, parent.width - 48)
                Accessible.role: Accessible.AlertMessage
                Accessible.name: text
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                taille: 14
                font.weight: 600
                text: [capsLockState.locked ? i18nd("plasma_login", "Caps Lock is on") : "", root.notificationMessage].filter(s => s).join("  ·  ")
            }
        }

        // En bas à gauche : le bureau à ouvrir, seulement s'il y en a plusieurs
        Item {
            id: menuSession
            property bool ouvert: false
            visible: sessions.count > 1 && boutons.visible
            opacity: boutons.opacity
            enabled: !root.enCours
            anchors { left: parent.left; bottom: parent.bottom; leftMargin: 28 * root.u; bottomMargin: 26 * root.u }
            width: 44 * root.u; height: width
            Binding { target: root.etat; property: "greeterHasSessionButtonPopup"; value: true; when: menuSession.ouvert }
            BoutonRond {
                icone: "session"
                text: i18nd("plasma_login", "Desktop Session: %1", sessions.itemAt(root.etat.sessionIndex)?.nom ?? "")
                accent: menuSession.ouvert
                onClicked: menuSession.ouvert = !menuSession.ouvert
            }
            Item {
                anchors { left: parent.left; bottom: parent.top; bottomMargin: 12 * root.u }
                width: colonne.width + 16 * root.u
                height: colonne.height + 16 * root.u
                opacity: menuSession.ouvert ? 1 : 0
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration * 1.2 } }
                Verre { anchors.fill: parent; rayon: 20 * root.u }
                Column {
                    id: colonne
                    x: 8 * root.u; y: x
                    width: 280 * root.u
                    Repeater {
                        id: sessions
                        model: PlasmaLogin.SessionModel
                        Item {
                            id: s
                            required property int index
                            required property var model
                            readonly property string nom: model.display ?? ""
                            width: colonne.width
                            height: 38 * root.u
                            activeFocusOnTab: menuSession.ouvert
                            Accessible.role: Accessible.RadioButton
                            Accessible.name: nom
                            function choisir() { root.etat.sessionIndex = index; menuSession.ouvert = false; root.viser(); }
                            Keys.onReturnPressed: choisir()
                            Keys.onSpacePressed: choisir()
                            Rectangle { anchors.fill: parent; radius: 12 * root.u; color: "#ffffff"; opacity: zoneS.containsMouse || s.activeFocus ? 0.12 : 0 }
                            Texte { anchors { left: parent.left; leftMargin: 12 * root.u; right: parent.right; rightMargin: 36 * root.u; verticalCenter: parent.verticalCenter }
                                text: s.nom; taille: 14; elide: Text.ElideRight }
                            Icone { visible: root.etat.sessionIndex === s.index; nom: "coche"; taille: 16; anchors { right: parent.right; rightMargin: 12 * root.u; verticalCenter: parent.verticalCenter } }
                            MouseArea { id: zoneS; anchors.fill: parent; hoverEnabled: true; onClicked: s.choisir() }
                        }
                    }
                }
            }
        }

        Row {
            id: boutons
            anchors { right: parent.right; bottom: parent.bottom; rightMargin: 28 * root.u; bottomMargin: 26 * root.u }
            spacing: 10 * root.u
            enabled: !root.enCours
            opacity: root.reveille && !root.entre ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: Kirigami.Units.longDuration } }
            Batterie {}
            Disposition {}
            BoutonRond {
                icone: "clavier"
                text: Keyboards.KWinVirtualKeyboard.visible ? i18ndc("plasmashellprivateplugin", "@action:button", "Hide On-Screen Keyboard") : i18ndc("plasmashellprivateplugin", "@action:button", "Show On-Screen Keyboard")
                accent: Keyboards.KWinVirtualKeyboard.visible
                onClicked: {
                    if (Keyboards.KWinVirtualKeyboard.visible) Keyboards.KWinVirtualKeyboard.active = false;
                    else { root.viser(); Keyboards.KWinVirtualKeyboard.forceActivate(); }
                }
            }
            BoutonRond {
                visible: !root.etat.beyondUserLimit
                icone: root.parNom ? "utilisateurs" : "autre"
                text: root.parNom ? i18nd("plasma_login", "List Users") : Commun.t("Other account", "Autre compte", "別のアカウント", i18ndc("plasma_login", "For switching to a username and password prompt", "Other…"))
                onClicked: root.etat.loginState = root.parNom ? PlasmaLogin.GreeterState.LoginState.UserList : PlasmaLogin.GreeterState.LoginState.UserPrompt
            }
            BoutonRond {
                icone: "hiberner"
                visible: PlasmaLogin.SessionManagement.canHibernate
                text: i18ndc("plasma_login", "Suspend to disk", "Hibernate")
                onClicked: { root.etat.clearPasswords(); PlasmaLogin.SessionManagement.hibernate(); }
            }
            BoutonRond {
                icone: "veille"
                visible: PlasmaLogin.SessionManagement.canSuspend
                text: i18ndc("plasma_login", "Suspend to RAM", "Sleep")
                onClicked: { root.etat.clearPasswords(); PlasmaLogin.SessionManagement.suspend(); }
            }
            BoutonRond {
                icone: "redemarrer"
                visible: PlasmaLogin.SessionManagement.canReboot
                text: i18nd("plasma_login", "Restart")
                onClicked: PlasmaLogin.SessionManagement.requestReboot(PlasmaLogin.SessionManagement.ConfirmationMode.Skip)
            }
            BoutonRond {
                icone: "eteindre"
                visible: PlasmaLogin.SessionManagement.canShutdown
                text: i18nd("plasma_login", "Shut Down")
                onClicked: PlasmaLogin.SessionManagement.requestShutdown(PlasmaLogin.SessionManagement.ConfirmationMode.Skip)
            }
        }
    }
}
