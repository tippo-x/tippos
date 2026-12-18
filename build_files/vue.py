#!/usr/bin/python3
"""Vue d'ensemble TippOS (Win+W) : l'effet « overview » de KWin, à la même version, avec notre dessin.   vue.py <sources de KWin> <dossier à compiler> <version>
Le QML d'origine est enfermé dans la bibliothèque de KWin : on fabrique donc un effet à part, « tippos_vue ». Gestes, raccourcis et recherche restent ceux de KDE.
Si notre vue échoue, la coquille (vue.Main.qml) ouvre celle de KWin, toujours présente dans la bibliothèque ; si la coquille elle-même est illisible, l'effet charge celle de KWin. S'arrête en erreur si la source a changé."""
import json, os, re, shutil, sys
try: import mesures as M
except Exception as e: sys.exit(f"mesures.py illisible ({e}) : la vue d'ensemble garde celle de KWin")
ICI = os.path.dirname(os.path.abspath(__file__)); SRC, O, V = sys.argv[1:4]
VUE, TAS = f"{SRC}/src/plugins/overview", f"{SRC}/src/plugins/private/qml"
os.makedirs(O, exist_ok=True)
lire = lambda p: open(p, encoding="utf-8").read().replace("\r\n", "\n")
def ecrire(n, t): open(f"{O}/{n}", "w", encoding="utf-8", newline="\n").write(t)
def changer(nom, t, *paires):
    for a, b, *n in paires:
        n = n[0] if n else 1
        if t.count(a) != n: sys.exit(f"::error::Vue : {nom} a changé ({t.count(a)} fois au lieu de {n}) : {a[:120]!r}")
        t = t.replace(a, b)
    return t
def bloc(nom, t, debut, fin):                                          # de debut (compris) à fin (non compris)
    i = t.find(debut); j = t.find(fin, i + 1)
    if i < 0 or j < 0 or t.count(debut) != 1: sys.exit(f"::error::Vue : {nom} a changé, introuvable : {debut[:80]!r}")
    return t[i:j]
def renommer(t):                                                       # nos copies portent un autre nom : celui du module de KWin l'emporterait
    return re.sub(r"\bDesktopBar\b(?= \{)", "Barre", re.sub(r"\bWindowHeap\b", "Tas", re.sub(r"\bWindowHeapDelegate\b", "Vignette", t)))

