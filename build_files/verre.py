"""Verre TippOS : le flou suit exactement la forme de chaque panneau.   verre.py <sources de kwin-effects-glass>
L'effet prenait les panneaux de la barre, les notifications et le volume pour des fenêtres (coins de 16 px) : le flou dépassait en liseré coloré autour des coins."""
import sys
p = f"{sys.argv[1]}/src/blur.cpp"; s = open(p, encoding="utf-8").read()
a = "    if (w->isOnScreenDisplay() || w->isTooltip()) {\n        topCornerRadius = m_settings.roundedCorners.windowTopRadius;"
if s.count(a) != 1: sys.exit("blur.cpp a changé : coins des panneaux non corrigés")
s = s.replace(a, """    if (w->isAppletPopup()) { // TippOS : mêmes rayons que le thème de bureau (dialogs/background : 24, bulles : 20, infobulles : 12)
        topCornerRadius = bottomCornerRadius = 24;
    } else if (w->isNotification() || w->isCriticalNotification() || w->isOnScreenDisplay()) {
        topCornerRadius = bottomCornerRadius = 20;
    } else if (w->isTooltip()) {
        topCornerRadius = bottomCornerRadius = 12;
    } else if (w->isOnScreenDisplay() || w->isTooltip()) {
        topCornerRadius = m_settings.roundedCorners.windowTopRadius;""")
# Chrome, GTK et Electron dessinent eux-mêmes leurs coins ronds : pour ces quelques pixels transparents, tout ce qui est derrière la fenêtre était flouté à chaque image. Seules les fenêtres vraiment translucides le sont.
c = "        frame = glass;\n#endif\n"
if s.count(c) == 1:
    s = s.replace(c, """        qint64 reste = 0; // TippOS
        for (const Rect &rect : glass.rects()) {
            reste += qint64(rect.width()) * rect.height();
        }
        if (w->decoration() || reste * 33 > qint64(w->frameGeometry().width() * w->frameGeometry().height())) {
            frame = glass;
        }
#endif
""")
else: print("::warning title=TippOS::blur.cpp a changé : flou inutile derrière les fenêtres opaques gardé")
# Mémoire graphique : chaque fenêtre floutée garde une copie de ce qu'il y a derrière elle (une fois et un tiers sa taille : 11 Mo en plein écran 1080p, 44 Mo en 4K), même rangée dans le Dock. Rendue 2 s après la réduction, reprise à la première image suivante.
b = "void BlurEffect::slotWindowAdded(EffectWindow *w)\n{\n"
if s.count(b) == 1:
    s = s.replace(b, b + """    connect(w, &EffectWindow::minimizedChanged, this, [this](EffectWindow *rangee) { // TippOS
        if (rangee->isMinimized()) {
            QTimer::singleShot(2000, this, [this, fenetre = QPointer<EffectWindow>(rangee)]() {
                if (!fenetre || !fenetre->isMinimized()) {
                    return;
                }
                if (auto it = m_windows.find(fenetre.data()); it != m_windows.end() && !it->second.render.empty()) {
                    effects->makeOpenGLContextCurrent();
                    it->second.render.clear();
                }
            });
        }
    });
""").replace("#include <QTimer>\n", "#include <QPointer>\n#include <QTimer>\n", 1)
else: print("::warning title=TippOS::blur.cpp a changé : mémoire des fenêtres réduites gardée")
open(p, "w", encoding="utf-8").write(s)
