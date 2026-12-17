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
    // Un clic ferme l'infobulle et l'aperçu, et ils ne reviennent qu'après un départ de la souris ou un changement d'icône : l'aperçu surgissait sur la
    // fenêtre en train de s'ouvrir. Gardé ici et non dans l'icône, que Plasma recrée quand l'appli s'ouvre.
    property real tipposMuet: -1
    function tipposMilieu(t) { return tipposSurvol.hovered ? tipposSurvol.point.position.x : -1; }
    HoverHandler {
        id: tipposSurvol
        onHoveredChanged: if (!hovered) tasks.tipposMuet = -1
        onPointChanged: if (tasks.tipposMuet >= 0 && Math.abs(point.position.x - tasks.tipposMuet) > 50) tasks.tipposMuet = -1
    }
'''))

changer(f"{T}/qml/Task.qml",
 ("    onHighlightedChanged: {\n", """    onHighlightedChanged: {
        if (!inPopup) {          // TippOS : deuxième source de la loupe
            if (highlighted) tasksRoot.tipposTache = task;
            else if (tasksRoot.tipposTache === task) tasksRoot.tipposTache = null;
        }
"""),
 ("    active: !inPopup && !tasksRoot.groupDialog &&", "    active: !inPopup && tasksRoot.tipposMuet < 0 && !tasksRoot.groupDialog &&"),
 ("            if (task.active) {\n                task.hideToolTip();\n            }\n", "            if (task.active) {\n                task.hideToolTip();\n            }\n            if (!task.inPopup && task.model.IsGroupParent !== true) task.tasksRoot.tipposMuet = task.tasksRoot.tipposMilieu(task); // TippOS\n"),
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
