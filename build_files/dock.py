"""Dock TippOS : la barre d'icônes de KDE, avec loupe au survol, rebond au lancement et enfoncement au clic.
  dock.py <sources de plasma-desktop> <version>
Rien d'autre ne change. Si KDE a modifié les passages visés, on s'arrête là et l'image garde la barre d'origine."""
import sys
S, V = sys.argv[1], sys.argv[2]; T = f"{S}/applets/taskmanager"
def changer(f, *paires):
    s = open(f, encoding="utf-8").read()
    for a, b in paires:
        if s.count(a) != 1: sys.exit(f"{f} a changé : {a[:70]!r} trouvé {s.count(a)} fois")
        s = s.replace(a, b)
    open(f, "w", encoding="utf-8").write(s)

changer(f"{T}/main.xml", ("  </group>\n\n</kcfg>", '''    <entry name="tipposLoupe" type="Bool">
      <label>TippOS: magnify icons under the pointer.</label>
      <default>true</default>
    </entry>
  </group>
</kcfg>'''))

changer(f"{T}/qml/main.qml", ("    property alias taskList: taskList\n", '''    property alias taskList: taskList

    // TippOS : position de la souris le long du Dock (-1 : ailleurs)
    readonly property bool tipposLoupe: iconsOnly && !vertical && Plasmoid.configuration.tipposLoupe && Kirigami.Units.longDuration > 1
    // La zone du Dock rate parfois l'arrivée de la souris alors que l'icône, elle, la voit (infobulle affichée, aucune loupe : mesuré 2 fois sur 25 environ) :
    // l'icône survolée sert donc de deuxième source, et l'emporte si la position lue est loin d'elle.
    property Item tipposTache: null
    readonly property real tipposCentre: tipposTache ? tipposTache.x + tipposTache.width / 2 : -1
    readonly property real tipposSouris: !tipposLoupe || dragSource ? -1
        : tipposSurvol.hovered && (tipposCentre < 0 || Math.abs(tipposSurvol.point.position.x - tipposCentre) <= tipposTache.width) ? tipposSurvol.point.position.x : tipposCentre
    // Après un clic, ni infobulle ni aperçu tant que la souris n'est pas sortie de l'icône puis revenue. Aucune minuterie : seule compte la place de la souris.
    // L'état vit ici, pas dans l'icône : Plasma recrée l'icône quand le lanceur devient une fenêtre. À ce moment Qt annonce un faux départ de la souris, suivi
    // d'un retour au même point ; un vrai retour se fait toujours ailleurs que là où la souris a été vue pour la dernière fois.
    property rect tipposMuet: Qt.rect(0, 0, 0, 0)          // place de l'icône cliquée ; largeur 0 : rien n'est tu
    property point tipposDernier
    property bool tipposPartie: false
    function tipposTaire(t: Item, ici: point, dessus: bool): void {
        const o = t.mapToItem(tasks, 0, 0);
        tipposMuet = Qt.rect(o.x, o.y, t.width, t.height);
        tipposDernier = ici;
        tipposPartie = !dessus;
    }
    function tipposVue(h: HoverHandler): void {
        if (tipposMuet.width <= 0 || !h.hovered) return;
        const s = h.point.scenePosition;
        if (s.x === 0 && s.y === 0) return;                // point pas encore rempli par Qt
        const p = tasks.mapFromItem(null, s.x, s.y), r = tipposMuet;
        const dehors = p.x < r.x || p.y < r.y || p.x >= r.x + r.width || p.y >= r.y + r.height;
        if (dehors || tipposPartie && Math.abs(p.x - tipposDernier.x) + Math.abs(p.y - tipposDernier.y) > 1) tipposMuet = Qt.rect(0, 0, 0, 0);
        else { tipposDernier = p; tipposPartie = false; }
    }
    HoverHandler {
        id: tipposSurvol
        onHoveredChanged: if (hovered) tasks.tipposVue(tipposSurvol); else tasks.tipposPartie = true
        onPointChanged: tasks.tipposVue(tipposSurvol)
    }
'''))

