import QtQuick
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.private.sessions as Sessions
import org.kde.plasma.plasma5support as P5Support
import "Textes.js" as Textes

// Menu système : clic droit sur Démarrer (le « Win+X » de Windows) et logo de la barre du haut.
Item {
    id: racine
    property Item ancre
    property int placement: PlasmaExtras.Menu.BottomPosedLeftAlignedPopup
    function tr(cle) { return Textes.t(cle, Qt.locale().name); }
    function lancer(cmd) { exec.connectSource(cmd); }
    function ouvrir() { menu.openRelative(); }

    P5Support.DataSource {
        id: exec
        engine: "executable"
        onNewData: source => disconnectSource(source)
    }
    // « Redémarrer sous Windows », seulement si ce PC a un Windows
    property bool aWindows: false
    function versWindows() { double.connectSource("pkexec /usr/libexec/tippos/windows prochain"); }
    P5Support.DataSource {
        id: double
        engine: "executable"
        connectedSources: ["/usr/libexec/tippos/windows present"]
        onNewData: (source, d) => {
            disconnectSource(source);
            if (source.endsWith("present")) racine.aWindows = d.stdout.trim() === "oui";
            else if (d["exit code"] === 0) session.requestReboot(Sessions.SessionManagement.Skip);
        }
    }
    Sessions.SessionManagement { id: session }

    PlasmaExtras.Menu {
        id: menu
        visualParent: racine.ancre
        placement: racine.placement
        PlasmaExtras.MenuItem { text: racine.tr("apropos"); icon: "computer-symbolic"; onClicked: racine.lancer("systemsettings kcm_about-distro") }
        PlasmaExtras.MenuItem { separator: true }
        PlasmaExtras.MenuItem { text: racine.tr("reglages"); icon: "settings-configure-symbolic"; onClicked: racine.lancer("systemsettings") }
        PlasmaExtras.MenuItem { text: racine.tr("logiciels"); icon: "download-symbolic"; onClicked: racine.lancer("gtk-launch io.github.kolunmi.Bazaar") }
        PlasmaExtras.MenuItem { text: racine.tr("bienvenue"); icon: "preferences-desktop-symbolic"; onClicked: racine.lancer("tippos-bienvenue") }
        PlasmaExtras.MenuItem { separator: true }
        PlasmaExtras.MenuItem { text: racine.tr("taches"); icon: "utilities-system-monitor-symbolic"; onClicked: racine.lancer("plasma-systemmonitor") }
        PlasmaExtras.MenuItem { text: racine.tr("executer"); icon: "system-run-symbolic"; onClicked: racine.lancer("krunner") }
        PlasmaExtras.MenuItem { text: racine.tr("terminal"); icon: "utilities-terminal-symbolic"; onClicked: racine.lancer("konsole") }
        PlasmaExtras.MenuItem { text: racine.tr("forcer"); icon: "window-close-symbolic"; onClicked: racine.lancer("qdbus-qt6 org.kde.KWin /KWin org.kde.KWin.killWindow") }
        PlasmaExtras.MenuItem { separator: true }
        PlasmaExtras.MenuItem { text: racine.tr("verrouiller"); icon: "system-lock-screen-symbolic"; visible: session.canLock; onClicked: session.lock() }
        PlasmaExtras.MenuItem { text: racine.tr("deconnexion"); icon: "system-log-out-symbolic"; onClicked: session.requestLogout() }
        PlasmaExtras.MenuItem { text: racine.tr("veille"); icon: "system-suspend-symbolic"; visible: session.canSuspend; onClicked: session.suspend() }
        PlasmaExtras.MenuItem { text: racine.tr("redemarrer"); icon: "system-reboot-symbolic"; onClicked: session.requestReboot() }
        PlasmaExtras.MenuItem { text: racine.tr("windows"); icon: "system-reboot-symbolic"; visible: racine.aWindows; onClicked: racine.versWindows() }
        PlasmaExtras.MenuItem { text: racine.tr("eteindre"); icon: "system-shutdown-symbolic"; onClicked: session.requestShutdown() }
    }
}
