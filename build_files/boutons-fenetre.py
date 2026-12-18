"""Fenêtres TippOS : retouches de Darkly (décoration et style) avant sa compilation.     boutons-fenetre.py <sources de Darkly>
  - boutons de fenêtre : ronds de 28 px, trait de 2,4 (sur 24) ; barre de titre de 44 px ; titre sans le nom de l'appli
  - Fichiers : la barre d'outils EST la barre de titre. Le style y pose les trois boutons et glisse une marque invisible
    (U+2063) dans le titre ; la décoration ne cache sa barre que si elle voit cette marque. Autre style ou autre
    décoration : pas de marque, donc la barre de titre habituelle. Jamais de fenêtre sans bouton.
  - panneau latéral, sélection, barres de défilement (cachées au repos), verre uni sous toutes les fenêtres Qt
Tout ou rien : si un repère manque dans les sources, aucun fichier n'est changé."""
import re, subprocess, sys, urllib.request
try: import mesures as M
except Exception as e: print(f"::warning title=TippOS::mesures.py illisible ({e}) : les fenêtres gardent les coins de KDE"); sys.exit(1)
R = sys.argv[1]
F = {}                                              # fichiers changés, écrits seulement à la fin


def lire(f):
    if f not in F: F[f] = open(f"{R}/{f}", encoding="utf-8").read()
    return F[f]


def changer(f, avant, apres, n=1):
    s = lire(f)
    if s.count(avant) < 1 or (n and s.count(avant) != n): sys.exit(f"Darkly a changé ({f}, {s.count(avant)} fois) : {avant[:70]!r}")
    F[f] = s.replace(avant, apres)


### Dessin commun des boutons (décoration et barre de Fichiers) ##############################################
DESSIN = r'''
// Bouton de fenêtre TippOS. sorte : 0 réduire, 1 agrandir, 2 fermer. Dessin sur 24, rendu à 13 px dans un rond de 28.
static void tipposBouton(QPainter *p, const QRectF &r, int sorte, bool restaurer, const QColor &encre, qreal survol, bool enfonce)
{
    p->save();
    p->setRenderHint(QPainter::Antialiasing);
    QColor fond(encre);
    fond.setAlphaF(0.08 + 0.10 * survol + (enfonce ? 0.08 : 0.0));
    p->setPen(Qt::NoPen);
    p->setBrush(fond);
    p->drawEllipse(r);
    QColor trait(encre);
    trait.setAlphaF(0.85 + 0.15 * survol);
    if (sorte == 2 && survol > 0) {
        QColor rouge(enfonce ? QColor(214, 58, 74) : QColor(240, 80, 95));
        rouge.setAlphaF(survol);
        p->setBrush(rouge);
        p->drawEllipse(r);
        if (survol > 0.5)
            trait = Qt::white;
    }
    const qreal e = r.width() / 28.0 * 13.0 / 24.0;
    p->translate(r.center());
    p->scale(e, e);
    p->translate(-12, -12);
    p->setPen(QPen(trait, 2.4, Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin));
    p->setBrush(Qt::NoBrush);
    if (sorte == 0) {
        p->drawLine(QPointF(5, 12), QPointF(19, 12));
    } else if (sorte == 2) {
        p->drawLine(QPointF(6, 6), QPointF(18, 18));
        p->drawLine(QPointF(18, 6), QPointF(6, 18));
    } else if (restaurer) {
        p->drawRoundedRect(QRectF(4, 8, 12, 12), 2.8, 2.8);
        QPainterPath c(QPointF(9, 4));
        c.lineTo(17, 4);
        c.quadTo(20, 4, 20, 7);
        c.lineTo(20, 15);
        p->drawPath(c);
    } else {
        p->drawRoundedRect(QRectF(5, 5, 14, 14), 3, 3);
    }
    p->restore();
}
'''

### Décoration ###############################################################################################
B, D, H = "kdecoration/darklybutton.cpp", "kdecoration/darklydecoration.cpp", "kdecoration/darklydecoration.h"
changer(B, "using KDecoration3::DecorationButtonType;\n", "using KDecoration3::DecorationButtonType;\n" + DESSIN)
changer(B, "    auto d = qobject_cast<Decoration *>(decoration());\n    painter->setRenderHints(QPainter::Antialiasing);\n", r'''    auto d = qobject_cast<Decoration *>(decoration());
    painter->setRenderHints(QPainter::Antialiasing);
    if (d && (type() == DecorationButtonType::Close || type() == DecorationButtonType::Maximize || type() == DecorationButtonType::Minimize)) {
        const qreal survol = m_animation->state() == QAbstractAnimation::Running ? m_opacity : (isHovered() || isPressed()) ? 1.0 : 0.0;
        const int sorte = type() == DecorationButtonType::Close ? 2 : type() == DecorationButtonType::Maximize ? 1 : 0;
        tipposBouton(painter, geometry().marginsRemoved(m_padding), sorte, isChecked(), d->fontColor(), survol, isPressed());
        return;
    }
''')
# La barre de titre s'efface quand le style a posé sa marque dans le titre (barre d'outils et barre de titre réunies)
changer(H, "return m_internalSettings->hideTitleBar() && !window()->isShaded();",
        "return (m_internalSettings->hideTitleBar() || window()->caption().contains(QChar(0x2063))) && !window()->isShaded();")
s = lire(D)
i = s.index("void Decoration::updateTitleBar()"); j = s.index("//____", i)     # ces marges-là servent à attraper le bord : inchangées
garde = s[i:j]; s = s[:i] + "@@GARDE@@" + s[j:]
s = s.replace("settings()->smallSpacing() * (Metrics::TitleBar_BottomMargin + Metrics::TitleBar_TopMargin) - 1", "16")
for nom, v in (("TopMargin", 8), ("BottomMargin", 8), ("SideMargin", 12), ("ButtonSpacing", 6)):
    for avant in (f"settings()->smallSpacing() * Metrics::TitleBar_{nom}", f"Metrics::TitleBar_{nom} * settings()->smallSpacing()",
                  f"s->smallSpacing() * Metrics::TitleBar_{nom}", f"baseSize * Metrics::TitleBar_{nom}"):
        s = s.replace(avant, str(v))
