"""Écran d'attente de TippOS : celui de KDE (ksplashqml), qui reste jusqu'à ce que le bureau soit vraiment prêt, puis s'efface en fondu.
  attente.py <dossier ksplash/ksplashqml de plasma-workspace>
KDE le ferme dès que le fond d'écran est prêt, avant la barre et le Dock, et de toute façon au bout de 30 s : on voyait donc le bureau se construire.
Si KDE a modifié les passages visés, on s'arrête là et l'image garde l'écran d'origine."""
import sys
S = sys.argv[1]
def changer(f, *paires):
    s = open(f"{S}/{f}", encoding="utf-8").read()
    for a, b in paires:
        if s.count(a) != 1: sys.exit(f"{f} a changé : {a[:70]!r} trouvé {s.count(a)} fois")
        s = s.replace(a, b)
    open(f"{S}/{f}", "w", encoding="utf-8").write(s)

changer("splashwindow.cpp", ("QTimer::singleShot(30000, this, &QWindow::close);", "QTimer::singleShot(75000, this, &QWindow::close);"))
changer("splashapp.h", ("    void setStage(int stage);\n", "    void setStage(int stage);\n    void tipposAttendre();\n"))
changer("splashapp.cpp",
 ('#include "splashwindow.h"\n', '#include "splashwindow.h"\n#include <QDBusConnectionInterface>\n#include <QElapsedTimer>\n#include <QFile>\n#include <QTimer>\n'),
 ("""    if (m_stage == 6) {
        QGuiApplication::exit(EXIT_SUCCESS);
    }
""", """    if (m_stage == 6) {
        if (m_testing) {
            QGuiApplication::exit(EXIT_SUCCESS);
        } else {
            tipposAttendre();
            return;
        }
    }
"""),
 ("void SplashApp::adoptScreen(QScreen *screen)\n", """// TippOS : le fond d'écran est prêt ; la barre, le Dock et leurs icônes se préparent encore. On attend que Plasma se calme
// (presque plus de calcul, plus aucune lecture sur le disque, pendant 1,2 s : la carte graphique prépare parfois l'affichage sans que le processeur travaille), 9 s au plus si le disque ne sert plus, 25 s sinon, puis fondu de 0,35 s (Splash.qml, étape 6).
void SplashApp::tipposAttendre()
{
    const uint pid = QDBusConnection::sessionBus().interface()->servicePid(QStringLiteral("org.kde.plasmashell")).value();
    auto *t = new QTimer(this);
    t->setInterval(150);
    QElapsedTimer depuis;
    depuis.start();
    const auto lire = [pid](qint64 &calcul, qint64 &disque) {
        QFile s(QStringLiteral("/proc/%1/stat").arg(pid)), i(QStringLiteral("/proc/%1/io").arg(pid));
        calcul = disque = 0;
        if (pid && s.open(QIODevice::ReadOnly)) {
            const QByteArray a = s.readAll();
            const auto c = a.mid(a.lastIndexOf(')') + 2).split(' ');
            calcul = c.value(11).toLongLong() + c.value(12).toLongLong(); // centièmes de seconde
        }
        if (pid && i.open(QIODevice::ReadOnly)) {
            const auto lignes = i.readAll().split('\\n');
            for (const QByteArray &l : lignes) {
                if (l.startsWith("read_bytes:")) {
                    disque = l.mid(11).trimmed().toLongLong();
                }
            }
        }
    };
    qint64 c0 = 0, d0 = 0;
    lire(c0, d0);
    const int voulu = qEnvironmentVariableIntValue("TIPPOS_CALME") > 0 ? qEnvironmentVariableIntValue("TIPPOS_CALME") : 8; // x 0,15 s ; réglable pour les essais
    connect(t, &QTimer::timeout, this, [=, this, calme = 0, muet = 0]() mutable {
        qint64 c = 0, d = 0;
        lire(c, d);
        calme = (c - c0 <= 3 && d == d0) ? calme + 1 : 0;
        muet = d == d0 ? muet + 1 : 0;
        c0 = c;
        d0 = d;
        // Sans carte graphique, le processeur dessine tout et Plasma ne se calme jamais : disque muet, 9 s suffisent (mesuré : 25 s perdues à chaque ouverture)
        if (calme < voulu && depuis.elapsed() < (muet >= voulu ? 9000 : 25000)) {
            return;
        }
        t->stop();
        qInfo("TippOS : bureau prêt, %lld ms après le fond d'écran", depuis.elapsed());
        for (SplashWindow *w : std::as_const(m_windows)) {
            w->setStage(6);
        }
        QTimer::singleShot(380, this, [] {
            QGuiApplication::exit(EXIT_SUCCESS);
        });
    });
    t->start();
}

void SplashApp::adoptScreen(QScreen *screen)
"""))
open(f"{S}/debug.h", "w").write("#pragma once\n#include <QLoggingCategory>\nQ_DECLARE_LOGGING_CATEGORY(KSPLASHQML_DEBUG)\n")
open(f"{S}/debug.cpp", "w").write('#include "debug.h"\nQ_LOGGING_CATEGORY(KSPLASHQML_DEBUG, "org.kde.plasma.ksplashqml", QtWarningMsg)\n')
open(f"{S}/CMakeLists.txt", "w").write("""cmake_minimum_required(VERSION 3.22)
project(ksplashqml CXX)
set(CMAKE_CXX_STANDARD 20)
find_package(ECM REQUIRED NO_MODULE)
set(CMAKE_MODULE_PATH ${ECM_MODULE_PATH})
include(KDEInstallDirs)
include(KDECMakeSettings)
find_package(Qt6 REQUIRED COMPONENTS Quick DBus)
find_package(KF6 REQUIRED COMPONENTS Config Package)
find_package(Plasma REQUIRED)
find_package(PlasmaQuick REQUIRED)
find_package(LayerShellQt REQUIRED)
add_executable(ksplashqml main.cpp splashapp.cpp splashwindow.cpp debug.cpp)
target_link_libraries(ksplashqml Qt6::Quick Qt6::DBus KF6::ConfigCore KF6::Package Plasma::PlasmaQuick LayerShellQt::Interface)
install(TARGETS ksplashqml ${KDE_INSTALL_TARGETS_DEFAULT_ARGS})
""")