# ---- 1. L'écran
m = lire(f"{VUE}/Main.qml")
champ = bloc("Main.qml", m, "        PlasmaExtras.SearchField {", "\n    }\n\n    property var currentGeometry")
m = changer("Main.qml", m,
    (champ, '''        T.TextField {
            id: searchField
            anchors { top: parent.top; horizontalCenter: parent.horizontalCenter }
            width: Math.min(parent.width - 40, 360)
            height: 40
            leftPadding: 44; rightPadding: 18
            verticalAlignment: Text.AlignVCenter
            color: Kirigami.Theme.textColor
            selectionColor: "#5d7dff"; selectedTextColor: "#fff"
            placeholderText: Titres.choisir({ en: "Search…", fr: "Rechercher…", ja: "検索…", ko: "검색…", de: "Suchen…", es: "Buscar…" }, Qt.locale().name)
            font { family: Kirigami.Theme.defaultFont.family; pixelSize: 15; weight: 500; hintingPreference: Font.PreferNoHinting }
            Accessible.role: Accessible.EditableText
            Accessible.name: placeholderText
            focus: enabled
            readOnly: gridVal == 1
            onReadOnlyChanged: {
                text = ""
                effect.searchText = ""
                effect.searchTextChanged()
            }
            text: effect.searchText
            // not onTextEdited so that the UI always stays in sync
            onTextChanged: {
                effect.searchText = text;
                allDesktopHeaps.currentHeap.resetSelected();
                allDesktopHeaps.currentHeap.selectNextItem(WindowHeap.Direction.Down);
                searchField.focus = true;
            }
            background: Rectangle {
                radius: 20
                color: Qt.alpha(Kirigami.Theme.textColor, container.lightBackground ? .07 : .10)
                border { width: searchField.text.length > 0 ? 1.5 : 1; color: searchField.text.length > 0 ? "#6a8dff" : Qt.alpha(Kirigami.Theme.textColor, .16) }
                Kirigami.Icon { x: 15; anchors.verticalCenter: parent.verticalCenter; width: 18; height: 18; source: "search-symbolic"; isMask: true; color: Kirigami.Theme.textColor; opacity: .7 }
            }
            Text {
                x: searchField.leftPadding
                anchors.verticalCenter: parent.verticalCenter
                visible: searchField.text.length === 0 && searchField.preeditText.length === 0
                text: searchField.placeholderText
                color: searchField.color; opacity: .55
                font: searchField.font
                renderType: Screen.devicePixelRatio % 1 === 0 ? Text.NativeRendering : Text.QtRendering
            }
        }'''),
    ("import QtQuick.Layouts\n", "import QtQuick.Layouts\nimport QtQuick.Templates as T\n"),
    ("import org.kde.kcmutils as KCM\n", 'import org.kde.kcmutils as KCM\nimport "titres.js" as Titres\n'),
    # Un seul bureau : la grille compte deux colonnes, la deuxième case est vide
    ("        let newIndex = y * container.columns + x;\n", "        let newIndex = y * container.columns + x;\n        if (newIndex >= allDesktopHeaps.count) {\n            return false;\n        }\n"),
    ("        opacity: 0.7\n        color: Kirigami.Theme.backgroundColor\n", '        opacity: container.lightBackground ? .60 : .62\n        color: container.lightBackground ? "#f4f5fd" : "#121226"\n'),
    ("height: bar.implicitHeight + 2 * Kirigami.Units.smallSpacing", "height: bar.implicitHeight"),
    ("width: bar.implicitWidth + 2 * Kirigami.Units.smallSpacing", "width: bar.implicitWidth"),
    ("        anchors.topMargin: Kirigami.Units.largeSpacing\n        height: searchField.height + 1 * Kirigami.Units.largeSpacing\n", f"        anchors.topMargin: {M.MARGE_PANNEAU}\n        height: 48\n"),
    ("property int minX: Kirigami.Units.largeSpacing + (container.verticalDesktopBar ? desktopBar.width : 0)", "property int minX: container.verticalDesktopBar ? desktopBar.width : 0"),
    ("property int minY: Kirigami.Units.largeSpacing + topBar.height + (container.verticalDesktopBar ? 0 : desktopBar.height)", "property int minY: 12 + topBar.height + (container.verticalDesktopBar ? 20 : desktopBar.height)"),
    ("- Kirigami.Units.gridUnit * 2\n", "- 36\n", 2),
    ("radius: Kirigami.Units.cornerRadius * (overviewVal + gridVal * 2)", "radius: 24 * (overviewVal + gridVal * Math.min(2, gridSize))"),
    ("size: Kirigami.Units.gridUnit * 2\n                            color: Qt.rgba(0, 0, 0, 0.3)\n                            yOffset: 3", "size: 60\n                            color: Qt.rgba(0, 0, .08, .46)\n                            yOffset: 18"),
    ("border.width: gridVal == 1 ? borderWidth : 0\n", "border.width: gridVal == 1 ? borderWidth : overviewVal > 0 ? 1 : 0\n"),
    ('border.color: gridVal == 1 ? borderColor : "transparent"', "border.color: gridVal == 1 ? borderColor : Qt.alpha(Kirigami.Theme.textColor, .18 * overviewVal)"),
    ("padding: Kirigami.Units.largeSpacing\n", "padding: 20\n"),
    ("            Milou.ResultsView {\n", '''            Rectangle {
                anchors { top: milouView.top; left: milouView.left; right: milouView.right; margins: -12 }
                height: Math.min(milouView.contentHeight, milouView.height) + 24
                visible: milouView.count > 0
                radius: 24
                color: container.lightBackground ? Qt.rgba(.98, .98, 1, .86) : Qt.rgba(.086, .086, .165, .80)
                border { width: 1; color: Qt.alpha(Kirigami.Theme.textColor, .16) }
            }

            Milou.ResultsView {
'''),
    ("                anchors.bottom: parent.bottom\n                anchors.horizontalCenter: parent.horizontalCenter\n                width: parent.width / 2\n",
     "                anchors.bottom: parent.bottom\n                anchors.bottomMargin: 36\n                anchors.horizontalCenter: parent.horizontalCenter\n                width: Math.min(720, parent.width - 72)\n"),
    ("placeholderMessage.height - Kirigami.Units.largeSpacing", "placeholderMessage.height - 72"),
    (": parent.height - Kirigami.Units.largeSpacing", ": parent.height - 60"))
ecrire("Vue.qml", renommer(m)); ecrire("DesktopView.qml", lire(f"{VUE}/DesktopView.qml"))

