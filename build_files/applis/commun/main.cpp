// Socle commun des applis TippOS : une petite fenêtre QML (Main.qml de l'appli), et des commandes exécutées sans bloquer l'interface.
#include <QApplication>
#include <QProcess>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include <QQuickWindow>
#include <QScreen>
#include <QSettings>
#include <QStandardPaths>
#include <KWindowEffects>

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
    Q_INVOKABLE void capturer(QQuickWindow *f, const QString &fichier) { if (f) f->grabWindow().save(fichier); }
    Q_INVOKABLE void verre(QQuickWindow *f) { if (f) KWindowEffects::enableBlurBehind(f, true); }
Q_SIGNALS:
    void fini(const QString &id, int code, const QString &sortie);
};

// Taille du texte choisie dans « Confort » (ou les réglages de KDE), par rapport aux 10 points d'origine : toute l'appli grandit d'autant.
static double agrandissement() {
    if (qEnvironmentVariableIsSet("QT_SCALE_FACTOR")) return 1;
    const QSettings s(QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation) + QStringLiteral("/kdeglobals"), QSettings::IniFormat);
    const double points = s.value(QStringLiteral("font")).toStringList().value(1).toDouble();
    return points > 10 ? qMin(points / 10, 1.4) : 1;
}

int main(int argc, char **argv) {
    const double agrandi = agrandissement();
    if (agrandi > 1) qputenv("QT_SCALE_FACTOR", QByteArray::number(agrandi));
    QApplication app(argc, argv);
    QApplication::setApplicationName(QStringLiteral("tippos-" TIPPOS_NOM));
    QApplication::setDesktopFileName(QStringLiteral("org.tippos." TIPPOS_NOM));
    QQuickStyle::setStyle(QStringLiteral("Basic"));
    QQuickWindow::setDefaultAlphaBuffer(true);
    Systeme systeme;
    QQmlApplicationEngine moteur;
    moteur.rootContext()->setContextProperty(QStringLiteral("Systeme"), &systeme);
    moteur.load(QUrl(QStringLiteral("qrc:/Main.qml")));
    if (moteur.rootObjects().isEmpty()) return 1;
    if (auto *f = qobject_cast<QQuickWindow *>(moteur.rootObjects().first()); f && f->screen()) {      // agrandie, la fenêtre doit quand même tenir dans l'écran
        const QSize place = f->screen()->availableGeometry().size() - QSize(40, 70);
        if (agrandi > 1 && (f->width() > place.width() || f->height() > place.height())) { f->setMinimumSize(f->minimumSize().boundedTo(place)); f->resize(f->size().boundedTo(place)); }
    }
    return app.exec();
}
#include "main.moc"
