"""Menus TippOS : mêmes lignes, mêmes icônes et même verre partout (menu du T, bureau, Dock, applis), et infobulles d'une ligne.
  menus.py darkly <sources de Darkly>            dessin des menus Qt : lignes de 34 px, accent plein, icônes de 18 px, ombre large
  menus.py dock   <sources de plasma-desktop>    clic droit et infobulles des icônes du Dock (après dock.py)
  menus.py bureau <dossier de sortie> <version>  clic droit du bureau (compilé contre l'image), infobulles de la barre, icônes des menus
Si un passage visé a changé à la source, on s'arrête avec une phrase claire : l'image garde alors les menus d'origine."""
import os, re, subprocess, sys, urllib.request

def changer(f, *paires):
    s = open(f, encoding="utf-8").read()
    for a, b in paires:
        if s.count(a) != 1: sys.exit(f"{f} a changé : {a[:80]!r} trouvé {s.count(a)} fois")
        s = s.replace(a, b)
    open(f, "w", encoding="utf-8", newline="\n").write(s)

# ---------------------------------------------------------------- Icônes : une seule famille, au trait, 1,9 px pour 24
FLECHE = '<path d="M19.5 12a7.5 7.5 0 1 1-2.3-5.4M19.5 3.5v4h-4"/>'
EPINGLE = '<path d="M9 4h6l-.8 6 3.3 3.5h-11L9.8 10zM12 13.5V20"/>'
ICONES = {
    "apropos": '<circle cx="12" cy="12" r="8.5"/><path d="M12 11v5M12 7.8v.1"/>',
    "reglages": '<path d="M4 7.5h9M17.5 7.5H20M4 16.5h2.5M11 16.5h9"/><circle cx="15.2" cy="7.5" r="2.3"/><circle cx="8.8" cy="16.5" r="2.3"/>',
    "logiciels": '<path d="M5 8h14l-1 12H6z"/><path d="M9 10.5V7a3 3 0 0 1 6 0v3.5"/>',
    "bienvenue": '<path d="M12 4v3M12 17v3M4 12h3M17 12h3M6.5 6.5l2 2M15.5 15.5l2 2M17.5 6.5l-2 2M8.5 15.5l-2 2"/>',
    "taches": '<path d="M3 12.5h4l2.5-7 5 13 2.5-6h4"/>',
    "forcer": '<circle cx="12" cy="12" r="8.5"/><path d="M9 9l6 6M15 9l-6 6"/>',
    "verrou": '<rect x="5" y="10.5" width="14" height="10" rx="3"/><path d="M8 10.5V8a4 4 0 0 1 8 0v2.5"/>',
    "veille": '<path d="M20 14.5A8.5 8.5 0 1 1 9.5 4 6.8 6.8 0 0 0 20 14.5z"/>',
    "sortie": '<path d="M10 4H7a3 3 0 0 0-3 3v10a3 3 0 0 0 3 3h3M15 8l4 4-4 4M19 12h-9"/>',
    "redemarrer": FLECHE,
    "eteindre": '<path d="M12 3.5v8M7 6.5a7.7 7.7 0 1 0 10 0"/>',
    "windows": FLECHE + '<rect x="9.6" y="9.6" width="4.8" height="4.8" rx="1.3"/>',
    "nouveau": '<path d="M6 3h8l4 4v14H6z"/><path d="M12 11v6M9 14h6"/>',
    "coller": '<rect x="5" y="5" width="14" height="16" rx="3"/><path d="M9 5a3 3 0 0 1 6 0"/>',
    "annuler": '<path d="M8.5 5L4.5 9l4 4"/><path d="M4.5 9H14a5.5 5.5 0 0 1 0 11h-4"/>',
    "ranger": "".join(f'<rect x="{x}" y="{y}" width="6.5" height="6.5" rx="2"/>' for y in (4, 13.5) for x in (4, 13.5)),
    "terminal": '<rect x="3" y="4" width="18" height="16" rx="4"/><path d="M7.5 9.5l3 2.5-3 2.5M13 15h3.5"/>',
    "fond": '<rect x="3" y="4" width="18" height="16" rx="4"/><circle cx="8.5" cy="9.5" r="1.6"/><path d="M4 18l5.5-5 4 3.5 3-2.5 4 3.5"/>',
    "modifier": '<path d="M4 20l1-4.5L16 4.5a2.1 2.1 0 0 1 3.5 3.5L8.5 19z"/>',
    "ecran": '<rect x="3" y="4" width="18" height="12.5" rx="3"/><path d="M12 16.5V20M8.5 20h7"/>',
    "corbeille": '<path d="M4.5 7h15M9 7V4.5h6V7M6.5 7l1 13h9l1-13M10.5 11v5M13.5 11v5"/>',
    "actualiser": FLECHE,
    "fenetre": '<rect x="3.5" y="5" width="17" height="14" rx="3.5"/><path d="M12 9v6M9 12h6"/>',
    "epingler": EPINGLE,
    "detacher": EPINGLE + '<path d="M4.5 4.5l15 15"/>',
    "fermer": '<path d="M6.5 6.5l11 11M17.5 6.5l-11 11"/>',
    "plus": '<path d="M5.5 12v.1M12 12v.1M18.5 12v.1" stroke-width="2.6"/>',
    "deplacer": '<path d="M12 4v16M4 12h16M9.5 6.5L12 4l2.5 2.5M9.5 17.5L12 20l2.5-2.5M6.5 9.5L4 12l2.5 2.5M17.5 9.5L20 12l-2.5 2.5"/>',
    "taille": '<path d="M13.5 5H19v5.5M19 5L5 19M5 13.5V19h5.5"/>',
    "agrandir": '<rect x="4.5" y="4.5" width="15" height="15" rx="3.5"/>',
    "reduire": '<path d="M5 12h14"/>',
    "dessus": '<rect x="4.5" y="4" width="15" height="9" rx="2.5"/><path d="M7 17h10M9 20.5h6"/>',
    "dessous": '<rect x="4.5" y="11" width="15" height="9" rx="2.5"/><path d="M7 7h10M9 3.5h6"/>',
    "plein": '<path d="M4.5 9V7A2.5 2.5 0 0 1 7 4.5h2M15 4.5h2A2.5 2.5 0 0 1 19.5 7v2M19.5 15v2a2.5 2.5 0 0 1-2.5 2.5h-2M9 19.5H7A2.5 2.5 0 0 1 4.5 17v-2"/>',
    "cadre": '<rect x="4.5" y="4.5" width="15" height="15" rx="3.5" stroke-dasharray="2.6 3.4"/>',
    "cacher": '<path d="M4 12s3-5.5 8-5.5S20 12 20 12s-3 5.5-8 5.5S4 12 4 12zM4.5 4.5l15 15"/>',
    "grouper": '<rect x="4" y="4" width="11" height="11" rx="3"/><path d="M19 9v7a3.5 3.5 0 0 1-3.5 3.5H9"/>',
}
def icones(sortie):
    for theme, couleur in ("TippOS", "#f2f3f7"), ("TippOS-Clair", "#1b1d26"):
        d = f"{sortie}/usr/share/icons/{theme}/status/scalable"; os.makedirs(d, exist_ok=True)
        for n, dessin in ICONES.items():
            open(f"{d}/tippos-menu-{n}-symbolic.svg", "w", encoding="utf-8").write(
                f'<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24"><defs><style type="text/css" id="current-color-scheme">.ColorScheme-Text{{color:{couleur}}}</style></defs>'
                f'<g class="ColorScheme-Text" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round">{dessin}</g></svg>\n')