F[D] = s.replace("@@GARDE@@", garde)
if "return 28;" not in F[D]: changer(D, "case InternalSettings::ButtonDefault:\n        return baseSize * 2;", "case InternalSettings::ButtonDefault:\n        return 28;")
changer(D, "void Decoration::setOpacity(qreal value)", r'''static QString tipposTitre(QString titre)
{
    titre.remove(QChar(0x2063));
    const int i = titre.lastIndexOf(QStringLiteral(" — "));      // « Bureau — Fichiers » : le nom de l'appli est déjà dans la barre du haut
    return i > 0 ? titre.left(i).trimmed() : titre;
}

//________________________________________________________________
void Decoration::setOpacity(qreal value)''')
F[D] = F[D].replace("        c->caption(), Qt::ElideMiddle", "        tipposTitre(c->caption()), Qt::ElideMiddle").replace(
    "elidedText(c->caption(), Qt::ElideMiddle", "elidedText(tipposTitre(c->caption()), Qt::ElideMiddle").replace("boundingRect(c->caption())", "boundingRect(tipposTitre(c->caption()))")
changer(D, "        // update the caption area\n        update(titleBar());", "        recalculateBorders();\n        update();")
changer(D, "    setResizeOnlyBorders(QMarginsF(extSides, 0, extSides, extBottom));\n#if KDECORATION_VERSION >= KDECORATION_VERSION_CHECK(6, 6, 0)\n    qreal bottomLeftRadius",
        "    const bool sansBarre = hideTitleBar();\n    setResizeOnlyBorders(QMarginsF(extSides, sansBarre && !isMaximizedVertically() ? extSize / 2 : 0, extSides, extBottom));\n"
        "#if KDECORATION_VERSION >= KDECORATION_VERSION_CHECK(6, 6, 0)\n    qreal bottomLeftRadius")
changer(D, "setBorderRadius(KDecoration3::BorderRadius(0, 0, bottomRightRadius, bottomLeftRadius));",
        "const qreal haut = sansBarre && m_internalSettings->roundedCorners() && !isTopEdge() ? m_scaledCornerRadius : 0;\n"
        "    setBorderRadius(KDecoration3::BorderRadius(isLeftEdge() ? 0 : haut, isRightEdge() ? 0 : haut, bottomRightRadius, bottomLeftRadius));")
# Rayon : KDE plafonne le réglage à 8, puis le multiplie par une mesure tirée de la police (24 px chez nous), alors que le verre et le contenu étaient coupés
# à 16 : liseré interrompu en bas, frange de flou en haut. Une seule valeur, la même que celle du verre.
changer(D, "KDecoration3::snapToPixelGrid(((m_internalSettings->otherCornerRadius() < 0) ? m_internalSettings->cornerRadius() : m_internalSettings->otherCornerRadius()) * settings()->smallSpacing(), window()->nextScale());",
        f"KDecoration3::snapToPixelGrid({M.FENETRE}, window()->nextScale()); // TippOS : build_files/mesures.py")
# Barre de titre en verre seulement au-dessus d'une page en verre ; ailleurs (Réglages, applis venues d'ailleurs) la page est pleine : barre pleine, de la même couleur
changer(D, "QColor Decoration::titleBarColor() const\n{", r'''static bool tipposVerre(const QString &classe)
{
    static const char *verre[] = {"tippos", "org.kde.dolphin", "org.kde.kwrite", "org.kde.kate", "org.kde.ark", "org.kde.gwenview", "org.kde.okular", "org.kde.kcalc",
                                  "org.kde.konsole", "org.kde.partitionmanager", "portal.desktop.kde", "xdg-desktop-portal-kde"};
    for (const char *v : verre)
        if (classe.contains(QLatin1String(v), Qt::CaseInsensitive))
            return true;
    return false;
}

QColor Decoration::titleBarColor() const
{''')
changer(D, "            opacity = 100;\n        color.setAlpha(", "            opacity = 100;\n        if (!tipposVerre(c->windowClass()))\n            opacity = 100;\n        color.setAlpha(")
# Liseré : blanc en sombre, encre en clair
changer(D, "        const auto color = KColorUtils::mix(window()->color(window()->isActive() ? ColorGroup::Active : ColorGroup::Inactive, ColorRole::Frame),\n"
           "                                            window()->palette().text().color(),\n                                            KColorScheme::frameContrast());",
        f"        QColor color = fontColor();\n        color.setAlphaF(qGray(color.rgb()) > 128 ? {M.LISERE_SOMBRE} : {M.LISERE_CLAIR});")

