"""Écran de connexion TippOS : le programme de KDE (Plasma Login Manager, même version que Plasma), qui ouvre notre dessin et, s'il ne se charge pas, le sien.
  verrou.py <sources de plasma-login-manager>
Si KDE a modifié les passages visés, on s'arrête là et l'image garde l'écran d'origine."""
import sys
S = sys.argv[1]; F = f"{S}/src/frontend"
def changer(f, *paires):
    s = open(f, encoding="utf-8").read()
    for a, b in paires:
        if s.count(a) != 1: sys.exit(f"{f} a changé : {a[:70]!r} trouvé {s.count(a)} fois")
        s = s.replace(a, b)
    open(f, "w", encoding="utf-8", newline="\n").write(s)

changer(f"{F}/greeter/main.cpp", ('        window->setSource(QUrl("qrc:/qt/qml/org/kde/plasma/login/Main.qml"));\n', '''        // TippOS : notre dessin, sinon celui de KDE
        window->setSource(QUrl::fromLocalFile(QStringLiteral("/usr/share/tippos/connexion/Main.qml")));
        if (window->status() != QQuickView::Ready) {
            qWarning() << "TippOS : écran de connexion illisible, celui de KDE le remplace" << window->errors();
            window->setSource(QUrl("qrc:/qt/qml/org/kde/plasma/login/Main.qml"));
        }
'''))
# Fond : même flou et même teinte que le verrouillage (le fond d'écran est dessiné par un programme à part)
changer(f"{F}/wallpaper/main.qml", ("    PlasmaLoginWallpaper.WallpaperFader {\n        anchors.fill: parent\n        factor: Window.window?.blur ? 1 : 0\n        source: wallpaperPlaceholder.children[0]\n    }\n", """    Component {
        id: kde
        PlasmaLoginWallpaper.WallpaperFader {
            factor: Window.window?.blur ? 1 : 0
            source: wallpaperPlaceholder.children[0]
        }
    }
    Loader {
        anchors.fill: parent
        source: "file:///usr/lib64/qt6/qml/org/tippos/seance/Fond.qml"
        onLoaded: if (source.toString() !== "") {
            item.source = Qt.binding(() => wallpaperPlaceholder.children[0] ?? null);
            item.actif = Qt.binding(() => Window.window?.blur ?? false);
        }
        onStatusChanged: if (status === Loader.Error) Qt.callLater(() => { sourceComponent = kde; })
    }
"""))