# ---------------------------------------------------------------- Darkly : le dessin
MESURES = r'''// ---- TippOS : mesures et dessin des menus (build_files/menus.py) ----
namespace TipposMenu
{
constexpr int Cadre = 6, Ligne = 34, Trait = 13, Gauche = 11, Droite = 12, Icone = 18, Ecart = 11, Colonne = 40, Raccourci = 33;
constexpr qreal Rayon = 10;

// La police des menus du système, un peu plus grande (14,5 px pour 10 points), sans déformation des lettres
static QFont police(const QFont &base, qreal facteur = 1.0875)
{
    QFont f(base);
    if (base.pointSizeF() > 0)
        f.setPointSizeF(base.pointSizeF() * facteur);
    else if (base.pixelSize() > 0)
        f.setPixelSize(qRound(base.pixelSize() * facteur));
    f.setHintingPreference(QFont::PreferNoHinting);
    return f;
}

static bool aRaccourcis(const QWidget *widget)
{
    const auto menu = qobject_cast<const QMenu *>(widget);
    if (!menu)
        return true;
    const auto actions = menu->actions();
    for (const QAction *a : actions)
        if (a->isVisible() && !a->isSeparator() && (a->text().contains(QLatin1Char('\t')) || (!a->shortcut().isEmpty() && a->isShortcutVisibleInContextMenu())))
            return true;
    return false;
}

static QColor melange(QColor c, qreal alpha)
{
    c.setAlphaF(c.alphaF() * alpha);
    return c;
}

// Accent TippOS : #6a8dff en haut, #4f6dff en bas ; une autre couleur choisie dans les réglages garde le même relief
static QLinearGradient accent(const QRectF &r, const QColor &couleur)
{
    QLinearGradient g(r.topLeft(), r.bottomLeft());
    const bool tippos = couleur.rgb() == qRgb(79, 124, 255);
    g.setColorAt(0, tippos ? QColor(106, 141, 255) : couleur.lighter(112));
    g.setColorAt(1, tippos ? QColor(79, 109, 255) : couleur);
    return g;
}
}

'''
DESSIN = r'''    // ---- TippOS : une ligne de menu ----
    const State &state(option->state);
    const bool enabled(state & State_Enabled);
    const bool selected(enabled && (state & (State_Selected | State_Sunken)));
    const bool reverseLayout(option->direction == Qt::RightToLeft);
    const bool sombre(_helper->isDarkTheme(palette));
    const QColor encre = selected ? palette.color(QPalette::Active, QPalette::HighlightedText) : sombre ? QColor(255, 255, 255) : palette.color(QPalette::Active, QPalette::Text);
    const qreal presence = enabled ? 1 : 0.32;

    painter->save();
    painter->setRenderHints(QPainter::Antialiasing | QPainter::SmoothPixmapTransform | QPainter::TextAntialiasing);
    if (selected) {
        const QRectF fond(rect);
        QPainterPath forme;
        forme.addRoundedRect(fond, TipposMenu::Rayon, TipposMenu::Rayon);
        painter->fillPath(forme, TipposMenu::accent(fond, palette.color(QPalette::Active, QPalette::Highlight)));
        painter->fillPath(forme - forme.translated(0, 1), QColor(255, 255, 255, 46));
    }

    int x = rect.left() + TipposMenu::Gauche;
    const auto carre = [&](int cote) {
        return visualRect(option, QRect(x, rect.top() + (rect.height() - cote) / 2, cote, cote));
    };
    const auto trait = [&](const QRectF &boite, const QPolygonF &points, qreal alpha) { // dessin sur 24, trait de 1,9
        painter->save();
        painter->translate(boite.topLeft());
        painter->scale(boite.width() / 24, boite.height() / 24);
        painter->setPen(QPen(TipposMenu::melange(encre, alpha), 1.9, Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin));
        painter->setBrush(Qt::NoBrush);
        painter->drawPolyline(points);
        painter->restore();
    };

    // coche
    if (menuItemOption->menuHasCheckableItems) {
        if (menuItemOption->checkType != QStyleOptionMenuItem::NotCheckable && menuItemOption->checked)
            trait(carre(TipposMenu::Icone), QPolygonF({QPointF(5, 12.5), QPointF(9.5, 17), QPointF(19, 7.5)}), presence);
        x += TipposMenu::Icone + TipposMenu::Ecart;
    }

    // icône
    if (showIconsInMenuItems() && (menuItemOption->maxIconWidth > 0 || !menuItemOption->icon.isNull())) {
        if (!menuItemOption->icon.isNull()) {
            const QRect r = carre(TipposMenu::Icone);
            QPalette p(palette);
            for (const auto role : {QPalette::Text, QPalette::WindowText, QPalette::ButtonText})
                p.setColor(role, encre);
            const qreal dpr = painter->device() ? painter->device()->devicePixelRatioF() : qApp->devicePixelRatio();
            const QPixmap image = _helper->coloredIcon(menuItemOption->icon, p, r.size(), dpr, selected ? QIcon::Selected : QIcon::Normal, QIcon::Off);
            painter->setOpacity(presence * (selected ? 1 : 0.86));
            drawItemPixmap(painter, r, Qt::AlignCenter, image);
            painter->setOpacity(1);
        }
        x += TipposMenu::Icone + TipposMenu::Ecart;
    }

    // flèche de sous-menu
    const int droite = rect.right() + 1 - TipposMenu::Droite;
    if (menuItemOption->menuItemType == QStyleOptionMenuItem::SubMenu) {
        const QRect r = visualRect(option, QRect(droite - 9, rect.top() + (rect.height() - 14) / 2, 14, 14));
        const QPolygonF fleche = reverseLayout ? QPolygonF({QPointF(15, 6), QPointF(9, 12), QPointF(15, 18)}) : QPolygonF({QPointF(9, 6), QPointF(15, 12), QPointF(9, 18)});
        trait(r, fleche, presence * (selected ? 1 : 0.5));
    }

    // texte et raccourci
    QString text = menuItemOption->text;
    const auto tabulation = text.indexOf(QLatin1Char('\t'));
    const QRect zone = visualRect(option, QRect(x, rect.top(), droite - x, rect.height()));
    if (tabulation >= 0) {
        QString raccourci = text.mid(tabulation + 1);
        text = text.left(tabulation);
        raccourci.replace(QStringLiteral("Méta+"), QStringLiteral("Win+")).replace(QStringLiteral("Meta+"), QStringLiteral("Win+")); // le nom de la touche partout ailleurs dans TippOS
        painter->setFont(TipposMenu::police(menuItemOption->font, 0.975));
        painter->setPen(TipposMenu::melange(encre, presence * (selected ? 1 : 0.5)));
        painter->drawText(zone, Qt::AlignVCenter | Qt::TextSingleLine | (reverseLayout ? Qt::AlignLeft : Qt::AlignRight), raccourci);
    }
    painter->setFont(TipposMenu::police(menuItemOption->font));
    painter->setPen(TipposMenu::melange(encre, presence));
    painter->drawText(zone, Qt::AlignVCenter | Qt::TextSingleLine | (reverseLayout ? Qt::AlignRight : Qt::AlignLeft) | _mnemonics->textFlags(), text);
    painter->restore();
    return true;
}

'''
TAILLE = r'''{
        // TippOS : 34 px de haut, colonnes de la maquette
        const QString texte = menuItemOption->text.section(QLatin1Char('\t'), 0, 0);
        const QFontMetricsF fm(TipposMenu::police(menuItemOption->font));
        int largeur = TipposMenu::Gauche + qCeil(fm.size(Qt::TextShowMnemonic | Qt::TextSingleLine, texte).width()) + TipposMenu::Droite;
        if (menuItemOption->menuHasCheckableItems)
            largeur += TipposMenu::Icone + TipposMenu::Ecart;
        if (showIconsInMenuItems() && (menuItemOption->maxIconWidth > 0 || !menuItemOption->icon.isNull()))
            largeur += TipposMenu::Icone + TipposMenu::Ecart;
        if (menuItemOption->text.contains(QLatin1Char('\t')))
            largeur += TipposMenu::Raccourci; // la largeur du raccourci lui-même est ajoutée par Qt
        else if (!TipposMenu::aRaccourcis(widget))
            largeur += TipposMenu::Colonne;
        return {qMax(largeur, 168), qMax(int(TipposMenu::Ligne), qCeil(fm.height()) + 14)};
    }

'''
VERRE = r'''    auto background(sombre ? QColor(28, 28, 48) : QColor(250, 250, 255));

    painter->save();

    if (hasAlpha) {
        painter->setCompositionMode(QPainter::CompositionMode_Source);
        background.setAlphaF(qMin(100, StyleConfigData::menuOpacity() + (sombre ? 0 : 14)) / 100.0);
    }

    _helper->renderMenuFrame(painter, option->rect, background, QColor(), hasAlpha);

    // Liseré d'un demi-pixel et reflet du haut, comme les panneaux
    if (hasAlpha) {
        painter->setCompositionMode(QPainter::CompositionMode_SourceOver);
        painter->setRenderHint(QPainter::Antialiasing);
        const QRectF bord(option->rect);
        const qreal rayon = StyleConfigData::cornerRadius();
        QPainterPath dehors, dedans;
        dehors.addRoundedRect(bord, rayon, rayon);
        dedans.addRoundedRect(bord.adjusted(.5, .5, -.5, -.5), rayon - .5, rayon - .5);
        painter->fillPath(dehors - dedans, sombre ? QColor(255, 255, 255, 51) : QColor(0, 0, 20, 30));
        painter->fillPath(dehors - dehors.translated(0, 1), QColor(255, 255, 255, sombre ? 36 : 150));
    }
'''
def entre(s, debut, fin, f):
    i = s.find(debut); j = s.find(fin, i + 1)
    if i < 0 or j < 0 or s.count(debut) != 1: sys.exit(f"{f} a changé : {debut[:80]!r}")
    return i, j