# ---- 2. Les fenêtres : rien sur la vignette, le nom dessous dans une pastille de verre
d = lire(f"{TAS}/WindowHeapDelegate.qml")
cadre = bloc("WindowHeapDelegate.qml", d, "            // Not using FrameSvg hover element intentionally for stylistic reasons\n", "\n            MouseArea {\n                anchors.fill: parent\n                acceptedButtons: Qt.NoButton")
icone = bloc("WindowHeapDelegate.qml", d, "        Kirigami.Icon {\n            id: icon\n", "\n        HoverHandler {\n            id: hoverHandler")
fermer = bloc("WindowHeapDelegate.qml", d, "            sourceComponent: PC3.Button {", "\n        }\n\n        Component.onDestruction")
d = changer("WindowHeapDelegate.qml", d,
    (cadre, '''            // Une fenêtre de verre n'est plus floutée dans une vignette : sans ce fond, les vagues du fond d'écran passaient en travers du texte
            Rectangle {
                z: -1
                anchors.fill: parent
                radius: 20 * Math.min(1, mainContent.width / Math.max(1, thumb.naturalWidth))
                color: Kirigami.Theme.backgroundColor
                opacity: .92 * partialActivationFactor
                visible: !thumb.activeHidden
            }
            Rectangle {
                anchors { fill: parent; margins: -6.5 }
                // Suit l'arrondi de la fenêtre (mesures.py), réduit comme elle
                radius: 20 * Math.min(1, mainContent.width / Math.max(1, thumb.naturalWidth)) + 6.5
                color: "transparent"
                border { width: 3; color: "#6a8dff" }
                opacity: !thumb.windowHeap.dragActive && (hoverHandler.hovered || (thumb.selected && Window.window?.activeFocusItem)) && windowHeap.effectiveOrganized ? 1 : 0
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration * 1.2 } }
            }
'''),
    (icone, '''        Rectangle {
            id: etiquette
            readonly property bool clair: Kirigami.Theme.backgroundColor.hslLightness > .5
            readonly property string nom: Titres.titre(thumb.window.caption, thumb.window.desktopFileName, thumb.window.resourceClass, Qt.locale().name)
            readonly property bool nomme: nom.length > 0 && thumb.windowTitleVisible
            height: 34
            width: nomme ? Math.min(Math.max(thumb.width, 132), Math.ceil(intitule.implicitWidth) + 52) : 34
            x: Math.round((mainContent.width - width) / 2)
            y: Math.round(mainContent.height) + 12
            radius: 17
            color: clair ? Qt.rgba(.98, .98, 1, .88) : Qt.rgba(.086, .086, .165, .78)
            border { width: 1; color: clair ? Qt.rgba(.11, .11, .19, .10) : Qt.rgba(1, 1, 1, .17) }
            opacity: partialActivationFactor
            visible: !thumb.activeHidden && !activeDragHandler.active && !returnAnimation.running
            Kirigami.Icon {
                id: icon
                x: 5; y: 5; width: 24; height: 24
                source: thumb.window.icon
            }
            Text {
                id: intitule
                visible: etiquette.nomme
                anchors { left: icon.right; leftMargin: 8; right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                text: etiquette.nom
                textFormat: Text.PlainText
                elide: Text.ElideRight; maximumLineCount: 1
                color: Kirigami.Theme.textColor
                font { family: Kirigami.Theme.defaultFont.family; pixelSize: 14; weight: 600; letterSpacing: -.07; hintingPreference: Font.PreferNoHinting }
                renderType: Screen.devicePixelRatio % 1 === 0 ? Text.NativeRendering : Text.QtRendering
            }
        }
'''),
    (fermer, '''            sourceComponent: Rond {
                text: i18ndc("kwin", "@info:tooltip as in: 'close this window'", "Close window")
                onClicked: thumb.window.closeWindow();
            }'''),
    ("                margins: Kirigami.Units.smallSpacing\n", "                margins: 8\n"),
    ("bottomMargin: icon.height / 4 + (caption.visible ? caption.height + Kirigami.Units.smallSpacing : 0) + Kirigami.Units.largeSpacing", "bottomMargin: 12 + 34 + 10"),
    ("import org.kde.ksvg as KSvg\n", 'import "titres.js" as Titres\n'))
ecrire("Vignette.qml", renommer(d)); ecrire("Tas.qml", renommer(lire(f"{TAS}/WindowHeap.qml")))
for f in ("Main.qml", "Secours.qml", "Barre.qml", "Rond.qml", "titres.js"): shutil.copyfile(f"{ICI}/vue.{f}", f"{O}/{f}")

