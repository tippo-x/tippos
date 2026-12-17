// Assistant de bienvenue TippOS : une petite fenêtre QML, et des commandes exécutées sans bloquer l'interface.
#include <QApplication>
#include <QFont>
#include <QIcon>
#include <QProcess>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include <QQuickWindow>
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
    Q_INVOKABLE void verre(QQuickWindow *f) { if (f) KWindowEffects::enableBlurBehind(f, true); }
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
    Systeme systeme;
    QQmlApplicationEngine moteur;
    moteur.rootContext()->setContextProperty(QStringLiteral("Systeme"), &systeme);
    moteur.load(QUrl(QStringLiteral("qrc:/Main.qml")));
    return moteur.rootObjects().isEmpty() ? 1 : app.exec();
}
#include "main.moc"
