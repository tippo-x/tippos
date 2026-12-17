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
open(p, "w", encoding="utf-8").write(s)
