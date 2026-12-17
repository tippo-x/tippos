// Assistant de bienvenue TippOS : une petite fenêtre QML, et des commandes exécutées sans bloquer l'interface.
#include <QApplication>
#include <QFont>
#include <QIcon>
#include <QPalette>
#include <QProcess>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include <QQuickWindow>
#include <QSettings>
#include <QStandardPaths>
#include <QTimer>
#include <KWindowEffects>
#include "apercu.h"

class Systeme : public QObject {
    Q_OBJECT
public:
    using QObject::QObject;
    // Lance une commande et renvoie sa sortie par le signal `fini`.
    Q_INVOKABLE void executer(const QString &id, const QStringList &cmd) { executerAvec(id, cmd, QString()); }
    // Pareil, avec du texte sur l'entrée standard : un mot de passe ne doit jamais être un argument, visible par les autres programmes.
    Q_INVOKABLE void executerAvec(const QString &id, const QStringList &cmd, const QString &entree) {
        auto *p = new QProcess(this);
        connect(p, &QProcess::finished, this, [this, p, id](int code) { Q_EMIT fini(id, code, QString::fromUtf8(p->readAllStandardOutput())); p->deleteLater(); });
        connect(p, &QProcess::errorOccurred, this, [this, p, id](QProcess::ProcessError e) { if (e == QProcess::FailedToStart) { Q_EMIT fini(id, -1, QString()); p->deleteLater(); } });
        p->start(cmd.first(), cmd.mid(1));
        if (!entree.isEmpty()) p->write(entree.toUtf8());
        p->closeWriteChannel();
    }
    Q_INVOKABLE void detacher(const QStringList &cmd) { QProcess::startDetached(cmd.first(), cmd.mid(1)); }
    Q_INVOKABLE void verre(QQuickWindow *f) { if (f) KWindowEffects::enableBlurBehind(f, true); }
    // Vitesse des animations choisie dans les réglages de KDE ; 0 = aucune animation
    Q_INVOKABLE double mouvement() const {
        const QSettings s(QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation) + QStringLiteral("/kdeglobals"), QSettings::IniFormat);
        return qBound(0., s.value(QStringLiteral("KDE/AnimationDurationFactor"), 1.).toDouble(), 10.);
    }
Q_SIGNALS:
    void fini(const QString &id, int code, const QString &sortie);
};

int main(int argc, char **argv) {
    QApplication app(argc, argv);
    // Sans les réglages de KDE (autre bureau, essais), la police de TippOS quand même
    if (!qEnvironmentVariable("XDG_CURRENT_DESKTOP").contains(QLatin1String("KDE"))) { QFont p(QStringLiteral("Google Sans Flex"), 10); p.setWeight(QFont::Medium); QApplication::setFont(p); }
    QApplication::setApplicationName(QStringLiteral("tippos-bienvenue"));
    QApplication::setDesktopFileName(QStringLiteral("org.tippos.bienvenue"));
    QApplication::setWindowIcon(QIcon::fromTheme(QStringLiteral("tippos")));
    QQuickStyle::setStyle(QStringLiteral("Basic"));
    QQuickWindow::setDefaultAlphaBuffer(true);
    // Essais : --capture <image> [--clair] photographie une page
    const QStringList a = app.arguments(); const int capture = a.indexOf(QStringLiteral("--capture"));
    if (capture > 0) {
        const bool clair = a.contains(QStringLiteral("--clair")); QPalette p; const QColor t = clair ? QColor(27, 29, 36) : QColor(255, 255, 255);
        p.setColor(QPalette::Window, clair ? QColor(246, 247, 251) : QColor(28, 30, 38)); for (auto r : {QPalette::WindowText, QPalette::Text}) p.setColor(r, t);
        QApplication::setPalette(p); QIcon::setThemeSearchPaths({QStringLiteral("/usr/share/icons")}); QIcon::setThemeSearchPaths({QStringLiteral("/usr/share/icons")}); QIcon::setThemeSearchPaths({QStringLiteral("/usr/share/icons")}); QIcon::setThemeSearchPaths({QStringLiteral("/usr/share/icons")}); QIcon::setThemeSearchPaths({QStringLiteral("/usr/share/icons")}); QIcon::setThemeName(QStringLiteral("TippOS"));
    }
    Systeme systeme;
    QQmlApplicationEngine moteur;
    moteur.rootContext()->setContextProperty(QStringLiteral("Systeme"), &systeme);
    moteur.addImageProvider(QStringLiteral("apercu"), new Apercu);
    moteur.load(QUrl(QStringLiteral("qrc:/Main.qml")));
    if (moteur.rootObjects().isEmpty()) return 1;
    if (capture > 0) QTimer::singleShot(1500, &app, [&] { if (auto *f = qobject_cast<QQuickWindow *>(moteur.rootObjects().first())) f->grabWindow().save(a.value(capture + 1)); app.quit(); });
    return app.exec();
}
#include "main.moc"
