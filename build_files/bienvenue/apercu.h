// Petits bureaux de la page « Apparence » : dessinés une fois, hors de l'interface, à la taille exacte de l'écran. image://apercu/<clair|sombre|auto>/<dock|barre>/<bureau|bas>
#pragma once
#include <QImageReader>
#include <QPainter>
#include <QPainterPath>
#include <QQuickImageProvider>

class Apercu : public QQuickImageProvider {
public:
    Apercu() : QQuickImageProvider(QQuickImageProvider::Image) {}
    QImage requestImage(const QString &id, QSize *taille, const QSize &voulue) override {
        const QStringList m = id.split(QLatin1Char('/'));
        const bool bas = m.value(2) == QLatin1String("bas"), barre = m.value(1) == QLatin1String("barre");
        const QSizeF l = bas ? QSizeF(152, 68) : QSizeF(264, 156);
        const QSize px = voulue.isValid() && !voulue.isEmpty() ? voulue : l.toSize();
        QImage im(px, QImage::Format_ARGB32_Premultiplied); im.fill(Qt::transparent);
        QPainter p(&im); p.setRenderHints(QPainter::Antialiasing | QPainter::SmoothPixmapTransform); p.scale(px.width() / l.width(), px.height() / l.height());
        const qreal rayon = bas ? 10 : 14; const QRectF cadre(QPointF(0, 0), l);
        QPainterPath forme; forme.addRoundedRect(cadre, rayon, rayon);
        const auto scene = [&](bool sombre) { QBrush b(bureau(px, l, sombre, barre, bas)); b.setTransform(QTransform::fromScale(l.width() / px.width(), l.height() / px.height())); return b; };
        p.fillPath(forme, scene(m.value(0) == QLatin1String("sombre")));
        if (m.value(0) == QLatin1String("auto")) {          // moitié jour, moitié nuit
            QPainterPath d; d.addPolygon(QPolygonF(QList<QPointF>{ {l.width() * .59, 0}, {l.width(), 0}, {l.width(), l.height()}, {l.width() * .41, l.height()} })); d.closeSubpath();
            p.fillPath(d.intersected(forme), scene(true));
        }
        p.setPen(QPen(QColor(255, 255, 255, 46), 1)); p.setBrush(Qt::NoBrush); p.drawRoundedRect(cadre.adjusted(.5, .5, -.5, -.5), rayon - .5, rayon - .5);
        p.end(); if (taille) *taille = px; return im;
    }
private:
    static QImage bureau(const QSize &px, const QSizeF &l, bool sombre, bool barre, bool bas) {
        QImage im(px, QImage::Format_RGB32); im.fill(sombre ? QColor(24, 24, 60) : QColor(190, 210, 250));
        QPainter p(&im); p.setRenderHints(QPainter::Antialiasing | QPainter::SmoothPixmapTransform);
        QImageReader fond(QStringLiteral("/usr/share/wallpapers/TippOS/contents/images%1/3840x2160.jpg").arg(sombre ? QStringLiteral("_dark") : QString()));
        if (const QSize t = fond.size(); t.isValid()) {     // décodé directement en petit
            fond.setScaledSize(t.scaled(px, Qt::KeepAspectRatioByExpanding)); const QImage i = fond.read();
            p.drawImage(QPoint((px.width() - i.width()) / 2, bas ? px.height() - i.height() : (px.height() - i.height()) / 2), i);
        }
        p.scale(px.width() / l.width(), px.height() / l.height()); p.setPen(Qt::NoPen);
        const auto verre = [&](qreal a) { QColor c = sombre ? QColor(30, 31, 46) : QColor(255, 255, 255); c.setAlphaF(a); return c; };
        const auto encre = [&](qreal a) { QColor c = sombre ? QColor(255, 255, 255) : QColor(20, 24, 40); c.setAlphaF(a); return c; };
        const auto bloc = [&](qreal x, qreal y, qreal w, qreal h, qreal r, const QBrush &b) { p.setBrush(b); p.drawRoundedRect(QRectF(x, y, w, h), r, r); };
        const qreal L = l.width(), H = l.height();
        if (!bas) {                                         // une fenêtre, avec sa liste et ses dossiers
            const qreal x = 52, y = 30, w = 160, h = 86;
            for (int i = 9; i > 0; --i) bloc(x - i, y - i + 5, w + 2 * i, h + 2 * i, 7 + i, QColor(0, 0, 30, sombre ? 9 : 5));
            bloc(x, y, w, h, 7, verre(sombre ? .86 : .90));
            p.setPen(QPen(encre(sombre ? .16 : .07), .6)); p.setBrush(Qt::NoBrush); p.drawRoundedRect(QRectF(x, y, w, h), 7, 7); p.setPen(Qt::NoPen);
            QPainterPath liste, garde; liste.addRoundedRect(QRectF(x, y, 60, h), 7, 7); garde.addRect(QRectF(x, y, 46, h)); p.fillPath(liste.intersected(garde), encre(.055));
            const qreal lg[] = {24, 29, 19, 26, 22}; for (int i = 0; i < 5; ++i) bloc(x + 9, y + 15 + i * 12, lg[i], 4, 2, i ? QBrush(encre(.22)) : QBrush(QColor(0x5b, 0x7d, 0xff)));
            for (int i = 0; i < 3; ++i) bloc(x + w - 9 - i * 7, y + 5.5, 3.5, 3.5, 1.75, encre(.30));
            for (int i = 0; i < 6; ++i) {
                const bool v = i % 3 == 1; const qreal a = x + 58 + (i % 3) * 33, b = y + 18 + (i / 3) * 32;
                QLinearGradient d(0, b, 0, b + 18); d.setColorAt(0, v ? QColor(0xb0, 0x8c, 0xff) : QColor(0x7a, 0xb0, 0xff)); d.setColorAt(1, v ? QColor(0x7a, 0x4d, 0xf0) : QColor(0x4a, 0x78, 0xf0));
                bloc(a, b, 10, 6, 2, d); bloc(a, b + 2.5, 22, 16, 3.5, d);
            }
        }
        const QColor c[5][2] = { {QColor(0x37, 0xb6, 0xff), QColor(0x8a, 0x3d, 0xff)}, {QColor(0x6f, 0xb8, 0xff), QColor(0x3f, 0x7b, 0xff)}, {QColor(0xc5, 0x8b, 0xff), QColor(0x7a, 0x4d, 0xff)}, {QColor(0xff, 0xb5, 0x6b), QColor(0xff, 0x7a, 0x59)}, {QColor(0x5f, 0xe0, 0xb4), QColor(0x1f, 0xa9, 0x8c)} };
        const auto applis = [&](qreal s, qreal y, qreal e) { qreal x = (L - 5 * s - 4 * e) / 2; for (const auto &k : c) { QLinearGradient d(0, y, 0, y + s); d.setColorAt(0, k[0]); d.setColorAt(1, k[1]); bloc(x, y, s, s, s * .28, d); x += s + e; } };
        const auto heure = [&](qreal y) { bloc(L - 26, y, 18, 2.4, 1.2, encre(.75)); bloc(L - 34, y, 4, 2.4, 1.2, encre(.55)); bloc(L - 41, y, 4, 2.4, 1.2, encre(.55)); };
        if (barre) { p.fillRect(QRectF(0, H - 20, L, 20), verre(sombre ? .74 : .78)); p.fillRect(QRectF(0, H - 20, L, .7), encre(.10)); applis(12, H - 16, 6); if (!bas) heure(H - 11.2); }
        else {
            if (!bas) { p.fillRect(QRectF(0, 0, L, 9), verre(sombre ? .40 : .46)); bloc(8, 2.5, 4, 4, 1.4, QColor(0x5b, 0x7d, 0xff)); bloc(16, 3.3, 16, 2.4, 1.2, encre(.75)); heure(3.3); }
            const qreal w = 5 * 13 + 4 * 5 + 10, x = (L - w) / 2, y = H - 27;
            bloc(x, y, w, 21, 7, verre(sombre ? .50 : .55)); p.setPen(QPen(QColor(255, 255, 255, sombre ? 70 : 150), .7)); p.setBrush(Qt::NoBrush); p.drawRoundedRect(QRectF(x, y, w, 21), 7, 7); p.setPen(Qt::NoPen);
            applis(13, y + 4, 5);
        }
        return im;
    }
};
