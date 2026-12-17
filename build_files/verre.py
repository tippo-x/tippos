"""Verre TippOS : le flou suit exactement la forme de chaque panneau.   verre.py <sources de kwin-effects-glass>
L'effet prenait les panneaux de la barre, les notifications et le volume pour des fenêtres (coins de 16 px) : le flou dépassait en liseré coloré autour des coins."""
import sys
try: import mesures as M
except Exception as e: print(f"::warning title=TippOS::mesures.py illisible ({e}) : les flous gardent les coins de KDE"); sys.exit(1)
p = f"{sys.argv[1]}/src/blur.cpp"; s = open(p, encoding="utf-8").read()
a = "    if (w->isOnScreenDisplay() || w->isTooltip()) {\n        topCornerRadius = m_settings.roundedCorners.windowTopRadius;"
if s.count(a) != 1: sys.exit("blur.cpp a changé : coins des panneaux non corrigés")
s = s.replace(a, f"""    if (w->isAppletPopup()) {{ // TippOS : mêmes rayons que le thème de bureau (mesures.py)
        topCornerRadius = bottomCornerRadius = {M.PANNEAU};
    }} else if (w->isNotification() || w->isCriticalNotification() || w->isOnScreenDisplay()) {{
        topCornerRadius = bottomCornerRadius = {M.BULLE};
    }} else if (w->isTooltip()) {{
        topCornerRadius = bottomCornerRadius = {M.INFOBULLE};
    }} else if (w->isOnScreenDisplay() || w->isTooltip()) {{
        topCornerRadius = m_settings.roundedCorners.windowTopRadius;""")
# Chrome, GTK et Electron ont quelques pixels transparents dans leurs coins : cela suffisait pour flouter, à chaque image, tout ce que la fenêtre cache. On garde les coins ronds, sans le flou que personne ne voit.
b = "    cornerRadius = effectiveWindowCornerRadius(w, blurInfo.originalCornerRadius.value(), &isOverRounded);\n"
if s.count(b) == 1:
    s = s.replace(b, b + """
    if (SurfaceInterface *surface = w->surface(); surface && !blurInfo.content.has_value() && !w->decoration() && w->opacity() >= 1.0) { // TippOS
        qreal opaque = 0;
        for (const auto &rect : surface->opaque().rects()) {
            opaque += qreal(rect.width()) * rect.height();
        }
        if (opaque >= 0.97 * w->frameGeometry().width() * w->frameGeometry().height()) {
            w->window()->setBorderRadius(cornerRadius);
            return;
        }
    }
""")
else: print("::warning title=TippOS::blur.cpp a changé : flou inutile derrière les fenêtres opaques")
open(p, "w", encoding="utf-8").write(s)