changer(f"{T}/qml/Task.qml",
 ("    onHighlightedChanged: {\n", """    onHighlightedChanged: {
        if (!inPopup) {          // TippOS : deuxième source de la loupe
            if (highlighted) tasksRoot.tipposTache = task;
            else if (tasksRoot.tipposTache === task) tasksRoot.tipposTache = null;
        }
"""),
 ("    active: !inPopup && !tasksRoot.groupDialog &&", "    active: !inPopup && tasksRoot.tipposMuet.width <= 0 && !tasksRoot.groupDialog &&"),
 ("            if (task.active) {\n                task.hideToolTip();\n            }\n", "            if (task.active) {\n                task.hideToolTip();\n            }\n            if (!task.inPopup && !(task.model.IsGroupParent && Plasmoid.configuration.groupedTaskVisualization === 1)) { // TippOS (1 : le clic ouvre justement l'aperçu du groupe)\n                const ou = point.scenePosition;\n                task.tasksRoot.tipposTaire(task, task.tasksRoot.mapFromItem(null, ou.x, ou.y), task.containsMouse);\n                task.hideImmediately();\n            }\n"),
 ("    property bool toolTipOpen: false\n", """    property bool toolTipOpen: false
    HoverHandler {          // TippOS : la zone du Dock rate parfois la souris, l'icône jamais
        id: tipposTemoin; enabled: !task.inPopup
        onHoveredChanged: if (hovered) task.tasksRoot.tipposVue(tipposTemoin); else task.tasksRoot.tipposPartie = true
        onPointChanged: task.tasksRoot.tipposVue(tipposTemoin)
    }
    // L'aperçu ne se remplit que s'il est permis au moment où la souris arrive ; le silence levé juste après, il s'ouvrait sans contenu
    onActiveChanged: if (active && containsMouse) task.updateMainItemBindings()
    // Aperçus sans attente : Plasma attend 700 ms (PlasmaToolTips/Delay de plasmarc, commun à toutes les infobulles de la session) avant d'ouvrir
    // l'infobulle. Ici, 100 ms suffisent à ne rien ouvrir quand la souris ne fait que traverser le Dock ; c'est une attente, pas une animation :
    // le réglage de vitesse ne la change pas. Si une infobulle est déjà ouverte, Plasma passe tout de suite à la nouvelle icône (aboutToShow
    // arrive alors aussitôt et arrête la minuterie). hideToolTip() arrête celle de Plasma, qui sinon rouvrirait l'infobulle à 700 ms.
    Timer {
        id: tipposTot
        interval: 100
        onTriggered: if (task.containsMouse && task.active) { task.hideToolTip(); task.showToolTip(); }
    }
    onAboutToShow: tipposTot.stop()
    Connections {
        target: task
        function onContainsMouseChanged(): void {
            if (task.containsMouse && !task.inPopup) tipposTot.restart();
            else tipposTot.stop();
        }
    }
    // Accessibilité : la loupe remplace la surbrillance ; au clavier, rien n'indiquait donc l'icône choisie. Anneau net, contrasté en clair comme en sombre (aucune animation).
    Rectangle {
        z: 20; anchors { fill: parent; margins: 2 }
        visible: task.activeFocus && !task.inPopup
        radius: 12; color: "transparent"
        border { width: 2; color: Kirigami.Theme.textColor.hslLightness > .5 ? "#9bb0ff" : "#3b5bdb" }
    }
"""),
 ("property bool isHovered: task.highlighted && Plasmoid.configuration.taskHoverEffect", "property bool isHovered: task.highlighted && Plasmoid.configuration.taskHoverEffect && !(task.tasksRoot.tipposLoupe && !task.inPopup)"),
 ('''            id: icon

            anchors.fill: parent

            active: task.highlighted
''', '''            id: icon

            // TippOS : dessinée à sa plus grande taille puis réduite, pour rester nette sous la loupe
            readonly property bool loupe: task.tasksRoot.tipposLoupe && !task.inPopup
            readonly property real plein: loupe ? 1.22 : 1          // tient dans la hauteur du Dock : rien n'est coupé
            readonly property real portee: Math.max(1, task.width * 2.3)
            readonly property real ecart: !loupe || task.tasksRoot.tipposSouris < 0 ? portee : Math.min(portee, Math.abs(task.tasksRoot.tipposSouris - task.x - task.width / 2))
            property real zoom: (1 + (plein - 1) * (1 + Math.cos(Math.PI * ecart / portee)) / 2) * (loupe && leftTapHandler.pressed ? .88 : 1)
            property real rebond: 0
            Behavior on zoom { enabled: icon.loupe; SpringAnimation { spring: 6; damping: .42; mass: .7; epsilon: .002 } }
            SequentialAnimation on rebond {
                running: icon.loupe && task.model.IsStartup === true
                loops: Animation.Infinite
                alwaysRunToEnd: true
                NumberAnimation { to: -icon.height * .20; duration: 260; easing.type: Easing.OutQuad }
                NumberAnimation { to: 0; duration: 260; easing.type: Easing.InQuad }
                PauseAnimation { duration: 90 }
            }

            anchors.horizontalCenter: parent.horizontalCenter
            y: (parent.height - height) / 2
            width: parent.width * plein
            height: parent.height * plein
            roundToIconSize: !loupe
            transform: [
                Scale { origin.x: icon.width / 2; origin.y: icon.height / 2; xScale: icon.zoom / icon.plein; yScale: icon.zoom / icon.plein },
                Translate { y: icon.rebond }
            ]

            active: task.highlighted && !loupe
'''),
 ("            active: task.model.IsStartup\n            sourceComponent: busyIndicator", "            active: task.model.IsStartup && !icon.loupe\n            sourceComponent: busyIndicator"))

open(f"{S}/CMakeLists.txt", "w").write(f'''cmake_minimum_required(VERSION 3.16)
project(tippos-dock)
set(PROJECT_VERSION "{V}")
set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
find_package(ECM 6.30 REQUIRED NO_MODULE)
set(CMAKE_MODULE_PATH ${{ECM_MODULE_PATH}} ${{CMAKE_CURRENT_SOURCE_DIR}}/cmake/modules)
include(KDEInstallDirs)
include(KDECMakeSettings)
include(KDECompilerSettings NO_POLICY_SCOPE)
include(ECMQtDeclareLoggingCategory)
include(ECMQmlModule)
find_package(Qt6 6.11 CONFIG REQUIRED COMPONENTS Core Gui Quick Qml DBus Widgets)
find_package(KF6 6.30 REQUIRED COMPONENTS Config I18n KIO Notifications GlobalAccel CoreAddons GuiAddons DBusAddons WidgetsAddons XmlGui Service WindowSystem Package Svg)
find_package(Plasma REQUIRED)
find_package(PlasmaQuick REQUIRED)
find_package(PlasmaActivities REQUIRED)
find_package(PlasmaActivitiesStats REQUIRED)
find_package(KSysGuard REQUIRED)
find_package(LibNotificationManager REQUIRED)
add_definitions(-DQT_NO_URL_CAST_FROM_STRING)
set(KF6_MIN_VERSION "6.30.0")
add_subdirectory(applets/taskmanager)
''')
print("Dock TippOS : sources prêtes")
