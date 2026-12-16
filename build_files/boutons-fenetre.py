"""Boutons de fenêtre façon Windows (trait, carré, croix) au lieu des chevrons KDE, dans la décoration Darkly."""
import sys
p = sys.argv[1] + "/kdecoration/darklybutton.cpp"; s = open(p).read()
R = [
 ("painter->drawPolygon(QVector<QPointF>{QPointF(4, 9), QPointF(9, 4), QPointF(14, 9), QPointF(9, 14)});",
  "painter->drawRoundedRect(QRectF(4.5, 6.5, 7, 7), 1.5, 1.5);\n                painter->drawPolyline(QVector<QPointF>{QPointF(7, 4.5), QPointF(12, 4.5), QPointF(13.5, 6), QPointF(13.5, 11)});"),
 ("painter->drawPolyline(QVector<QPointF>{QPointF(4, 11), QPointF(9, 6), QPointF(14, 11)});", "painter->drawRoundedRect(QRectF(5, 5, 8, 8), 1.6, 1.6);"),
 ("painter->drawPolyline(QVector<QPointF>{QPointF(4, 7), QPointF(9, 12), QPointF(14, 7)});", "painter->drawLine(QPointF(4.5, 9), QPointF(13.5, 9));"),
]
i = s.index("case DecorationButtonType::Maximize: {"); j = s.index("case DecorationButtonType::OnAllDesktops: {"); bloc = s[i:j]
for a, b in R:
    if a not in bloc: sys.exit("Le dessin des boutons a changé dans Darkly : " + a[:60])
    bloc = bloc.replace(a, b, 1)
open(p, "w").write(s[:i] + bloc + s[j:])