### Style #####################################################################################################
S, HE, BL = "kstyle/darklystyle.cpp", "kstyle/darklyhelper.cpp", "kstyle/darklyblurhelper.cpp"
F["kstyle/tippos.h"] = r'''#pragma once
#include <QPainter>
#include <QPainterPath>
#include <QStyleOption>
#include <QWidget>

class QMainWindow;
namespace Darkly
{
class Helper;
namespace Tippos
{
void polir(QWidget *widget);                                                        // à la fin de Style::polish
bool fondue(const QWidget *widget);                                                 // barre de titre et barre d'outils réunies
void rafraichir(QWidget *dock);                                                     // la colonne latérale a changé de largeur
void peindreFond(QPainter *p, const QWidget *fenetre, qreal fenetreOpacite, qreal colonneOpacite, qreal vueOpacite);
void peindreBarre(QPainter *p, const QWidget *barre, qreal colonneOpacite, qreal vueOpacite);
bool dossierActif(const QWidget *widget);                                           // zone de fichiers de Dolphin (ou boîte Ouvrir)
void selection(QPainter *p, const QRectF &r, const QPalette &pal, bool choisi, bool survol, bool actif);
bool emplacement(QPainter *p, const QStyleOptionViewItem *option, Helper &helper);   // une ligne du panneau latéral
bool navigation(const QWidget *bouton);                                             // flèches précédent et suivant
qreal visibilite(const QWidget *widget, QObject *objet, int position, qreal survol);       // barre de défilement : cachée au repos
QLinearGradient accent(const QRectF &r, const QColor &c);
}
}
'''
F["kstyle/tippos.cpp"] = r'''// Fenêtres TippOS : ce que Darkly ne sait pas faire seul. Posé par build_files/boutons-fenetre.py.
#include "tippos.h"
#include "darklyhelper.h"

#include <KConfigGroup>
#include <KSharedConfig>

#include <climits>
#include <cmath>

#include <QAbstractButton>
#include <QAbstractItemModel>
#include <QAbstractItemView>
#include <QAction>
#include <QApplication>
#include <QDockWidget>
#include <QEvent>
#include <QLayout>
#include <QListView>
#include <QUrl>
#include <QMainWindow>
#include <QMenuBar>
#include <QMouseEvent>
#include <QPointer>
#include <QScreen>
#include <QTimer>
#include <QToolBar>
#include <QToolButton>
#include <QVariantAnimation>
#include <QWindow>

namespace Darkly
{
namespace Tippos
{
''' + DESSIN + r'''
static constexpr QChar Marque(0x2063);       // séparateur invisible : la décoration TippOS le lit dans le titre
static constexpr int HauteurBarre = 44;       // comme la barre de titre des autres fenêtres : boutons à la même hauteur partout
static constexpr int PlaceBoutons = 12 + 3 * 28 + 2 * 6 + 12;

//____________________________________________________________________ boutons de fenêtre dans la barre d'outils
class Bouton : public QAbstractButton
{
public:
    Bouton(int sorte, QWidget *parent)
        : QAbstractButton(parent)
        , m_sorte(sorte)
    {
        setFixedSize(28, 28);
        setFocusPolicy(Qt::NoFocus);
        setAttribute(Qt::WA_Hover);
        m_anim.setStartValue(0.0);
        m_anim.setEndValue(1.0);
        m_anim.setDuration(120);
        QObject::connect(&m_anim, &QVariantAnimation::valueChanged, this, [this] { update(); });
    }

protected:
    void enterEvent(QEnterEvent *) override { aller(QAbstractAnimation::Forward); }
    void leaveEvent(QEvent *) override { aller(QAbstractAnimation::Backward); }
    void paintEvent(QPaintEvent *) override
    {
        QPainter p(this);
        const qreal s = m_anim.state() == QAbstractAnimation::Running ? m_anim.currentValue().toReal() : (underMouse() ? 1.0 : 0.0);
        tipposBouton(&p, QRectF(rect()), m_sorte, window()->isMaximized(), palette().color(QPalette::WindowText), s, isDown());
    }

private:
    void aller(QAbstractAnimation::Direction d)
    {
        m_anim.setDirection(d);
        if (m_anim.state() != QAbstractAnimation::Running)
            m_anim.start();
    }
    int m_sorte;
    QVariantAnimation m_anim;
};

//____________________________________________________________________ barre d'outils et barre de titre réunies
class BarreFondue : public QObject
{
public:
    explicit BarreFondue(QMainWindow *f)
        : QObject(f)
        , m_f(f)
        , m_zone(new QWidget(f))
    {
        m_zone->setFixedSize(3 * 28 + 2 * 6, 28);
        for (int i = 0; i < 3; ++i) {
            auto b = new Bouton(i, m_zone);
            b->move(i * 34, 0);
            QObject::connect(b, &QAbstractButton::clicked, f, [f, i] {
                if (i == 0)
                    f->showMinimized();
                else if (i == 2)
                    f->close();
                else
                    basculer(f);
            });
        }
        m_zone->hide();
        f->installEventFilter(this);
    }

    static void basculer(QWidget *f) { f->isMaximized() ? f->showNormal() : f->showMaximized(); }

    // Première ouverture sans taille gardée : KDE ouvre Dolphin à 760 x 550, trop court pour « Périphériques ». Une taille choisie par la personne n'est jamais touchée.
    void premiereTaille()
    {
        if (m_taille)
            return;
        m_taille = true;
        const QScreen *ecran = m_f->screen();
        if (!ecran || m_f->isMaximized() || m_f->isFullScreen())
            return;
        const int nombre = QGuiApplication::screens().size();
        const QString cle = nombre == 1 ? QStringLiteral("%1x%2 screen: Width").arg(ecran->geometry().width()).arg(ecran->geometry().height()) : QStringLiteral("%1 screens: Width").arg(nombre);
        if (KSharedConfig::openConfig()->group(QStringLiteral("MainWindow")).hasKey(cle))
            return;
        const QSize voulue = QSize(@FICHIERS_L@, @FICHIERS_H@).boundedTo(ecran->availableGeometry().size() - QSize(120, 120));
        if (voulue.height() > m_f->height())
            m_f->resize(voulue.expandedTo(m_f->size()));
    }

    bool eventFilter(QObject *o, QEvent *e) override
    {
        if (o == m_f) {
            if (e->type() == QEvent::Show)
                premiereTaille();
            switch (e->type()) {
            case QEvent::Show:
            case QEvent::WindowStateChange:
            case QEvent::LayoutRequest:
                actualiser();
                break;
            case QEvent::Resize:
                placer();
                break;
            case QEvent::WindowTitleChange:
                titrer();
                break;
            default:
                break;
            }
        } else if (m_active && o == m_barre && e->type() == QEvent::MouseButtonDblClick
                   && static_cast<QMouseEvent *>(e)->button() == Qt::LeftButton) {
            basculer(m_f);
            return true;
        }
        return false;
    }

private:
    bool m_taille = false;
    QToolBar *candidate() const
    {
        static const bool possible = QGuiApplication::platformName().startsWith(QLatin1String("wayland"))
            && KSharedConfig::openConfig(QStringLiteral("kwinrc"))->group(QStringLiteral("org.kde.kdecoration2")).readEntry("library") == QLatin1String("org.kde.darkly");
        if (!possible || m_f->isFullScreen() || (m_f->menuWidget() && m_f->menuWidget()->isVisibleTo(m_f)))
            return nullptr;
        QToolBar *seule = nullptr;
        const auto barres = m_f->findChildren<QToolBar *>(QString(), Qt::FindDirectChildrenOnly);
        for (auto b : barres) {
            if (b->isFloating() || !b->isVisibleTo(m_f) || m_f->toolBarArea(b) != Qt::TopToolBarArea)
                continue;
            if (seule)
                return nullptr; // deux barres en haut : on garde la barre de titre
            seule = b;
        }
        return seule;
    }

    void actualiser()
    {
        if (m_dedans)
            return;
        m_dedans = true;
        QToolBar *b = candidate();
        if (m_barre && m_barre != b) {
            m_barre->removeEventFilter(this);
            m_barre->setContentsMargins(0, 0, 0, 0);
            m_barre->setMinimumHeight(0);
        }
        if (b && b != m_barre) {
            b->installEventFilter(this);
            const bool droite = b->layoutDirection() == Qt::RightToLeft;
            b->setContentsMargins(droite ? PlaceBoutons : 0, 0, droite ? 0 : PlaceBoutons, 0);
            b->setMinimumHeight(HauteurBarre);
        }
        if (b) {                            // la première flèche s'aligne sur les pastilles du panneau latéral (12 px)
            if (!m_cale || !b->actions().contains(m_cale)) {
                auto w = new QWidget;
                w->setFixedSize(1, 1);
                m_cale = b->insertWidget(b->actions().value(0), w);
            }
            m_cale->setVisible(true);
        } else if (m_cale) {
            m_cale->setVisible(false);
        }
        m_barre = b;
        const bool active = b;
        if (active != m_active) {
            m_active = active;
            m_f->setProperty("tippos_fondue", active);
            titrer();
            m_f->update();
        }
        m_zone->setVisible(active);
        placer();
        m_dedans = false;
    }

    void placer()
    {
        m_zone->move(m_f->layoutDirection() == Qt::RightToLeft ? 12 : m_f->width() - 12 - m_zone->width(), (HauteurBarre - 28) / 2);
        m_zone->raise();
    }

    void titrer()
    {
        if (!m_f->windowHandle())
            return;
        QString t = m_f->windowTitle();
        t.replace(QStringLiteral("[*]"), QString());
        if (m_active)
            t += Marque;
        m_f->windowHandle()->setTitle(t);
    }

    QMainWindow *m_f;
    QWidget *m_zone;
    QPointer<QToolBar> m_barre;
    QPointer<QAction> m_cale;
    bool m_active = false;
    bool m_dedans = false;
};

// Le vide de la barre d'adresse sert aussi à déplacer la fenêtre (un simple clic ouvre toujours la saisie du chemin)
class Glisser : public QObject
{
public:
    using QObject::QObject;
    bool eventFilter(QObject *o, QEvent *e) override
    {
        auto b = static_cast<QAbstractButton *>(o);
        if (e->type() == QEvent::MouseButtonPress) {
            auto m = static_cast<QMouseEvent *>(e);
            m_pret = m->button() == Qt::LeftButton && fondue(b);
            m_depart = m->position().toPoint();
        } else if (e->type() == QEvent::MouseMove && m_pret) {
            auto m = static_cast<QMouseEvent *>(e);
            if ((m->position().toPoint() - m_depart).manhattanLength() >= QApplication::startDragDistance() && b->window()->windowHandle()) {
                m_pret = false;
                b->setDown(false);
                b->window()->windowHandle()->startSystemMove();
                return true;
            }
        } else if (e->type() == QEvent::MouseButtonRelease) {
            m_pret = false;
        }
        return false;
    }

private:
    QPoint m_depart;
    bool m_pret = false;
};

bool fondue(const QWidget *widget)
{
    return widget && widget->window()->property("tippos_fondue").toBool();
}

//____________________________________________________________________ verre : une seule feuille, une colonne plus claire
static QRect colonne(const QWidget *fenetre)
{
    const auto docks = fenetre->findChildren<QDockWidget *>(QString(), Qt::FindDirectChildrenOnly);
    for (auto d : docks) {
        if (d->isVisible() && !d->isFloating() && d->inherits("DolphinDockWidget") && d->height() > fenetre->height() / 2 && (d->x() == 0 || d->geometry().right() >= fenetre->width() - 2))
            return QRect(d->x(), 0, d->width(), fenetre->height());
    }
    return QRect();
}

static QColor teinte(const QWidget *w, QPalette::ColorRole role, qreal opacite)
{
    QColor c = w->window()->palette().color(role);
    c.setAlphaF(opacite);
    return c;
}

void peindreFond(QPainter *p, const QWidget *fenetre, qreal fenetreOpacite, qreal colonneOpacite, qreal vueOpacite)
{
    p->save();
    p->setCompositionMode(QPainter::CompositionMode_Source);
    if (fenetre->inherits("DolphinMainWindow")) {
        p->fillRect(fenetre->rect(), teinte(fenetre, QPalette::Base, vueOpacite));
        const QRect c = colonne(fenetre);
        if (c.isValid())
            p->fillRect(c, teinte(fenetre, QPalette::Window, colonneOpacite));
    } else {
        p->fillRect(fenetre->rect(), teinte(fenetre, QPalette::Window, fenetreOpacite));
    }
    p->restore();
}

void peindreBarre(QPainter *p, const QWidget *barre, qreal colonneOpacite, qreal vueOpacite)
{
    const QRect r(barre->rect());
    p->save();
    p->setCompositionMode(QPainter::CompositionMode_Source);
    p->fillRect(r, teinte(barre, QPalette::Base, vueOpacite));
    const QRect c = colonne(barre->window()).translated(-barre->x(), -barre->y());
    if (c.width() > 0) {
        p->fillRect(c & r, teinte(barre, QPalette::Window, colonneOpacite));
        p->setCompositionMode(QPainter::CompositionMode_SourceOver);
        p->fillRect(QRect(c.x() > 0 ? c.left() : c.right(), r.top(), 1, r.height()), teinte(barre, QPalette::WindowText, 0.07));
    }
    p->restore();
}

void rafraichir(QWidget *dock)
{
    if (fondue(dock)) {
        dock->window()->update();
        const auto barres = dock->window()->findChildren<QToolBar *>(QString(), Qt::FindDirectChildrenOnly);
        for (auto b : barres)
            b->update();
    }
}

//____________________________________________________________________ sélection
bool dossierActif(const QWidget *widget)
{
    for (int i = 0; widget && i < 4; ++i, widget = widget->parentWidget()) {
        if (widget->inherits("KItemListContainer"))
            return true;
    }
    return false;
}

void selection(QPainter *p, const QRectF &r, const QPalette &pal, bool choisi, bool survol, bool actif)
{
    QColor fond, bord(Qt::transparent);
    if (choisi && actif) {
        fond = bord = pal.color(QPalette::Active, QPalette::Highlight).lighter(106);
        fond.setAlphaF(survol ? 0.30 : 0.22);
        bord.setAlphaF(0.45);
    } else {
        fond = pal.color(QPalette::Active, QPalette::Text);
        fond.setAlphaF(choisi ? 0.12 : 0.06);
    }
    p->save();
    p->setRenderHint(QPainter::Antialiasing);
    const qreal rayon = qMin(14.0, r.height() / 3);
    p->setPen(bord.alpha() ? QPen(bord, 1) : QPen(Qt::NoPen));
    p->setBrush(fond);
    p->drawRoundedRect(r.adjusted(0.5, 0.5, -0.5, -0.5), rayon, rayon);
    p->restore();
}

//____________________________________________________________________ panneau latéral
static constexpr int EjecterRole = 0x032EDCCE;   // KFilePlacesModel::TeardownOverlayRecommendedRole
static constexpr int AccesRole = 0x023FFD93;     // KFilePlacesModel::DeviceAccessibilityRole (1 et 3 : branchement en cours)

// La police de la vue sert aux titres de groupe (12,5 px, demi-gras) ; celle des lignes est plus grande (14,5 px)
static QFont policeLigne(const QAbstractItemView *vue)
{
    QFont f(vue->font());
    f.setPointSizeF(f.pointSizeF() * 14.5 / 12.5);
    f.setWeight(QFont::Weight(530));
    f.setLetterSpacing(QFont::AbsoluteSpacing, -0.15);
    return f;
}

bool emplacement(QPainter *p, const QStyleOptionViewItem *option, Helper &helper)
{
    auto vue = qobject_cast<const QAbstractItemView *>(option->widget);
    if (!vue || !vue->inherits("KFilePlacesView"))
        return false;
    QRect r(option->rect);
    r.setRight(qMin(r.right(), vue->viewport()->width() - 1));          // la pastille ne dépasse jamais du panneau
    const bool choisi = option->state & QStyle::State_Selected, survol = option->state & QStyle::State_MouseOver;
    if (choisi || survol) {
        QColor c = option->palette.color(QPalette::Active, QPalette::WindowText);
        const bool clair = qGray(c.rgb()) < 128;
        c.setAlphaF(choisi ? (clair ? 0.09 : 0.13) : (clair ? 0.05 : 0.06));
        p->save();
        p->setRenderHint(QPainter::Antialiasing);
        p->setPen(Qt::NoPen);
        p->setBrush(c);
        p->drawRoundedRect(r, 10, 10);
        p->restore();
    }
    const QModelIndex i = vue->indexAt(QPoint(r.left() + 8, r.center().y()));
    const int acces = i.data(AccesRole).toInt();
    if (!i.isValid() || (option->state & QStyle::State_MouseOver && !vue->viewport()->underMouse()) || acces == 1 || acces == 3) {
        // glisser-déposer, disque en cours d'ouverture : dessin de KDE, texte dans la couleur normale
        return true;
    }
    const bool gauche = option->direction == Qt::LeftToRight;
    const int cote = 22;
    const QColor encre = option->palette.color(QPalette::Active, QPalette::WindowText);
    QPalette pal(option->palette);
    const qreal dpr = p->device()->devicePixelRatioF();
    auto icone = [&](const QIcon &ic, const QRect &ou, qreal opacite) {
        const qreal avant = p->opacity();
        p->setOpacity(avant * opacite);
        p->drawPixmap(ou, helper.coloredIcon(ic, pal, ou.size(), dpr, QIcon::Normal, QIcon::Off));
        p->setOpacity(avant);
    };
    const int y = r.top() + (r.height() - cote) / 2;
    icone(i.data(Qt::DecorationRole).value<QIcon>(), QRect(gauche ? r.left() + 9 : r.right() - 8 - cote, y, cote, cote), 0.9);
    QRect t(gauche ? r.adjusted(40, 0, -8, 0) : r.adjusted(8, 0, -40, 0));
    if (i.data(EjecterRole).toBool()) {                                  // même place que la zone cliquable de KDE
        const int c = 16;
        icone(QIcon::fromTheme(QStringLiteral("media-eject")), QRect(gauche ? r.right() - 4 - c - 2 : r.left() + 6, r.top() + (r.height() - c) / 2, c, c), 0.7);
        gauche ? t.setRight(t.right() - c - 2) : t.setLeft(t.left() + c + 2);
    }
    const QFont police(policeLigne(vue));
    p->setFont(police);
    p->setPen(encre);
    p->drawText(t, int(Qt::AlignVCenter | (gauche ? Qt::AlignLeft : Qt::AlignRight)) | Qt::TextSingleLine,
                QFontMetrics(police, p->device()).elidedText(i.data().toString(), Qt::ElideRight, t.width()));
    p->setOpacity(0);                                                    // le dessin de KDE qui suit devient invisible (il remet le pinceau ensuite)
    return true;
}

// Assez large pour que le nom le plus long se lise en entier (280 px au plus)
static void elargir(QAbstractItemView *vue)
{
    if (!vue->model())
        return;
    int l = 0;
    const QFontMetrics fm(policeLigne(vue));
    for (int i = 0; i < vue->model()->rowCount(); ++i) {
        const auto x = vue->model()->index(i, 0);
        l = qMax(l, 11 + 18 + 11 + fm.horizontalAdvance(x.data().toString()) + 10 + (x.data(EjecterRole).toBool() ? 20 : 0));
    }
    l = qBound(188, l, 280);
    if (vue->minimumWidth() != l)
        vue->setMinimumWidth(l);
}

class Emplacements : public QObject
{
public:
    explicit Emplacements(QAbstractItemView *v)
        : QObject(v)
        , m_v(v)
    {
        v->installEventFilter(this);
    }
    bool eventFilter(QObject *, QEvent *e) override
    {
        if (e->type() == QEvent::Show || e->type() == QEvent::Polish || e->type() == QEvent::FontChange)
            brancher();
        return false;
    }
    void brancher()
    {
        auto m = m_v->model();
        if (m && m != m_m) {
            m_m = m;
            connect(m, &QAbstractItemModel::rowsInserted, this, [this] { elargir(m_v); cacherRacine(); });
            connect(m, &QAbstractItemModel::dataChanged, this, [this] { elargir(m_v); cacherRacine(); });
            connect(m, &QAbstractItemModel::modelReset, this, [this] { elargir(m_v); cacherRacine(); });
        }
        elargir(m_v);
        cacherRacine();
    }
    // Solid montre le « / » du système (composefs, sans nom) parmi les périphériques : on ne l'affiche jamais. Seule cette entrée est cachée ; les vrais disques restent.
    void cacherRacine()
    {
        auto liste = qobject_cast<QListView *>(m_v);
        auto m = m_v->model();
        if (!liste || !m)
            return;
        for (int i = 0; i < m->rowCount(); ++i) {
            const QUrl url = m->index(i, 0).data(Qt::UserRole + 1).toUrl();      // KFilePlacesModel::UrlRole
            if (url.isLocalFile() && url.path() == QLatin1String("/") && !liste->isRowHidden(i))
                liste->setRowHidden(i, true);
        }
    }

private:
    QAbstractItemView *m_v;
    QPointer<QAbstractItemModel> m_m;
};

//____________________________________________________________________ boutons de la barre d'outils
bool navigation(const QWidget *bouton)
{
    auto b = qobject_cast<const QToolButton *>(bouton);
    if (!b || !b->defaultAction())
        return false;
    const QString n = b->defaultAction()->objectName();
    return (n == QLatin1String("go_back") || n == QLatin1String("go_forward")) && qobject_cast<const QToolBar *>(b->parentWidget());
}

//____________________________________________________________________ barres de défilement
class Defilement : public QObject
{
public:
    explicit Defilement(QObject *o)
        : QObject(o)
    {
        setObjectName(QStringLiteral("tippos_defilement"));
        m_attente.setSingleShot(true);
        m_attente.setInterval(900);
        m_anim.setStartValue(1.0);
        m_anim.setEndValue(0.0);
        m_anim.setDuration(220);
        connect(&m_attente, &QTimer::timeout, this, [this] { m_anim.start(); });
        connect(&m_anim, &QVariantAnimation::valueChanged, this, [this](const QVariant &v) {
            m_v = v.toReal();
            if (auto w = qobject_cast<QWidget *>(parent()))
                w->update();
            else
                QMetaObject::invokeMethod(parent(), "updateItem");
        });
    }
    qreal voir(int position)
    {
        if (m_position != INT_MIN && position != m_position) {
            m_anim.stop();
            m_v = 1;
            m_attente.start();
        }
        m_position = position;
        return m_v;
    }

private:
    QTimer m_attente;
    QVariantAnimation m_anim;
    qreal m_v = 0;
    int m_position = INT_MIN;
};

qreal visibilite(const QWidget *widget, QObject *objet, int position, qreal survol)
{
    QObject *o = widget ? const_cast<QWidget *>(widget) : objet;
    if (!o)
        return 1;
    auto d = static_cast<Defilement *>(o->findChild<QObject *>(QStringLiteral("tippos_defilement"), Qt::FindDirectChildrenOnly));
    if (!d)
        d = new Defilement(o);
    return qMax(d->voir(position), survol);
}

//____________________________________________________________________ accent : dégradé vertical, de #6a8dff à #4f6dff pour le bleu TippOS
QLinearGradient accent(const QRectF &r, const QColor &c)
{
    auto varier = [&c](qreal s, qreal t) {
        QColor x = QColor::fromHsvF(std::fmod(c.hsvHueF() + t + 1.0, 1.0), qMin(1.0, c.hsvSaturationF() * s), c.valueF(), c.alphaF());
        return x;
    };
    QLinearGradient g(r.topLeft(), r.bottomLeft());
    g.setColorAt(0, varier(0.91, -0.003));
    g.setColorAt(1, varier(1.08, 0.004));
    return g;
}

//____________________________________________________________________ réglage de chaque pièce
// Dans la zone de fichiers, la sélection est translucide : le texte garde sa couleur
class Vue : public QObject
{
public:
    explicit Vue(QWidget *w)
        : QObject(w)
    {
        w->installEventFilter(this);
        ajuster(w);
    }
    static void ajuster(QWidget *w)
    {
        QPalette p(w->palette());
        bool change = false;
        for (auto g : {QPalette::Active, QPalette::Inactive}) {
            if (p.color(g, QPalette::HighlightedText) != p.color(g, QPalette::Text)) {
                p.setColor(g, QPalette::HighlightedText, p.color(g, QPalette::Text));
                change = true;
            }
        }
        if (change)
            w->setPalette(p);
    }
    bool eventFilter(QObject *o, QEvent *e) override
    {
        if (e->type() == QEvent::PaletteChange || e->type() == QEvent::ApplicationPaletteChange)
            ajuster(static_cast<QWidget *>(o));
        return false;
    }
};

void polir(QWidget *w)
{
    if (w->property("tippos_poli").toBool())
        return;
    if (w->inherits("DolphinMainWindow")) {
        w->setProperty("tippos_poli", true);
        new BarreFondue(static_cast<QMainWindow *>(w));
    } else if (w->inherits("KFilePlacesView")) {
        w->setProperty("tippos_poli", true);
        auto v = static_cast<QAbstractItemView *>(w);
        QFont f(v->font());
        f.setPointSizeF(f.pointSizeF() * 0.9375);                        // 12,5 px : titres de groupe
        f.setWeight(QFont::Weight(650));
        v->setFont(f);
        // Cachée au repos, la barre de défilement gardait sa place : pastilles décalées et « Emplacements récents » coupé. La molette et le clavier suffisent.
        v->setVerticalScrollBarPolicy(Qt::ScrollBarAlwaysOff);
        new Emplacements(v);
    } else if (w->inherits("KItemListContainer")) {
        w->setProperty("tippos_poli", true);
        new Vue(w);
    } else if (w->inherits("KDEPrivate::KUrlNavigatorButton") || w->inherits("KUrlNavigatorButton")) {
        w->setProperty("tippos_poli", true);
        QFont f(w->font());
        f.setPointSizeF(f.pointSizeF() * 1.16);                          // 15,5 px
        w->setFont(f);
    } else if (w->inherits("KDEPrivate::KUrlNavigatorToggleButton") || w->inherits("KUrlNavigatorToggleButton")) {
        w->setProperty("tippos_poli", true);
        w->installEventFilter(new Glisser(w));
    } else if (auto d = qobject_cast<QDockWidget *>(w)) {
        if (d->inherits("DolphinDockWidget") && d->objectName() == QLatin1String("placesDock"))
            d->setContentsMargins(12, 4, 12, 8);
    } else if (auto b = qobject_cast<QToolButton *>(w)) {
        // « Affichage » : un seul bouton, qui ouvre toutes les façons de voir et de trier
        if (b->defaultAction() && b->defaultAction()->objectName() == QLatin1String("view_settings"))
            b->setPopupMode(QToolButton::InstantPopup);
    }
}
}
}
'''
F["kstyle/tippos.cpp"] = F["kstyle/tippos.cpp"].replace("@FICHIERS_L@", str(M.FICHIERS_L)).replace("@FICHIERS_H@", str(M.FICHIERS_H))
changer("kstyle/CMakeLists.txt", "    darklystyle.cpp\n", "    darklystyle.cpp\n    tippos.cpp\n")
F[S] = lire(S).replace('#include "darklystyle.h"\n', '#include "darklystyle.h"\n#include "tippos.h"\n', 1)
if "tippos.h" not in F[S]: sys.exit("Darkly a changé : en-tête du style")
F[HE] = lire(HE).replace('#include "darklyhelper.h"\n', '#include "darklyhelper.h"\n#include "tippos.h"\n', 1)
if "tippos.h" not in F[HE]: sys.exit("Darkly a changé : en-tête des dessins")