def darkly(src):
    f = f"{src}/kstyle/darklystyle.cpp"; s = open(f, encoding="utf-8").read()
    i, k = entre(s, "bool Style::drawMenuItemControl(", "bool Style::drawToolBarBackgroundControl(", f)
    i = s.index("    // store state\n", i); j = s.rindex("//____", i, k)
    s = s[:i] + DESSIN + s[j:]
    i, j = entre(s, "    case QStyleOptionMenuItem::SubMenu: {\n        QString text = menuItemOption->text;", "    case QStyleOptionMenuItem::Separator: {", f)
    s = s[:i] + "    case QStyleOptionMenuItem::SubMenu: " + TAILLE + s[j:]
    i = s.index("namespace Darkly\n{")
    s = s[:i] + "#include <QPainterPath>\n#include <QtMath>\n\n" + MESURES + s[i:]
    open(f, "w", encoding="utf-8", newline="\n").write(s)
    changer(f,
        ("        int w = 1;\n        int h = 1;\n", "        if (menuItemOption->text.isEmpty())\n            return {1, TipposMenu::Trait}; // TippOS\n        int w = 1;\n        int h = 1;\n"),
        ("            const auto color(_helper->separatorColor(palette));\n            _helper->renderSeparator(painter, rect.adjusted(Metrics::MenuItem_MarginWidth * 2, 0, -Metrics::MenuItem_MarginWidth * 2, 0), color);\n            return true;",
         "            const QColor encre(_helper->isDarkTheme(palette) ? QColor(255, 255, 255) : palette.color(QPalette::Text)); // TippOS\n"
         "            painter->fillRect(QRect(rect.left() + 12, rect.top() + (rect.height() - 1) / 2, rect.width() - 24, 1), TipposMenu::melange(encre, 0.10));\n            return true;"),
        ("            return StyleConfigData::cornerRadius() > 1 ? 4 : 0;\n        if (qobject_cast<const QLineEdit *>(widget))", "            return TipposMenu::Cadre;\n        if (qobject_cast<const QLineEdit *>(widget))"),
        ("    const auto outline(_helper->isDarkTheme(palette) ? QColor(255, 255, 255, 30) : QColor());\n    const bool hasAlpha(_helper->hasAlphaChannel(widget));\n    // auto background( _helper->frameBackgroundColor( palette ) );\n    auto background(palette.color(QPalette::Base));\n\n    painter->save();\n\n    if (hasAlpha) {\n        painter->setCompositionMode(QPainter::CompositionMode_Source);\n        background.setAlphaF(StyleConfigData::menuOpacity() / 100.0);\n    }\n\n    _helper->renderMenuFrame(painter, option->rect, background, outline, hasAlpha);\n",
         "    const bool sombre(_helper->isDarkTheme(palette)); // TippOS\n    const bool hasAlpha(_helper->hasAlphaChannel(widget));\n" + VERRE))
    # Ombre : 0 18px 48px à 42 %, 0 2px 8px à 25 %, bleu nuit
    changer(f"{src}/kstyle/darklyshadowhelper.cpp",
        ("    switch (shadowSizeEnum) {\n", "    static const CompositeShadowParams ombreTippos(QPoint(0, 18), ShadowParams(QPoint(0, 0), 48, 0.42), ShadowParams(QPoint(0, -16), 8, 0.25));\n    if (shadowSizeEnum != StyleConfigData::ShadowNone)\n        return ombreTippos;\n    switch (shadowSizeEnum) {\n"),
        ("    const QColor color = StyleConfigData::shadowColor();\n\n    // shadowIntensity {", "    const QColor color(0, 0, 20); // TippOS\n\n    // shadowIntensity {"),
        ("    const qreal strength = static_cast<qreal>(StyleConfigData::shadowStrength() * intensityParams) / 255.0;", "    Q_UNUSED(intensityParams)"),
        ("    painter.setPen(withOpacity(Qt::black, 0.1 * strength));", "    painter.setPen(Qt::NoPen);"),
        ("withOpacity(color, params.shadow1.opacity * strength)", "withOpacity(color, params.shadow1.opacity)"),
        ("withOpacity(color, params.shadow2.opacity * strength)", "withOpacity(color, params.shadow2.opacity)"))
    # Menus ouverts depuis le Dock : 12 px d'air au-dessus du Dock (l'icône commence 4 px plus bas que lui)
    changer(f"{src}/kstyle/darklyblurhelper.cpp",
        ("        update(widget);\n        break;\n    }\n\n    default:", '''        if (event->type() == QEvent::Show && qobject_cast<QMenu *>(widget)) { // TippOS
            const auto bords = widget->property("_breeze_menu_seamless_edges").value<Qt::Edges>();
            if (bords == Qt::Edges(Qt::BottomEdge))
                widget->move(widget->x(), widget->y() - 16);
        }

        update(widget);
        break;
    }

    default:'''))
    print("Darkly : menus TippOS")