# ---- 3. Le programme : notre écran d'abord, celui de KWin si le nôtre ne s'ouvre pas
def classe(t): return t.replace("OverviewEffect", "VueTippos").replace("OverviewConfig", "ReglagesVue")
h = changer("overvieweffect.h", lire(f"{VUE}/overvieweffect.h"), ("    void deactivateNow();\n", "    void deactivateNow();\n    bool voulue() const;\n    void lancer();\n    void charger();\n    void revenir();\n"),
            ("    QTimer *m_shutdownTimer;\n", "    QTimer *m_shutdownTimer;\n    bool m_origine = false;\n    bool m_charge = false;\n    QQmlComponent *m_coquille = nullptr;\n    QQmlComponent *m_avance = nullptr;\n"))
c = lire(f"{VUE}/overvieweffect.cpp")
charge = bloc("overvieweffect.cpp", c, "    auto delegate = new QQmlComponent(effects->qmlEngine(), this);\n", "}\n\nOverviewEffect::~OverviewEffect()")
c = changer("overvieweffect.cpp", c,
    # Rien n'est lu au démarrage de KWin : l'écran, ses modules QML et ses vignettes n'existent qu'à la première ouverture
    (charge, '''    // Vue TippOS : le QML n'est lu qu'à la première ouverture (charger), puis reste en mémoire pour les suivantes.
    // Pour que cette première ouverture n'attende pas le disque, les fichiers que la vue lira sont posés dans le cache du disque (pas dans KWin) peu après la connexion
    QTimer::singleShot(20s, this, []() {
        QThread *fil = QThread::create([]() {
            const QStringList dossiers = {u"/usr/lib64/qt6/qml/org/kde/kirigami"_s, u"/usr/lib64/qt6/qml/org/kde/plasma"_s, u"/usr/lib64/qt6/qml/org/kde/milou"_s, u"/usr/lib64/qt6/qml/org/kde/kwin"_s,
                                          u"/usr/lib64/qt6/qml/org/kde/ksvg"_s, u"/usr/lib64/qt6/qml/org/kde/kcmutils"_s, u"/usr/lib64/qt6/qml/org/kde/kitemmodels"_s, u"/usr/lib64/qt6/qml/org/kde/config"_s,
                                          u"/usr/lib64/qt6/plugins/kf6/krunner"_s};
            const auto chaud = [](const QString &chemin) {
                const int fd = ::open(QFile::encodeName(chemin).constData(), O_RDONLY | O_CLOEXEC);
                if (fd >= 0) {
                    ::posix_fadvise(fd, 0, 0, POSIX_FADV_WILLNEED);
                    ::close(fd);
                }
            };
            for (const QString &d : dossiers) {
                QDirIterator it(d, QDir::Files, QDirIterator::Subdirectories);
                while (it.hasNext()) {
                    chaud(it.next());
                }
            }
            const auto libs = QDir(u"/usr/lib64"_s).entryList({u"libKirigami*"_s, u"libMilou*"_s, u"libPlasmaQuick*"_s, u"libKF6Baloo*"_s, u"libplasma*"_s, u"libKF6Plasma*"_s}, QDir::Files);
            for (const QString &l : libs) {
                chaud(u"/usr/lib64/"_s + l);
            }
        });
        QObject::connect(fil, &QThread::finished, fil, &QObject::deleteLater);
        fil->start(QThread::IdlePriority);
    });
'''),
    ("            setRunning(true);\n", "            lancer();\n", 2),
    ("        if (m_overviewState->status() == EffectTogglableState::Status::Inactive) {\n            setRunning(false);\n",
     "        if (m_overviewState->status() == EffectTogglableState::Status::Inactive) {\n            setRunning(false);\n            // Les vignettes et la scène viennent d'être détruites : rendre au système la mémoire qu'elles ont laissée dans le tas de KWin\n            effects->qmlEngine()->collectGarbage();\n            malloc_trim(0);\n"),
    ("using namespace std::chrono_literals;\n", "using namespace std::chrono_literals;\nusing namespace Qt::StringLiterals;\n"),
    ("#include <QAction>\n", "#include <QAction>\n#include <QDirIterator>\n#include <QFile>\n#include <QQmlEngine>\n#include <QThread>\n#include <fcntl.h>\n#include <malloc.h>\n#include <unistd.h>\n"),
    ("void OverviewEffect::cycle()\n", '''bool OverviewEffect::voulue() const
{
    using S = EffectTogglableState::Status;
    const auto actif = [](S s) {
        return s == S::Activating || s == S::Active;
    };
    return actif(m_overviewState->status()) || actif(m_gridState->status());
}

// Démarre l'effet si la vue est prête ; sinon la lit en arrière-plan (KWin ne gèle pas) et démarre dès qu'elle l'est
void OverviewEffect::lancer()
{
    if (isRunning()) {
        return;
    }
    if (delegate() && delegate()->isReady()) {
        setRunning(true);
        return;
    }
    charger();
}

void OverviewEffect::charger()
{
    if (m_charge) {
        return;
    }
    m_charge = true;
    m_coquille = new QQmlComponent(effects->qmlEngine(), this);
    // Main.qml n'est qu'une coquille : la vraie vue est lue en même temps, pour que la première ouverture n'attende qu'une fois
    m_avance = new QQmlComponent(effects->qmlEngine(), this);
    auto fini = [this]() {
        if (!m_charge || m_coquille->isLoading() || m_avance->isLoading()) {
            return;
        }
        m_charge = false;
        if (m_coquille->isError()) {
            qWarning() << "Vue TippOS :" << m_coquille->errorString();
            revenir();
        } else if (!m_origine) {
            setDelegate(m_coquille);
        }
        if (voulue() && delegate() && delegate()->isReady()) {
            lancer();
        }
    };
    m_coquille->loadFromModule(QStringLiteral("org.tippos.vue"), QStringLiteral("Main"), QQmlComponent::Asynchronous);
    m_avance->loadFromModule(QStringLiteral("org.tippos.vue"), QStringLiteral("Vue"), QQmlComponent::Asynchronous);
    connect(m_coquille, &QQmlComponent::statusChanged, this, fini);
    connect(m_avance, &QQmlComponent::statusChanged, this, fini);
    fini();
}

void OverviewEffect::revenir()
{
    if (m_origine) {
        return;
    }
    m_origine = true;
    qWarning() << "Vue TippOS : reprise de la vue d'ensemble de KWin";
    auto origine = new QQmlComponent(effects->qmlEngine(), this);
    origine->loadFromModule(QStringLiteral("org.kde.kwin.overview"), QStringLiteral("Main"));
    setDelegate(origine);
}

void OverviewEffect::cycle()
'''))
ecrire("overvieweffect.h", classe(h)); ecrire("overvieweffect.cpp", classe(c))
ecrire("main.cpp", classe(changer("main.cpp", lire(f"{VUE}/main.cpp"), ('"metadata.json.stripped"', '"metadata.json"'))))
ecrire("overviewconfig.kcfg", lire(f"{VUE}/overviewconfig.kcfg")); ecrire("overviewconfig.kcfgc", classe(lire(f"{VUE}/overviewconfig.kcfgc")))
ecrire("metadata.json", json.dumps({"KPlugin": {"Category": "Window Management", "EnabledByDefault": False, "License": "GPL", "Name": "Overview (TippOS)", "Name[fr]": "Vue d'ensemble (TippOS)", "Name[ja]": "オーバービュー (TippOS)",
    "Description": "All your windows and desktops at a glance", "Description[fr]": "Toutes tes fenêtres et tes bureaux d'un coup d'œil", "Description[ja]": "すべてのウィンドウとデスクトップを一目で"}}, ensure_ascii=False, indent=1))