changer(S, "    // base class polishing\n    ParentStyleClass::polish(widget);\n", "    // base class polishing\n    ParentStyleClass::polish(widget);\n    Tippos::polir(widget);\n")
# À 125 ou 150 % aussi, les fenêtres restent en verre
changer(S, "    if (nonIntegerScale)\n        _isOpaque = true;\n", "    Q_UNUSED(nonIntegerScale)\n")
# Fond : une seule feuille de verre, sans le trait sous la barre de titre
changer(S, "p.fillRect(widget->rect(), QColor(widget->palette().color(QPalette::Window)));",
        "Tippos::peindreFond(&p, widget, effectiveOpacity(StyleConfigData::toolBarOpacity(), widget) / 100.0, effectiveOpacity(StyleConfigData::dolphinSidebarOpacity(), widget) / 100.0, effectiveOpacity(StyleConfigData::dolphinViewOpacity(), widget) / 100.0);")
changer(S, "if (_helper->titleBarColor(true).alphaF() * 100.0 < 100 && !_isKonsole) {\n                        p.setBrush(Qt::NoBrush);", "if (false) {\n                        p.setBrush(Qt::NoBrush);")
changer(BL, "        if (widget->palette().color(QPalette::Window).alpha() < 255){\n            QWidget *window = widget->window();", "        if (widget->isWindow()) {")
# Zone de fichiers : même teinte que le fond de la fenêtre
changer(S, "QColor backgroundColor = viewport->palette().color(viewport->backgroundRole());", "QColor backgroundColor = viewport->palette().color(QPalette::Base);")
changer(S, "        QColor backgroundColor = option->palette.color(QPalette::Window);\n        backgroundColor.setAlphaF(effectiveOpacity(StyleConfigData::dolphinViewOpacity(), widget) / 100.0);",
        "        QColor backgroundColor = option->palette.color(QPalette::Base);\n        backgroundColor.setAlphaF(effectiveOpacity(StyleConfigData::dolphinViewOpacity(), widget) / 100.0);")