# ---------------------------------------------------------------- Dock : clic droit et infobulles
def dock(src):
    q = f"{src}/applets/taskmanager/qml"; f = f"{q}/ContextMenu.qml"
    s = open(f, encoding="utf-8").read()
    for a, b in {"window-new": "fenetre", "window-pin": "epingler", "window-unpin": "detacher", "window-close": "fermer", "view-more-symbolic": "plus", "transform-move": "deplacer", "transform-scale": "taille",
                 "window-maximize": "agrandir", "window-minimize": "reduire", "window-keep-above": "dessus", "window-keep-below": "dessous", "view-fullscreen": "plein", "edit-none-border": "cadre",
                 "view-private": "cacher", "view-group": "grouper"}.items():
        if f'icon: "{a}"' not in s: sys.exit(f"{f} a changé : icône {a}")
        s = s.replace(f'icon: "{a}"', f'icon: "tippos-menu-{b}-symbolic"')
    s = s.replace('i18nc("action:inmenu", "&Pin to Task Manager")', 'menu.tippos(["Keep in Dock", "Garder dans le Dock", "Dock に残す"], i18nc("action:inmenu", "&Pin to Task Manager"))')
    s = s.replace('i18nc("action:inmenu", "Unpin from Task Manager")', 'menu.tippos(["Remove from Dock", "Retirer du Dock", "Dock から外す"], i18nc("action:inmenu", "Unpin from Task Manager"))')
    if s.count("menu.tippos(") != 3: sys.exit(f"{f} a changé : libellés d'épinglage")
    open(f, "w", encoding="utf-8", newline="\n").write(s)
    changer(f,
        ("    minimumWidth: (visualParent as Item).width\n", '''    preferSeamlessEdges: true          // TippOS : le style sait ainsi que le menu s'ouvre au-dessus du Dock, et l'en écarte

    // Libellés TippOS en anglais, français et japonais ; les autres langues gardent la traduction de KDE
    function tippos(textes: var, sinon: string): string {
        const l = Qt.locale().name;
        return l.startsWith("fr") ? textes[1] : l.startsWith("ja") ? textes[2] : l.startsWith("en") || l === "C" ? textes[0] : sinon;
    }
'''),
        ('        text: configureAction ? configureAction.text : ""\n        icon: configureAction ? configureAction.icon : ""',
         '        text: configureAction ? menu.tippos(["Dock settings", "Réglages du Dock", "Dock の設定"], configureAction.text) : ""\n        icon: "tippos-menu-reglages-symbolic"'),
        ("        visible: editModeAction && editModeAction.visible\n", "        visible: false          // TippOS : déjà dans le clic droit du bureau\n"))
    # Infobulle d'une appli fermée : son nom, rien d'autre
    changer(f"{q}/ToolTipInstance.qml",
        ("        Layout.margins: toolTipDelegate.isWin && Plasmoid.configuration.showToolTips ? 0 : Kirigami.Units.gridUnit / 2\n",
         "        // TippOS : 32 px de haut et 13 px de marge avec le cadre du thème (1 + 2 et 4 + 4)\n"
         "        Layout.margins: toolTipDelegate.isWin && Plasmoid.configuration.showToolTips ? 0 : toolTipDelegate.isWin ? Kirigami.Units.gridUnit / 2 : 9\n"
         "        Layout.topMargin: toolTipDelegate.isWin ? Layout.margins : Math.ceil((29 - header.implicitHeight) / 2)\n"
         "        Layout.bottomMargin: toolTipDelegate.isWin ? Layout.margins : Math.floor((29 - header.implicitHeight) / 2)\n"),
        ("                    id: appNameHeading\n                    level: 3\n", "                    id: appNameHeading\n                    level: 3\n                    font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.0125\n                    font.weight: toolTipDelegate.isWin ? 600 : 500\n"),
        ("                    visible: root.orientation === ListView.Horizontal || text.length !== 0\n                    textFormat: Text.PlainText\n",
         "                    visible: root.orientation === ListView.Horizontal || (text.length !== 0 && (toolTipDelegate.isWin || appNameHeading.text.length === 0))\n                    textFormat: Text.PlainText\n"))
    print("Dock : menus et infobulles TippOS")

