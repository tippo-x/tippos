import QtQuick
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.private.sessions as Sessions
import org.kde.plasma.plasma5support as P5Support

// Menu système : logo de la barre du haut (Win+X) et clic droit sur le T du Dock. Le même fichier sert aux deux plasmoïdes.
// Le dessin (lignes, verre, accent) vient du style : build_files/menus.py
Item {
    id: racine
    property Item ancre
    property int placement: PlasmaExtras.Menu.BottomPosedLeftAlignedPopup
    readonly property bool auDessus: placement === PlasmaExtras.Menu.TopPosedLeftAlignedPopup
    readonly property var textes: ({
        apropos: ["About this PC", "À propos de ce PC", "このPCについて"],
        reglages: ["Settings", "Réglages", "設定"],
        logiciels: ["Get apps", "Installer des applis", "アプリを入手"],
        bienvenue: ["Welcome", "Bienvenue", "ようこそ"],
        taches: ["Task Manager", "Gestionnaire des tâches", "タスクマネージャー"],
        forcer: ["Force quit…", "Forcer à quitter…", "強制終了…"],
        verrouiller: ["Lock", "Verrouiller", "ロック"],
        veille: ["Sleep", "Mettre en veille", "スリープ"],
        deconnexion: ["Sign out…", "Se déconnecter…", "サインアウト…"],
        redemarrer: ["Restart…", "Redémarrer…", "再起動…"],
        windows: ["Restart into Windows", "Redémarrer sous Windows", "Windows で再起動"],
        eteindre: ["Shut down…", "Éteindre…", "シャットダウン…"],
        touches: ["Ctrl+Shift+Esc", "Ctrl+Maj+Échap", "Ctrl+Shift+Esc"]
    })
    function tr(cle) { const l = Qt.locale().name; return textes[cle][l.startsWith("fr") ? 1 : l.startsWith("ja") ? 2 : 0]; }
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

    // Barre du haut : le menu s'ouvre 12 px sous elle et à 14 px du bord de l'écran
    Item { id: repere; parent: racine.ancre; x: 8; width: parent ? parent.width : 0; height: (parent ? parent.height : 0) + (racine.auDessus ? 0 : 12) }

    component Entree: PlasmaExtras.MenuItem {
        property string cle
        property string touche
        text: racine.tr(cle) + (touche === "" ? "" : "\t" + touche)
        icon: "tippos-menu-" + ({ verrouiller: "verrou", deconnexion: "sortie" }[cle] ?? cle) + "-symbolic"
    }
    PlasmaExtras.Menu {
        id: menu
        visualParent: repere
        placement: racine.placement
        preferSeamlessEdges: racine.auDessus        // le style l'écarte alors du Dock, comme le menu des autres icônes
        Entree { cle: "apropos"; onClicked: racine.lancer("systemsettings kcm_about-distro") }
        PlasmaExtras.MenuItem { separator: true }
        Entree { cle: "reglages"; touche: "Win+I"; onClicked: racine.lancer("systemsettings") }
        Entree { cle: "logiciels"; onClicked: racine.lancer("gtk-launch io.github.kolunmi.Bazaar") }
        Entree { cle: "bienvenue"; onClicked: racine.lancer("tippos-bienvenue") }
        PlasmaExtras.MenuItem { separator: true }
        Entree { cle: "taches"; touche: racine.tr("touches"); onClicked: racine.lancer("plasma-systemmonitor") }
        Entree { cle: "forcer"; onClicked: racine.lancer("qdbus-qt6 org.kde.KWin /KWin org.kde.KWin.killWindow") }
        PlasmaExtras.MenuItem { separator: true }
        Entree { cle: "verrouiller"; touche: "Win+L"; visible: session.canLock; onClicked: session.lock() }
        Entree { cle: "veille"; visible: session.canSuspend; onClicked: session.suspend() }
        Entree { cle: "deconnexion"; onClicked: session.requestLogout() }
        Entree { cle: "redemarrer"; onClicked: session.requestReboot() }
        Entree { cle: "windows"; visible: racine.aWindows; onClicked: racine.versWindows() }
        Entree { cle: "eteindre"; onClicked: session.requestShutdown() }
    }
}