# Panneau latéral : un trait fin au bord, pas d'ombre
changer(S, "                painter.fillRect(rect, backgroundColor);\n\n                // top shadow\n                if (StyleConfigData::dolphinSidebarOpacity() < _helper",
        "                painter.fillRect(rect, backgroundColor);\n"
        "                QColor filet(palette.color(QPalette::WindowText));\n                filet.setAlphaF(0.07);\n"
        "                painter.fillRect(QRect(dockWidget->x() > 0 ? rect.left() : rect.right(), rect.top(), 1, rect.height()), filet);\n"
        "                Q_UNUSED(darkTheme)\n                return false;\n\n                // top shadow\n                if (StyleConfigData::dolphinSidebarOpacity() < _helper")
changer(S, "bool Style::eventFilterDockWidget(QDockWidget *dockWidget, QEvent *event)\n{\n",
        "bool Style::eventFilterDockWidget(QDockWidget *dockWidget, QEvent *event)\n{\n"
        "    if (event->type() == QEvent::Resize || event->type() == QEvent::Move || event->type() == QEvent::Show || event->type() == QEvent::Hide)\n        Tippos::rafraichir(dockWidget);\n")
# Barre d'outils de Fichiers
changer(S, "    painter->setRenderHint(QPainter::Antialiasing, false);\n\n    bool sideToolbarDolphin = false;\n",
        "    if (widget && Tippos::fondue(widget) && (option->state & State_Horizontal) && widget->y() == 0 && widget->parentWidget() == widget->window()) {\n"
        "        Tippos::peindreBarre(painter, widget, effectiveOpacity(StyleConfigData::dolphinSidebarOpacity(), widget) / 100.0, effectiveOpacity(StyleConfigData::dolphinViewOpacity(), widget) / 100.0);\n"
        "        return true;\n    }\n"
        "    painter->setRenderHint(QPainter::Antialiasing, false);\n\n    bool sideToolbarDolphin = false;\n")