# ---------------------------------------------------------------- Bureau : clic droit, et infobulles de la barre
BUREAU = r'''// TippOS : le clic droit du bureau, court et dans un ordre fixe (build_files/menus.py)
static QString tippos(const char *en, const char *fr, const char *ja, const QString &sinon)
{
    const QString l = QLocale().name();
    return l.startsWith(u"fr"_s) ? QString::fromUtf8(fr) : l.startsWith(u"ja"_s) ? QString::fromUtf8(ja) : l.startsWith(u"en"_s) || l == u"C"_s ? QString::fromUtf8(en) : sinon;
}

static QIcon tipposIcone(const char *nom, const QIcon &sinon)
{
    return QIcon::fromTheme(u"tippos-menu-%1-symbolic"_s.arg(QLatin1String(nom)), sinon);
}

QList<QAction *> ContextMenu::bureau(Plasma::Containment *cont)
{
    QList<QAction *> actions;
    const auto trait = [&actions](QAction *s) {
        if (!actions.isEmpty() && !actions.constLast()->isSeparator())
            actions << s;
    };
    const auto contexte = cont->contextualActions();
    for (QAction *a : contexte) { // Nouveau, Coller, Ranger les icônes…
        if (!a || !a->isVisible() || a->isSeparator())
            continue;
        const QString nom = a->icon().name();
        if (nom == u"edit-undo"_s || nom == u"tippos-menu-annuler-symbolic"_s) {
            if (!a->isEnabled())
                continue;
            a->setIcon(tipposIcone("annuler", a->icon()));
        } else if (nom == u"document-new"_s || nom == u"list-add"_s || nom == u"tippos-menu-nouveau-symbolic"_s) {
            a->setText(tippos("New", "Nouveau", "新規作成", a->text()));
            a->setIcon(tipposIcone("nouveau", a->icon()));
        } else if (nom == u"edit-paste"_s) {
            a->setIcon(tipposIcone("coller", a->icon()));
            a->setText(tippos("Paste", "Coller", "貼り付け", a->text()));
            // KDE remet « Coller le contenu du presse-papier… » dès que le presse-papiers change : on le remplace à chaque fois, une seule fois branché
            if (!a->property("tippos_coller").toBool()) {
                a->setProperty("tippos_coller", true);
                QObject::connect(a, &QAction::changed, a, [a] {
                    const QString voulu = tippos("Paste", "Coller", "貼り付け", a->text());
                    if (a->text() != voulu)
                        a->setText(voulu);
                });
            }
        } else if (nom == u"view-list-icons"_s || nom == u"tippos-menu-ranger-symbolic"_s) {
            a->setText(tippos("Arrange icons", "Ranger les icônes", "アイコンの整列", a->text()));
            a->setIcon(tipposIcone("ranger", a->icon()));
        } else if (nom == u"edit-delete"_s) {
            a->setIcon(tipposIcone("corbeille", a->icon()));
        } else if (nom == u"view-refresh"_s || nom == u"user-desktop"_s) {
            a->setIcon(tipposIcone("actualiser", a->icon()));
        }
        actions << a;
    }
    if (action(u"_open_terminal"_s)) {
        trait(m_separator1);
        m_openTerminalAction->setText(tippos("Open a terminal", "Ouvrir un terminal", "ターミナルを開く", m_openTerminalAction->text()));
        m_openTerminalAction->setIcon(tipposIcone("terminal", m_openTerminalAction->icon()));
        actions << m_openTerminalAction;
    }
    trait(m_separator2);
    // Les actions d'origine servent ailleurs (raccourcis) : on les montre sous un autre nom sans les changer
    const auto relais = [&](QAction *&r, const QString &source, const char *icone, const char *en, const char *fr, const char *ja) {
        QAction *a = action(source);
        if (!a || !a->isVisible())
            return;
        if (!r)
            r = new QAction(this);
        disconnect(r, &QAction::triggered, nullptr, nullptr);
        connect(r, &QAction::triggered, a, &QAction::trigger);
        r->setText(tippos(en, fr, ja, a->text()));
        r->setIcon(tipposIcone(icone, a->icon()));
        r->setEnabled(a->isEnabled());
        actions << r;
    };
    relais(m_fond, u"configure"_s, "fond", "Change wallpaper", "Changer le fond d’écran", "壁紙を変更");
    relais(m_modifier, u"desktop edit mode"_s, "modifier", "Edit the desktop", "Modifier le bureau", "デスクトップを編集");
    relais(m_ecran, u"_display_settings"_s, "ecran", "Display settings", "Réglages de l’écran", "ディスプレイの設定");
    while (!actions.isEmpty() && actions.constLast()->isSeparator())
        actions.removeLast();
    return actions;
}

QList<QAction *> ContextMenu::contextualActions()
{
    Plasma::Containment *cont = containment();
    Q_ASSERT(cont);
    if (cont->containmentType() == Plasma::Containment::Desktop)
        return bureau(cont);
'''
PROJET = r'''cmake_minimum_required(VERSION 3.16)
project(tippos-menus)
set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
find_package(ECM 6.30 REQUIRED NO_MODULE)
set(CMAKE_MODULE_PATH ${ECM_MODULE_PATH})
include(KDEInstallDirs)
include(KDECMakeSettings)
include(KDECompilerSettings NO_POLICY_SCOPE)
find_package(Qt6 CONFIG REQUIRED COMPONENTS Core Gui Widgets DBus Qml Quick)
find_package(KF6 REQUIRED COMPONENTS Config CoreAddons I18n GlobalAccel KIO Service WindowSystem)
find_package(Plasma REQUIRED)
find_package(PlasmaActivities REQUIRED)
find_package(LibKWorkspace CONFIG REQUIRED)
add_definitions(-DTRANSLATION_DOMAIN=\"plasma_containmentactions_contextmenu\")
set(S menu.cpp menu.h)
qt_add_dbus_interface(S org.kde.krunner.App.xml krunner_interface)
kcoreaddons_add_plugin(plasma_containmentactions_contextmenu SOURCES ${S} INSTALL_NAMESPACE "plasma/containmentactions")
set_target_properties(plasma_containmentactions_contextmenu PROPERTIES OUTPUT_NAME org.kde.contextmenu)
target_link_libraries(plasma_containmentactions_contextmenu Qt6::DBus Qt6::Qml Qt6::Widgets Plasma::Activities KF6::I18n KF6::GlobalAccel Plasma::Plasma KF6::KIOCore KF6::KIOGui PW::KWorkspace)
'''
INFOBULLE = r'''/*
    D'après DefaultToolTip.qml de KDE : SPDX-FileCopyrightText: 2013-2015 Sebastian Kügler <sebas@kde.org>
    SPDX-License-Identifier: LGPL-2.0-or-later
    TippOS : une ligne de texte, 32 px de haut avec le cadre du thème ; un détail éventuel dessous, plus discret.
*/
import QtQuick
import org.kde.kirigami as Kirigami

Item {
    id: root
    property Item toolTip
    property int preferredTextWidth: Kirigami.Units.gridUnit * 18
    readonly property real corps: Kirigami.Theme.defaultFont.pointSize
    readonly property string titre: toolTip?.mainText ?? ""
    readonly property string detail: (toolTip?.subText ?? "") === titre ? "" : toolTip?.subText ?? ""

    implicitWidth: Math.ceil(colonne.width) + 18
    implicitHeight: detail === "" || titre === "" ? Math.max(29, Math.ceil(colonne.height) + 11) : Math.ceil(colonne.height) + 15

    LayoutMirroring.enabled: Application.layoutDirection === Qt.RightToLeft
    LayoutMirroring.childrenInherit: true
    Kirigami.Theme.colorSet: Kirigami.Theme.Window
    Kirigami.Theme.inherit: false

    Column {
        id: colonne
        anchors.centerIn: parent
        spacing: 2
        Text {
            width: Math.min(implicitWidth, root.preferredTextWidth)
            visible: text !== ""
            text: root.titre
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
            color: Kirigami.Theme.textColor
            font { family: Kirigami.Theme.defaultFont.family; pointSize: root.corps * 1.0125; weight: 500; hintingPreference: Font.PreferNoHinting }
        }
        Text {
            width: Math.min(implicitWidth, root.preferredTextWidth)
            visible: text !== ""
            text: root.detail
            textFormat: root.toolTip ? root.toolTip.textFormat : Text.AutoText
            wrapMode: Text.Wrap
            maximumLineCount: 8
            elide: Text.ElideRight
            color: Kirigami.Theme.textColor
            opacity: root.titre === "" ? 1 : .6
            font { family: Kirigami.Theme.defaultFont.family; pointSize: root.corps * .95; weight: 500; hintingPreference: Font.PreferNoHinting }
        }
    }
}
'''
def bureau(sortie, version):
    d = "/tmp/src/menus"; os.makedirs(d, exist_ok=True); base = f"https://raw.githubusercontent.com/KDE/plasma-workspace/v{version}"
    for chemin in "containmentactions/contextmenu/menu.cpp", "containmentactions/contextmenu/menu.h", "containmentactions/contextmenu/plasma-containmentactions-contextmenu.json", "krunner/dbus/org.kde.krunner.App.xml":
        with urllib.request.urlopen(f"{base}/{chemin}", timeout=60) as r: open(f"{d}/{os.path.basename(chemin)}", "wb").write(r.read())
    changer(f"{d}/menu.cpp",
        ("QList<QAction *> ContextMenu::contextualActions()\n{\n    Plasma::Containment *cont = containment();\n    Q_ASSERT(cont);\n", BUREAU),
        ("#include <QIcon>\n", "#include <QDir>\n#include <QIcon>\n#include <QLocale>\n"))
    changer(f"{d}/menu.h", ("    QAction *m_separator1 = nullptr;\n", "    QList<QAction *> bureau(Plasma::Containment *cont);\n    QAction *m_fond = nullptr;\n    QAction *m_modifier = nullptr;\n    QAction *m_ecran = nullptr;\n    QAction *m_separator1 = nullptr;\n"))
    open(f"{d}/CMakeLists.txt", "w", encoding="utf-8").write(PROJET)
    for c in (["cmake", "-B", "build", "-G", "Ninja", "-DCMAKE_BUILD_TYPE=Release", "-DCMAKE_INSTALL_PREFIX=/usr", "-DBUILD_TESTING=OFF"], ["cmake", "--build", "build"], ["cmake", "--install", "build", "--strip"]):
        subprocess.run(c, cwd=d, check=True, env={**os.environ, "DESTDIR": sortie})
    icones(sortie)
    # Infobulles de la barre : KDE préfère la copie compilée dans sa bibliothèque ; sans la ligne « prefer », il lit celle du disque
    k = "usr/lib64/qt6/qml/org/kde/plasma/core"; m = open(f"/{k}/qmldir", encoding="utf-8").read()
    r = re.search(r"^DefaultToolTip \S+ (\S+)$", m, re.M)
    if not r or not os.path.exists(f"/{k}/{r[1]}"):
        print("Infobulles de la barre inchangées : module org.kde.plasma.core différent"); return
    os.makedirs(os.path.dirname(f"{sortie}/{k}/{r[1]}"), exist_ok=True)
    open(f"{sortie}/{k}/qmldir", "w", encoding="utf-8").write(re.sub(r"^prefer .*\n", "", m, flags=re.M))
    open(f"{sortie}/{k}/{r[1]}", "w", encoding="utf-8").write(INFOBULLE)
    print("Bureau : clic droit, infobulles et icônes TippOS")

if __name__ == "__main__":
    {"darkly": darkly, "dock": dock, "bureau": bureau, "icones": icones}[sys.argv[1]](*sys.argv[2:])
