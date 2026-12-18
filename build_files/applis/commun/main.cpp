// Socle commun des applis TippOS : une petite fenêtre QML (Main.qml de l'appli), et des commandes exécutées sans bloquer l'interface.
#include <QApplication>
#include <QFont>
#include <QProcess>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickItem>
#include <QQuickStyle>
#include <QQuickWindow>
#include <QScreen>
#include <QSettings>
#include <QStandardPaths>
#include <KWindowEffects>

class Systeme : public QObject {
    Q_OBJECT
    // Faux quand « Animations » est coupé dans les réglages de KDE ou dans Confort
    Q_PROPERTY(bool animations READ animations CONSTANT)
    // La règle de mouvement de TippOS (kwin/effects/tippos_fenetres) : 200 ms, OutCubic, pour ce qui arrive ; 120 ms pour ce qui part ou réagit. 0 : animations réduites
    Q_PROPERTY(int entree READ entree CONSTANT)
    Q_PROPERTY(int sortie READ sortie CONSTANT)
public:
    int entree() const { return qRound(200 * vitesse()); }
    int sortie() const { return qRound(120 * vitesse()); }
    bool animations() const { return vitesse() > 0; }
    double vitesse() const { static const double v = [] { const QSettings s(QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation) + QStringLiteral("/kdeglobals"), QSettings::IniFormat); return qBound(0., s.value(QStringLiteral("KDE/AnimationDurationFactor"), 1).toDouble(), 10.); }(); return v; }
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

// Avec Tab, la fenêtre défile jusqu'au bouton choisi. Pas avec la souris : on ne clique que ce qu'on voit.
static void suivreClavier(QQuickWindow *f) {
    QQuickItem *i = f->activeFocusItem();
    const int raison = i ? i->property("focusReason").toInt() : -1;
    if (raison != Qt::TabFocusReason && raison != Qt::BacktabFocusReason) return;
    for (QQuickItem *p = i->parentItem(); p; p = p->parentItem()) {
        if (!p->inherits("QQuickFlickable")) continue;
        auto *contenu = p->property("contentItem").value<QQuickItem *>();
        if (!contenu) return;
        const QRectF r = i->mapRectToItem(contenu, QRectF(0, 0, i->width(), i->height()));
        const double haut = p->property("contentY").toDouble(), vue = p->height(), marge = 28;
        double y = haut;
        if (r.top() - marge < haut) y = r.top() - marge;
        else if (r.bottom() + marge > haut + vue) y = r.bottom() + marge - vue;
        p->setProperty("contentY", qBound(0., y, qMax(0., p->property("contentHeight").toDouble() - vue)));
        return;
    }
}

int main(int argc, char **argv) {
    // Rendu sur le fil principal : ces fenêtres sont simples, et le rendu à part (« threaded ») les faisait redessiner sans arrêt (4 cœurs pleins sur une machine sans carte graphique, 0,5 s de plus à l'ouverture)
    if (!qEnvironmentVariableIsSet("QSG_RENDER_LOOP")) qputenv("QSG_RENDER_LOOP", "basic");
    const double agrandi = agrandissement();
    if (agrandi > 1) qputenv("QT_SCALE_FACTOR", QByteArray::number(agrandi));
    QApplication app(argc, argv);
    // Sans les réglages de KDE (autre bureau, essais), la police de TippOS quand même
    if (!qEnvironmentVariable("XDG_CURRENT_DESKTOP").contains(QLatin1String("KDE"))) { QFont p(QStringLiteral("Google Sans Flex"), 10); p.setWeight(QFont::Medium); QApplication::setFont(p); }
    QApplication::setApplicationName(QStringLiteral("tippos-" TIPPOS_NOM));
    QApplication::setDesktopFileName(QStringLiteral("org.tippos." TIPPOS_NOM));
    QQuickStyle::setStyle(QStringLiteral("Basic"));
    QQuickWindow::setDefaultAlphaBuffer(true);
    Systeme systeme;
    QQmlApplicationEngine moteur;
    moteur.rootContext()->setContextProperty(QStringLiteral("Systeme"), &systeme);
    moteur.load(QUrl(QStringLiteral("qrc:/Main.qml")));
    if (moteur.rootObjects().isEmpty()) return 1;
    if (auto *f = qobject_cast<QQuickWindow *>(moteur.rootObjects().first())) QObject::connect(f, &QQuickWindow::activeFocusItemChanged, f, [f] { suivreClavier(f); }, Qt::QueuedConnection);
    if (auto *f = qobject_cast<QQuickWindow *>(moteur.rootObjects().first()); f && f->screen()) {      // agrandie, la fenêtre doit quand même tenir dans l'écran
        const QSize place = f->screen()->availableGeometry().size() - QSize(40, 70);
        if (agrandi > 1 && (f->width() > place.width() || f->height() > place.height())) { f->setMinimumSize(f->minimumSize().boundedTo(place)); f->resize(f->size().boundedTo(place)); }
    }
    return app.exec();
}
#include "main.moc"