changer(S, "    case PM_ToolBarItemSpacing:\n        return Metrics::ToolBar_ItemSpacing;", "    case PM_ToolBarItemSpacing:\n        return widget && widget->inherits(\"QToolBar\") ? 6 : int(Metrics::ToolBar_ItemSpacing);")
# Fichiers : l'écart entre les icônes vient de cette mesure ; cinq colonnes dans une fenêtre ordinaire
changer(S, "    switch (metric) {\n", "    if (metric == PM_SizeGripSize && _isDolphin)\n        return 10;\n\n    switch (metric) {\n")
# Sélection
changer(S, "void Style::drawPrimitive(PrimitiveElement element, const QStyleOption *option, QPainter *painter, const QWidget *widget) const\n{\n",
        "void Style::drawPrimitive(PrimitiveElement element, const QStyleOption *option, QPainter *painter, const QWidget *widget) const\n{\n"
        "    if ((element == PE_IndicatorArrowRight || element == PE_IndicatorArrowLeft) && widget && !widget->underMouse()\n        && (widget->inherits(\"KDEPrivate::KUrlNavigatorDropDownButton\") || widget->inherits(\"KUrlNavigatorDropDownButton\")))\n        return;\n    if (element == PE_PanelItemViewItem) {\n        const auto vi = qstyleoption_cast<const QStyleOptionViewItem *>(option);\n"
        "        if (vi && vi->widget && Tippos::emplacement(painter, vi, *_helper))\n            return;\n"
        "        if (vi && Tippos::dossierActif(widget)) {\n            if (vi->state & (State_Selected | State_MouseOver))\n"
        "                Tippos::selection(painter, vi->rect, vi->palette, vi->state & State_Selected, vi->state & State_MouseOver, widget->isActiveWindow());\n            return;\n        }\n    }\n")
