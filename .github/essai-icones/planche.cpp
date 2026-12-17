// Planche d'icônes rendue par KIconThemes, comme à l'écran. planche <thème> <sombre|clair> <liste.json> <préfixe> <tailles> <colonnes>
#include <KIconColors>
#include <KIconEngine>
#include <KIconLoader>
#include <KIconTheme>
#include <QtGui>
int main(int c, char **v) {
    QGuiApplication app(c, v);
    QString theme = v[1]; bool sombre = QString(v[2]) == "sombre";
    KIconTheme::forceThemeForTests(theme); QIcon::setThemeName(theme);
    QFile f(v[3]); f.open(QIODevice::ReadOnly); QJsonArray secs = QJsonDocument::fromJson(f.readAll()).array();
    QList<int> T; for (auto &s : QString(v[5]).split(',')) T << s.toInt();
    int col = atoi(v[6]), large = 0, haut = 0; for (int t : T) { large += t + 10; haut = qMax(haut, t); }
    int W = qMax(118, large + 12), H = haut + 50;
    QColor fond(sombre ? "#1d1d33" : "#f3f4fb"), texte(sombre ? "#f2f3f7" : "#15161c");
    QPalette p; p.setColor(QPalette::WindowText, texte); p.setColor(QPalette::Text, texte); p.setColor(QPalette::Window, fond); p.setColor(QPalette::Base, fond); p.setColor(QPalette::Highlight, QColor("#4f7cff")); p.setColor(QPalette::HighlightedText, Qt::white);
    QFile tsv(QString(v[4]) + ".tsv"); tsv.open(QIODevice::WriteOnly); int n = 0;
    for (auto s : secs) {
        auto o = s.toObject(); auto noms = o["noms"].toArray(); if (noms.isEmpty()) continue;
        int lig = (noms.size() + col - 1) / col; qreal ech = qEnvironmentVariable("ECH", "1").toDouble(); QImage im(QSize(W * col, 34 + H * lig) * ech, QImage::Format_ARGB32_Premultiplied); im.setDevicePixelRatio(ech); im.fill(fond);
        QPainter q(&im); q.setPen(texte); QFont g("Google Sans Flex"); g.setPixelSize(17); g.setBold(true); q.setFont(g); q.drawText(8, 23, o["titre"].toString());
        g.setPixelSize(10); g.setBold(false); q.setFont(g); int i = 0;
        for (auto e : noms) {
            QString nom = e.toArray()[0].toString(), etq = e.toArray()[1].toString(); int x = (i % col) * W, y = 34 + (i / col) * H; ++i;
            QString ch = KIconLoader::global()->iconPath(nom, -haut, true); if (QFileInfo(nom).isAbsolute()) ch = nom;
            QString tag = ch.isEmpty() ? "ABSENT" : ch.section('/', 4, 4); QString reel = QFileInfo(ch).canonicalFilePath();
            QColor t = ch.isEmpty() ? QColor("#ff4d4d") : tag.startsWith("TippOS") ? QColor("#35c48a") : tag.startsWith("Colloid") ? QColor("#7a9cff") : QColor("#ffa03a");
            QIcon ic(new KIconEngine(nom, KIconColors(p), KIconLoader::global())); int xx = x + (W - large + 10) / 2;
            for (int z : T) { q.drawPixmap(QRect(xx, y + haut - z, z, z), ic.pixmap(QSize(z, z), qEnvironmentVariable("ECH", "1").toDouble())); xx += z + 10; }
            QFontMetrics m(q.font()); q.setPen(texte); q.drawText(QRect(x, y + haut + 4, W, 14), Qt::AlignHCenter, m.elidedText(etq.isEmpty() ? nom : etq, Qt::ElideRight, W - 4));
            q.setPen(t); q.drawText(QRect(x, y + haut + 17, W, 14), Qt::AlignHCenter, m.elidedText(etq.isEmpty() ? tag : nom, Qt::ElideMiddle, W - 4));
            tsv.write((o["titre"].toString() + "\t" + nom + "\t" + etq + "\t" + ch + "\t" + reel + "\n").toUtf8());
        }
        q.end(); im.save(QString("%1-%2.png").arg(v[4]).arg(++n, 2, 10, QChar('0')));
    }
}
