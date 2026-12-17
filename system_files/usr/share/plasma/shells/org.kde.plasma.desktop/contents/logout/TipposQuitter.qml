// Avatar, « À bientôt », les choix et le compte à rebours. Le déroulement (30 s, une touche l'arrête, mises à jour en attente) est celui de KDE.
import QtQuick
import org.kde.coreaddons as KCoreAddons
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.sessions
import org.tippos.seance
import "timer.js" as AutoTriggerTimer

FocusScope {
    id: q
    readonly property string domaine: "plasma_shell_org.kde.plasma.desktop"
    readonly property real u: Commun.u
    readonly property Item hostRoot: parent
    readonly property string choisi: sdtype === ShutdownType.ShutdownTypeReboot ? "redemarrer" : sdtype === ShutdownType.ShutdownTypeNone ? "deconnecter" : "eteindre"
    readonly property string nom: compte.fullName || compte.loginName
    anchors.fill: parent
    focus: true

    opacity: 0
    onHostRootChanged: if (hostRoot) { apparition.restart(); viser(); }
    ParallelAnimation {
        id: apparition
        NumberAnimation { target: q; property: "opacity"; from: 0; to: 1; duration: Kirigami.Units.longDuration > 1 ? 200 : 0; easing.type: Easing.OutCubic }
        NumberAnimation { target: glisse; property: "y"; from: Kirigami.Units.longDuration > 1 ? 8 : 0; to: 0; duration: 200; easing.type: Easing.OutCubic }
    }
    transform: Translate { id: glisse }

    function boutons() { return Array.from(rangee.children).filter(b => b.visible && b.enabled && b.nomChoix); }
    function viser() {
        const l = boutons();
        const b = l.find(x => x.nomChoix === choisi) ?? l[0];
        if (b) b.forceActiveFocus();
    }
    function deplacer(sens) {
        const l = boutons();
        if (l.length) l[(l.findIndex(b => b.activeFocus) + sens + l.length) % l.length].forceActiveFocus();
    }
    Component.onCompleted: viser()
    Keys.onLeftPressed: deplacer(LayoutMirroring.enabled ? 1 : -1)
    Keys.onRightPressed: deplacer(LayoutMirroring.enabled ? -1 : 1)

    KCoreAddons.KUser { id: compte }
    SessionsModel { id: autres; includeUnusedSessions: false; includeOwnSession: false }

    Avatar {
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(parent.height / 2 - 218 * q.u)
        nom: q.nom
        image: compte.faceIconUrl.toString()
    }
    Texte {
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(parent.height / 2 - 110 * q.u)
        width: Math.min(implicitWidth, parent.width - 48)
        elide: Text.ElideRight
        taille: 22
        font { weight: 700; letterSpacing: -0.264 * q.u }
        text: ["en", "fr", "ja"].includes(Commun.langue) ? Commun.t("See you soon, " + q.nom, "À bientôt, " + q.nom, "またね、" + q.nom + "さん", "") : q.nom
    }
    Row {
        id: rangee
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(parent.height / 2 - 10 * q.u)
        spacing: 22 * q.u
        Choix {
            nomChoix: "veille"
            visible: spdMethods.SuspendState
            text: Commun.t("Sleep", "Veille", "スリープ", i18ndc(q.domaine, "Suspend to RAM", "Slee&p"))
            onClicked: q.hostRoot.sleepRequested()
        }
        Choix {
            nomChoix: "hiberner"
            visible: spdMethods.HibernateState
            text: Commun.sansRaccourci(i18nd(q.domaine, "&Hibernate"))
            onClicked: q.hostRoot.hibernateRequested()
        }
        Choix {
            nomChoix: "redemarrer"
            visible: maysd
            text: Commun.sansRaccourci(i18nd(q.domaine, "&Restart"))
            onClicked: softwareUpdatePending ? q.hostRoot.rebootUpdateRequested() : q.hostRoot.rebootRequested()
        }
        Choix {
            nomChoix: "eteindre"
            visible: maysd
            text: Commun.sansRaccourci(i18nd(q.domaine, "&Shut Down"))
            onClicked: softwareUpdatePending ? q.hostRoot.haltUpdateRequested() : q.hostRoot.haltRequested()
        }
        Choix {
            nomChoix: "deconnecter"
            visible: canLogout
            text: Commun.sansRaccourci(i18nd(q.domaine, "&Log Out"))
            onClicked: q.hostRoot.logoutRequested()
        }
    }
    component Choix: BoutonRond {
        property string nomChoix
        icone: nomChoix + "-grand"
        taille: 64
        tailleIcone: 26
        legende: true
        accent: activeFocus
        voile: Commun.clair ? Qt.rgba(0.12, 0.12, 0.36, 0.46) : Qt.rgba(0.22, 0.13, 0.64, 0.48)
        Keys.onPressed: event => { AutoTriggerTimer.cancelAutoTrigger(); event.accepted = false; }
    }

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(parent.height / 2 + 152 * q.u)
        width: Math.min(620 * q.u, parent.width - 48)
        spacing: 10 * q.u
        Texte {
            id: rebours
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(implicitWidth, parent.width)
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            taille: 14
            opacity: rester.containsMouse ? 1 : 0.66
            readonly property int n: q.hostRoot?.remainingTime ?? 0
            readonly property string compteRebours: {
                if (softwareUpdatePending) return q.choisi === "redemarrer" ? i18ndp(q.domaine, "Installing software updates and restarting in 1 second", "Installing software updates and restarting in %1 seconds", n)
                                                                            : i18ndp(q.domaine, "Installing software updates and shutting down in 1 second", "Installing software updates and shutting down in %1 seconds", n);
                if (q.choisi === "redemarrer") return Commun.t(`Restarting in ${n} s`, `Redémarrage dans ${n} s`, `${n} 秒後に再起動します`, i18ndp(q.domaine, "Restarting in 1 second", "Restarting in %1 seconds", n));
                if (q.choisi === "deconnecter") return Commun.t(`Logging out in ${n} s`, `Déconnexion dans ${n} s`, `${n} 秒後にログアウトします`, i18ndp(q.domaine, "Logging out in 1 second", "Logging out in %1 seconds", n));
                return Commun.t(`Shutting down in ${n} s`, `Extinction dans ${n} s`, `${n} 秒後に電源が切れます`, i18ndp(q.domaine, "Shutting down in 1 second", "Shutting down in %1 seconds", n));
            }
            readonly property string reste: Commun.t("Esc to stay", "Échap pour rester", "Esc キーで戻る", i18nd(q.domaine, "&Cancel"))
            text: q.hostRoot?.countingDown ? compteRebours + " · " + reste : reste
            Accessible.role: Accessible.Button
            Accessible.name: reste
            Accessible.onPressAction: q.hostRoot.cancelRequested()
            MouseArea {
                id: rester
                anchors { fill: parent; margins: -10 }
                hoverEnabled: true
                onClicked: q.hostRoot.cancelRequested()
            }
        }
        Info {
            visible: autres.count > 0
            text: i18ndp(q.domaine, "One other user is currently logged in. If the computer is shut down or restarted, that user may lose work.", "%1 other users are currently logged in. If the computer is shut down or restarted, those users may lose work.", autres.count)
        }
        Info {
            visible: rebootToFirmwareSetup
            text: isUefi ? i18nd(q.domaine, "When restarted, the computer will enter UEFI firmware settings.") : i18nd(q.domaine, "When restarted, the computer will enter the firmware setup screen.")
        }
        Info { visible: rebootToBootLoaderMenu; text: i18nd(q.domaine, "When restarted, the computer will enter the boot loader menu.") }
        Info { visible: rebootToBootLoaderEntry != ""; text: i18ndc(q.domaine, "%1 is a boot loader entry", "When restarted, the computer will switch to %1.", rebootToBootLoaderEntry) }
    }
    component Info: Texte {
        width: parent?.width ?? 0
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        taille: 14
        font.weight: 600
    }
}