changer(S, "    const QSize size(ParentStyleClass::sizeFromContents(CT_ItemViewItem, option, contentsSize, widget));\n",
        "    const QSize size(ParentStyleClass::sizeFromContents(CT_ItemViewItem, option, contentsSize, widget));\n"
        "    if (widget && widget->inherits(\"KFilePlacesView\"))\n        return QSize(size.width(), 34);\n")
changer(HE, "    QPainterPath path(roundedPath(rect, corners, StyleConfigData::cornerRadius()));\n    painter->drawPath(path);",
        "    QPainterPath path(roundedPath(rect, corners, qMin<qreal>(qMin(10, StyleConfigData::cornerRadius()), rect.height() / 2.0)));\n    painter->drawPath(path);")
# Boutons d'outils : coins de 11, pas de petit triangle, flèches de navigation toujours posées sur un fond
for nom in ("NoPen", "Frame"):
    changer(HE, f"        const qreal radius(frameRadius(PenWidth::{nom}));\n\n        painter->setPen(Qt::NoPen);\n        painter->setBrush(color);",
            f"        const qreal radius(qMin<qreal>(11, frameRadius(PenWidth::{nom})));\n\n        painter->setPen(Qt::NoPen);\n        painter->setBrush(color);")
changer(S, "        drawIndicatorArrowPrimitive(ArrowDown_Small, &copy, painter, widget);\n", "")
# Flèches précédent / suivant sans destination : Qt grise le dessin à environ 30 %, il disparaît sur le verre. On le peint en entier, à NAV_ICONE_INACTIF.
changer(S, "bool Style::drawToolButtonLabelControl(const QStyleOption *option, QPainter *painter, const QWidget *widget) const\n{\n",
        "bool Style::drawToolButtonLabelControl(const QStyleOption *option, QPainter *painter, const QWidget *widget) const\n{\n"
        "    if (!(option->state & State_Enabled) && Tippos::navigation(widget)) {\n"
        "        if (const auto original = qstyleoption_cast<const QStyleOptionToolButton *>(option)) {\n"
        "            QStyleOptionToolButton actif(*original);\n            actif.state |= State_Enabled;\n"
        f"            painter->save();\n            painter->setOpacity(painter->opacity() * {M.NAV_ICONE_INACTIF});\n"
        "            const bool fait = drawToolButtonLabelControl(&actif, painter, widget);\n            painter->restore();\n            return fait;\n        }\n    }\n")
