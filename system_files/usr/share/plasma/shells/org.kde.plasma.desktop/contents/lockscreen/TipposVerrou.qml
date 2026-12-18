// Écran de verrouillage TippOS. Le déroulement (PAM, plusieurs écrans, réveil, erreurs) est celui de LockScreenUi.qml de KDE (Plasma 6.8) :
//   SPDX-FileCopyrightText: 2014 Aleix Pol Gonzalez <aleixpol@blue-systems.com>, 2026 Kristen McWilliam
//   SPDX-License-Identifier: GPL-2.0-or-later
// « root » vient de LockScreen.qml ; authenticator, config, wallpaper et kscreenlocker_* viennent du programme.
import QtQuick
import org.kde.plasma.private.accessibility
import org.kde.plasma.workspace.keyboardlayout as Keyboards
import org.kde.plasma.private.keyboardindicator as KeyboardIndicator
import org.kde.kirigami as Kirigami
import org.kde.kscreenlocker as ScreenLocker
import org.kde.plasma.private.sessions
import org.tippos.seance

FocusScope {
    id: ui
    readonly property string domaine: "plasma_shell_org.kde.plasma.desktop"
    readonly property real u: Commun.u
    property bool expectingPrompt: false       // ce moyen d'ouverture demande-t-il de taper quelque chose
    property bool showPrompt: false            // faut-il montrer sa question
    property bool champVisible: true
    property bool sansMotDePasse: false        // ouvert sans rien taper : il reste à confirmer
    property string pendingPassword
    focus: true

    function handleMessage(msg) {
        if (!msg) return;
        if (!root.notification) root.notification += msg;
        else if (root.notification.includes(msg)) root.notificationRepeated();
        else root.notification += "\n" + msg;
        zone.uiVisible = true;
    }
    function ouvrir() {
        const password = champ.text;
        champ.montrer = false;
        if (authenticator.pamTimeout) {
            pendingPassword = password;
            champ.enabled = false;
        } else {
            authenticator.respond(password);
        }
    }

    Connections {
        target: authenticator
        function onFailed(kind) {
            if (kind != 0) return;             // vient d'un moyen sans saisie (empreinte, carte)
            const msg = Commun.t("That is not it. Try again.", "Ce n'est pas ça. Réessaie.", "違うようです。もう一度入力してください。", i18ndc(ui.domaine, "@info:status", "Unlocking failed"));
            ui.handleMessage(msg);
            root.clearPassword();
            authenticator.startAuthenticating();
            notificationRemoveTimer.restart();
            if (Kirigami.Units.longDuration > 0) refus.restart();
        }
        function onSucceeded() {
            authenticator.stopAuthenticating();
            if (!ui.expectingPrompt) Qt.quit();
            if (authenticator.hadPrompt) Qt.quit();
            else { ui.sansMotDePasse = true; confirmer.forceActiveFocus(); }
        }
        function onInfoMessageChanged() { ui.handleMessage(authenticator.infoMessage); }
        function onErrorMessageChanged() { ui.handleMessage(authenticator.errorMessage); }
        function onPromptChanged() { ui.handleMessage(authenticator.prompt); }
        function onPromptForSecretChanged() {
            champ.montrer = false;
            champ.texte.forceActiveFocus();
            if (ui.showPrompt) ui.handleMessage(authenticator.promptForSecret);
        }
        function onPamTimeoutChanged() {
            if (!authenticator.pamTimeout && ui.pendingPassword.length > 0) {
                authenticator.respond(ui.pendingPassword);
                ui.pendingPassword = "";
                champ.enabled = true;
            }
        }
    }
    Connections {
        target: root
        function onClearPassword() {
            champ.texte.forceActiveFocus();
            champ.text = "";
            champ.text = Qt.binding(() => PasswordSync.password);
        }
        function onNotificationRepeated() { if (Kirigami.Units.longDuration > 0) sursaut.restart(); }
    }

    SessionManagement { id: session; onAboutToSuspend: root.clearPassword() }
    AccessibilityStatus { id: accessibilityStatus }
    KeyboardIndicator.KeyState { id: capsLockState; key: Qt.Key_CapsLock }

    MouseArea {
        id: zone
        property bool uiVisible: false
        property bool seenPositionChange: false
        property bool blockUI: containsMouse && (ui.sansMotDePasse || champ.text.length > 0 || Keyboards.KWinVirtualKeyboard.visible)
        readonly property bool horlogeVeille: config.alwaysShowClock && !config.hideClockWhenIdle
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: uiVisible ? Qt.ArrowCursor : Qt.BlankCursor
        drag.filterChildren: true
        onPressed: uiVisible = true
        onPositionChanged: { uiVisible = seenPositionChange; seenPositionChange = true; }
        onUiVisibleChanged: {
            if (uiVisible) Window.window.requestActivate();
            if (blockUI) fadeoutTimer.running = false;
            else if (uiVisible) fadeoutTimer.restart();
            if (uiVisible) authenticator.startAuthenticating();
            else authenticator.stopAuthenticating();
        }
        onBlockUIChanged: {
            if (blockUI) { fadeoutTimer.running = false; uiVisible = true; }
            else fadeoutTimer.restart();
        }
        Keys.onEscapePressed: {                // kscreenlocker éteint l'écran : on range la saisie
            if (uiVisible) {
                uiVisible = false;
                if (Keyboards.KWinVirtualKeyboard.visible) Keyboards.KWinVirtualKeyboard.active = false;
                root.clearPassword();
            }
        }
        Keys.onPressed: event => { uiVisible = true; event.accepted = false; }

        Timer {                                // garde la vérification prête tant que le champ est à l'écran
            interval: 1000; repeat: true
            running: !authenticator.unlocked && zone.uiVisible
            onTriggered: authenticator.startAuthenticating()
        }
        Timer {
            id: fadeoutTimer
            interval: 10000
            onTriggered: if (!zone.blockUI) { champ.montrer = false; zone.uiVisible = false; }
        }
        Timer { id: notificationRemoveTimer; interval: 3000; onTriggered: root.notification = "" }
        ScreenLocker.ActiveScreenMonitor {
            lockscreenState: ScreenLocker.LockscreenState
            window: zone.Window.window
            onActiveChanged: if (!active) zone.uiVisible = false
        }

        Rectangle {                            // en veille, le fond reste net : un léger voile derrière l'heure
            width: parent.width
            height: parent.height * 0.45
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(8 / 255, 12 / 255, Commun.clair ? 90 / 255 : 24 / 255, Commun.clair ? 0.5 : 0.2) }
                GradientStop { position: 0.5; color: Qt.rgba(8 / 255, 12 / 255, Commun.clair ? 90 / 255 : 24 / 255, Commun.clair ? 0.4 : 0.12) }
                GradientStop { position: 1; color: Qt.rgba(8 / 255, 8 / 255, 24 / 255, 0) }
            }
            visible: config.alwaysShowClock
        }
        Fond {
            id: flou
            anchors.fill: parent
            source: typeof wallpaper === "undefined" ? null : wallpaper
            actif: zone.uiVisible
            onActifChanged: Commun.place++
        }

        Timer { id: patience; interval: 1500; running: true }          // fond d'écran illisible : l'heure vient quand même
        Horloge {
            // L'heure attend le fond d'écran : elle arrivait d'abord seule, sur du noir
            readonly property bool fondPret: typeof wallpaper === "undefined" || !wallpaper || wallpaper.loading !== true || !patience.running
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.round(parent.height * 88 / 1080)
            visible: config.alwaysShowClock && opacity > 0
            opacity: !fondPret ? 0 : y + height + 12 * ui.u > centre.y && zone.uiVisible ? 0 : zone.uiVisible || zone.horlogeVeille ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Kirigami.Units.longDuration } }
        }

        // Photo, nom, mot de passe. Remonte quand le clavier à l'écran s'ouvre.
        FocusScope {
            id: centre
            focus: true
            width: parent.width
            height: 202 * ui.u
            readonly property real bas: parent.height - 356 * ui.u
            onYChanged: Commun.place++
            onWidthChanged: Commun.place++
            y: Math.round(Keyboards.KWinVirtualKeyboard.visible ? Math.min(bas, parent.height * 0.5 - height) : bas)
            Behavior on y { NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic } }
            opacity: zone.uiVisible ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Kirigami.Units.longDuration } }
            transform: Translate { id: decalage }
            SequentialAnimation {
                id: refus
                NumberAnimation { target: decalage; property: "x"; to: -12 * ui.u; duration: 60; easing.type: Easing.OutQuad }
                NumberAnimation { target: decalage; property: "x"; to: 10 * ui.u; duration: 80; easing.type: Easing.InOutQuad }
                NumberAnimation { target: decalage; property: "x"; to: -6 * ui.u; duration: 80; easing.type: Easing.InOutQuad }
                NumberAnimation { target: decalage; property: "x"; to: 0; duration: 90; easing.type: Easing.InOutQuad }
            }

            Avatar {
                anchors.horizontalCenter: parent.horizontalCenter
                nom: kscreenlocker_userName
                image: kscreenlocker_userImage !== "" ? "file://" + kscreenlocker_userImage.split("/").map(encodeURIComponent).join("/") : ""
            }
            Texte {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 106 * ui.u
                width: Math.min(implicitWidth, parent.width - 48)
                elide: Text.ElideRight
                text: kscreenlocker_userName
                taille: 22
                font { weight: 700; letterSpacing: -0.264 * ui.u }
            }
            Champ {
                id: champ
                fond: flou
                anchors.horizontalCenter: parent.horizontalCenter
                y: 156 * ui.u
                focus: true
                visible: ui.champVisible && !ui.sansMotDePasse
                invite: i18ndc(ui.domaine, "@info:placeholder in text field", "Password")
                nomFleche: i18ndc(ui.domaine, "@action:button accessible only", "Unlock")
                text: PasswordSync.password
                onValide: if (zone.uiVisible) ui.ouvrir()
                Binding { target: PasswordSync; property: "password"; value: champ.text }
            }
            Bouton {
                id: confirmer
                anchors.horizontalCenter: parent.horizontalCenter
                y: 156 * ui.u
                visible: ui.sansMotDePasse
                text: i18ndc(ui.domaine, "@action:button no-password unlock", "Unlock")
                onClicked: Qt.quit()
            }

            // Sous le champ : autres moyens d'ouvrir, puis messages
            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 216 * ui.u
                width: Math.min(440 * ui.u, parent.width - 48)
                spacing: 8 * ui.u
                Texte {
                    id: message
                    // Lecteur d'écran : une erreur ou une alerte (Verr. Maj.) est annoncée dès qu'elle apparaît
                    Accessible.role: Accessible.AlertMessage
                    Accessible.name: text
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    visible: text !== ""
                    taille: 14
                    font.weight: 600
                    text: {
                        const p = [];
                        if (capsLockState.locked) p.push(i18ndc(ui.domaine, "@info:status", "Caps Lock is on"));
                        if (accessibilityStatus.slowKeysEnabled) p.push(i18ndc(ui.domaine, "@info:status", "Slow Keys are enabled"));
                        if (root.notification) p.push(root.notification);
                        return p.join("  ·  ");
                    }
                    SequentialAnimation {
                        id: sursaut
                        NumberAnimation { target: message; property: "scale"; to: 1.06; duration: 110; easing.type: Easing.OutQuad }
                        NumberAnimation { target: message; property: "scale"; to: 1; duration: 140; easing.type: Easing.InQuad }
                    }
                }
                SansSaisie { kind: ScreenLocker.Authenticator.Fingerprint; label: i18ndc(ui.domaine, "@info:usagetip", "(or scan your fingerprint on the reader)") }
                SansSaisie { kind: ScreenLocker.Authenticator.Smartcard; label: i18ndc(ui.domaine, "@info:usagetip", "(or scan your smartcard)") }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: moyens.count > 1
                    spacing: 10 * ui.u
                    Repeater {
                        id: moyens
                        model: ScreenLocker.AuthenticatorModel
                        delegate: BoutonRond {
                            required property int type
                            required property string iconName
                            required property bool passwordField
                            required property bool expectingPrompt
                            required property string tooltip
                            required property bool showPrompt
                            required property bool functional
                            taille: 36
                            tailleIcone: 18
                            iconeTheme: iconName
                            fond: flou
                            text: tooltip
                            enabled: functional
                            accent: authenticator.authenticator === type
                            function choisir() {
                                authenticator.authenticator = type;
                                root.notification = "";
                                ui.champVisible = passwordField;
                                ui.expectingPrompt = expectingPrompt;
                                ui.showPrompt = showPrompt;
                            }
                            onClicked: choisir()
                            onFunctionalChanged: if (!functional) {
                                root.notification = "";
                                ui.champVisible = false;
                                ui.handleMessage(i18ndc(ui.domaine, "@info:status", "This authentication method is not functioning correctly. Please try another method, and check your system configuration."));
                            }
                            Component.onCompleted: if (accent) choisir()
                        }
                    }
                }
            }
        }

        // En bas : la musique à gauche, les boutons à droite
        Loader {
            anchors { left: parent.left; bottom: parent.bottom; leftMargin: 28 * ui.u; bottomMargin: 26 * ui.u }
            active: config.showMediaControls
            visible: boutons.visible
            opacity: boutons.opacity
            source: "TipposMusique.qml"
            onLoaded: item.fond = flou
        }
        Row {
            id: boutons
            anchors { right: parent.right; bottom: parent.bottom; rightMargin: 28 * ui.u; bottomMargin: 26 * ui.u }
            spacing: 10 * ui.u
            opacity: zone.uiVisible ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: Kirigami.Units.longDuration } }
            onWidthChanged: Commun.place++
            Batterie { fond: flou }
            Disposition { fond: flou }
            BoutonRond {
                icone: "clavier"
                fond: flou
                visible: Keyboards.KWinVirtualKeyboard.available          // pas d'écran tactile : pas de clavier à l'écran, donc pas de bouton
                text: i18ndc(ui.domaine, "Button to show/hide virtual keyboard", "Virtual Keyboard")
                accent: Keyboards.KWinVirtualKeyboard.visible
                onClicked: {
                    if (Keyboards.KWinVirtualKeyboard.visible) Keyboards.KWinVirtualKeyboard.active = false;
                    else { champ.texte.forceActiveFocus(); Keyboards.KWinVirtualKeyboard.forceActivate(); }
                }
            }
            BoutonRond {
                icone: "utilisateurs"
                fond: flou
                visible: session.canSwitchUser
                text: Commun.sansRaccourci(i18ndc(ui.domaine, "@action:button", "Switch &User"))
                onClicked: session.switchUser()
            }
            BoutonRond {
                icone: "hiberner"
                fond: flou
                visible: session.canHibernate
                text: Commun.sansRaccourci(i18ndc(ui.domaine, "@action:button", "&Hibernate"))
                onClicked: session.hibernate()
            }
            BoutonRond {
                icone: "veille"
                fond: flou
                visible: session.canSuspend
                text: Commun.sansRaccourci(i18ndc(ui.domaine, "@action:button", "Slee&p"))
                onClicked: session.suspend()
            }
        }

        Loader {                               // volume et luminosité : kscreenlocker y cherche « onScreenDisplay »
            z: 2
            active: root.viewVisible
            source: "LockOsd.qml"
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 26 * ui.u }
        }
    }

    component SansSaisie: Texte {
        id: s
        required property int kind
        required property string label
        anchors.horizontalCenter: parent?.horizontalCenter
        width: parent?.width ?? 0
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        visible: authenticator.authenticatorTypes & kind
        text: label
        taille: 14
        opacity: 0.72
        Connections {
            target: authenticator
            function onNoninteractiveError(kind, authenticator) {
                if (kind & s.kind) { s.text = Qt.binding(() => authenticator.errorMessage); if (Kirigami.Units.longDuration > 0) refus.restart(); retour.restart(); }
            }
        }
        Timer { id: retour; interval: Kirigami.Units.humanMoment; onTriggered: s.text = Qt.binding(() => s.label) }
    }
}