ecrire("qmldir", "module org.tippos.vue\n" + "".join(f"{n} 1.0 {n}.qml\n" for n in ("Main", "Vue", "Secours", "Barre", "DesktopView", "Rond", "Tas", "Vignette")))
ecrire("CMakeLists.txt", '''cmake_minimum_required(VERSION 3.22)
project(tippos_vue VERSION @V@)
set(CMAKE_CXX_STANDARD 23)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
find_package(ECM 6.0.0 REQUIRED NO_MODULE)
set(CMAKE_MODULE_PATH ${ECM_MODULE_PATH})
include(KDEInstallDirs)
include(KDECMakeSettings)
include(KDECompilerSettings NO_POLICY_SCOPE)
find_package(Qt6 REQUIRED COMPONENTS Core Gui Qml Quick)
find_package(KF6 6.0.0 REQUIRED COMPONENTS Config CoreAddons GlobalAccel I18n Runner)
find_package(KWin REQUIRED)
kcoreaddons_add_plugin(tippos_vue SOURCES main.cpp overvieweffect.cpp INSTALL_NAMESPACE "kwin/effects/plugins")
target_compile_definitions(tippos_vue PRIVATE -DTRANSLATION_DOMAIN="kwin")
kconfig_add_kcfg_files(tippos_vue overviewconfig.kcfgc)
qt_add_resources(tippos_vue "vue" PREFIX "/qt/qml/org/tippos/vue" FILES qmldir Main.qml Vue.qml Secours.qml Barre.qml DesktopView.qml Rond.qml Tas.qml Vignette.qml titres.js)
target_link_libraries(tippos_vue PRIVATE KWin::kwin KF6::ConfigGui KF6::GlobalAccel KF6::I18n KF6::Runner Qt6::Quick)
'''.replace("@V@", V))
print("Vue TippOS prête à compiler")