changer(S, "        const auto color(_helper->toolButtonColor(palette, mouseOver, hasFocus, sunken, opacity, mode));\n        _helper->renderToolButtonFrame(painter, rect, color, sunken);\n    }\n\n    return true;",
        "        const auto color(_helper->toolButtonColor(palette, mouseOver, hasFocus, sunken, opacity, mode));\n"
        f"        if (Tippos::navigation(widget))\n            _helper->renderToolButtonFrame(painter, rect, _helper->alphaColor(palette.color(QPalette::WindowText), enabled ? {M.NAV_FOND} : {M.NAV_FOND_INACTIF}), false);\n"
        "        _helper->renderToolButtonFrame(painter, rect, color, sunken);\n    }\n\n    return true;")
# Barres de défilement : cachées au repos, visibles pendant le défilement et sous le pointeur
changer(S, "    if (StyleConfigData::animationsEnabled()) {\n        color.setAlphaF(color.alphaF() * (0.7 + 0.3 * grooveAnimationOpacity));\n    }",
        "    color.setAlphaF(color.alphaF() * Tippos::visibilite(widget, option->styleObject, sliderOption->sliderPosition, grooveAnimationOpacity));")
# Boîtes : le bouton par défaut porte l'accent ; le chemin est une pastille douce
changer(S, "            const auto button(palette.color(QPalette::Button));\n            const auto base(palette.color(QPalette::Base));\n            palette.setColor(QPalette::Button, KColorUtils::mix(button, base, 0.7));\n        }\n\n        const auto background(_helper->buttonBackgroundColor(palette, mouseOver, hasFocus,",
        "            palette.setColor(QPalette::Button, _helper->focusColor(palette));\n        }\n        const bool defaut(enabled && buttonOption->features & QStyleOptionButton::DefaultButton);\n\n        const auto background(_helper->buttonBackgroundColor(palette, mouseOver, hasFocus || defaut,")
changer(S, "        _helper->renderButtonFrame(painter, rect, background, palette, hasFocus, sunken, mouseOver, enabled, mode, opacity);",
        "        _helper->renderButtonFrame(painter, rect, background, palette, hasFocus || defaut, sunken, mouseOver, enabled, mode, opacity);")
changer(S, "    if (_isDolphin && !isControl && widget && widget->inherits(\"DolphinUrlNavigator\") && StyleConfigData::disableDolphinUrlNavigatorBackground()) {",
        "    if (!isControl && widget && widget->inherits(\"KUrlNavigator\") && !widget->inherits(\"DolphinUrlNavigator\")) {\n"
        "        painter->setRenderHint(QPainter::Antialiasing);\n        painter->setPen(Qt::NoPen);\n        painter->setBrush(_helper->alphaColor(palette.color(QPalette::WindowText), 0.07));\n"
        "        painter->drawRoundedRect(rect, 11, 11);\n        return true;\n    }\n"
        "    if (_isDolphin && !isControl && widget && widget->inherits(\"DolphinUrlNavigator\") && StyleConfigData::disableDolphinUrlNavigatorBackground()) {")
s = lire(S); i = s.index("bool Style::drawPushButtonLabelControl("); j = s.index("//____", i); t = s[i:j]
repere = "const bool hasFocus(enabled && (option->state & State_HasFocus));"
if repere not in t: sys.exit("Darkly a changé : texte des boutons")
F[S] = s[:i] + t.replace(repere, "const bool hasFocus(enabled && ((option->state & State_HasFocus) || ((buttonOption->features & QStyleOptionButton::DefaultButton) && !(buttonOption->features & QStyleOptionButton::Flat))));", 1) + s[j:]
# Accent : dégradé vertical sur les boutons actifs
changer(HE, "    // render\n    painter->drawRoundedRect(frameRect, radius, radius);\n\n    if (isDarkTheme(palette) && enabled)",
        "    if (color.isValid() && hasFocus && enabled)\n        painter->setBrush(Tippos::accent(frameRect, painter->brush().color()));\n\n"
        "    // render\n    painter->drawRoundedRect(frameRect, radius, radius);\n\n    if (isDarkTheme(palette) && enabled)")

### Barre d'outils de Fichiers : celle de la version installée, sans « Scinder » ###############################
try:
    v = subprocess.run(["rpm", "-q", "--qf", "%{VERSION}", "dolphin"], capture_output=True, text=True, check=True).stdout.strip()
    t = urllib.request.urlopen(f"https://raw.githubusercontent.com/KDE/dolphin/v{v}/src/dolphinui.rc", timeout=60).read().decode()
    barre = re.search(r'(<ToolBar[^>]*name="mainToolBar"[^>]*>\s*<text[^>]*>[^<]*</text>)(.*?)(\s*</ToolBar>)', t, re.S)
    noms = [n for n in ("go_back", "go_forward", "url_navigators", "view_settings", "toggle_search", "hamburger_menu") if f'name="{n}"' in barre[2]]
    if len(noms) < 6: raise ValueError(f"actions trouvées : {noms}")
    F["tippos-dolphinui.rc"] = t[:barre.start(2)] + "".join(f'\n        <Action name="{n}" />' for n in noms) + t[barre.start(3):]
    changer("kstyle/CMakeLists.txt", "    tippos.cpp\n", "    tippos.cpp\n")
    F["kstyle/CMakeLists.txt"] += "\ninstall(FILES ${CMAKE_SOURCE_DIR}/tippos-dolphinui.rc DESTINATION ${CMAKE_INSTALL_PREFIX}/share/kxmlgui5/dolphin RENAME dolphinui.rc)\n"
except Exception as e:
    print(f"::warning title=TippOS::Barre d'outils de Fichiers d'origine ({e})")

for f, s in F.items(): open(f"{R}/{f}", "w", encoding="utf-8").write(s)
print("== Darkly : fenêtres TippOS,", len(F), "fichiers")
