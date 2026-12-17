"""Fenêtres que le système ouvre tout seul, redessinées (mêmes programmes, autre dessin) :
  dialogues.py motdepasse <sources de polkit-kde-agent-1>      demande de mot de passe administrateur
  dialogues.py portail    <sources de xdg-desktop-portal-kde>  autorisations, partage d'écran
  dialogues.py capture    <sources de spectacle>               outil de capture d'écran
  dialogues.py executer   <sources de plasma-workspace>        « Exécuter »
SÉCURITÉ : aucune décision n'est touchée. Qui demande, quoi, sous quel compte, et ce que font « Autoriser » et « Refuser » restent du ressort
du programme de KDE. Si KDE a modifié les passages visés, ou s'il attend autre chose de ces fenêtres, on s'arrête et l'image garde celles d'origine."""
import re, sys
QUOI, S = sys.argv[1], sys.argv[2]
def lire(f): return open(f"{S}/{f}", encoding="utf-8").read()
def ecrire(f, s): open(f"{S}/{f}", "w", encoding="utf-8", newline="\n").write(s)
def changer(f, *paires):
    s = lire(f)
    for a, b, *n in paires:
        n = n[0] if n else 1
        if s.count(a) != n: sys.exit(f"{f} a changé : {a[:80]!r} trouvé {s.count(a)} fois au lieu de {n}")
        s = s.replace(a, b)
    ecrire(f, s)
def couper(f, marque):                               # garde la logique, au-dessus de la marque ; le dessin, en dessous, est remplacé
    s = lire(f)
    if s.count(marque) != 1: sys.exit(f"{f} a changé : {marque[:60]!r} introuvable")
    ecrire(f, s.split(marque)[0])
def exactement(f, motif, attendu):                   # ce que le programme attend du dessin : ni moins, ni plus
    vu = set(re.findall(motif, lire(f), re.M)); attendu = set(attendu.split())
    if vu != attendu: sys.exit(f"{f} a changé : nouveau {sorted(vu - attendu)}, disparu {sorted(attendu - vu)}")

LICENCE = "// TippOS\n// SPDX-License-Identifier: LGPL-2.0-or-later\n"

# ---- Pièces communes : verre, bouton, dessins au trait ----
VERRE = LICENCE + r'''// Panneau de verre : teinte, liseré et reflet du haut. Le flou et l'ombre viennent de KWin (tippos_verre.h).
import QtQuick
import QtQuick.Shapes
import org.kde.kirigami as Kirigami

Item {
    id: verre
    readonly property color fond: Kirigami.Theme.backgroundColor
    readonly property bool sombre: fond.r * .3 + fond.g * .59 + fond.b * .11 < .5
    readonly property real rayon: 24
    Rectangle { anchors.fill: parent; radius: verre.rayon; color: verre.sombre ? Qt.rgba(28/255, 28/255, 48/255, .58) : Qt.rgba(250/255, 250/255, 1, .72) }
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1; fillRule: ShapePath.OddEvenFill
            fillGradient: LinearGradient {
                x1: 0; y1: 0; x2: 0; y2: verre.rayon
                GradientStop { position: 0; color: Qt.rgba(1, 1, 1, verre.sombre ? .32 : .95) }
                GradientStop { position: .45; color: Qt.rgba(1, 1, 1, verre.sombre ? .17 : .60) }
                GradientStop { position: 1; color: Qt.rgba(1, 1, 1, verre.sombre ? .17 : .60) }
            }
            PathRectangle { x: 0; y: 0; width: verre.width; height: verre.height; radius: verre.rayon }
            PathRectangle { x: 1; y: 1; width: verre.width - 2; height: verre.height - 2; radius: verre.rayon - 1 }
        }
    }
}
'''
BOUTON = LICENCE + r'''// Bouton en pilule. « principal » : le dégradé d'accent ; « nu » : seulement le texte (Détails)
import QtQuick
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami

T.Button {
    id: b
    property bool principal: false
    property bool nu: false
    property string dit                     // notre texte ; sinon celui de KDE, déjà traduit
    readonly property string affiche: (dit || text).replace(/&(?!&)/, "")
    Accessible.name: affiche
    readonly property real echelle: Math.max(.8, Kirigami.Theme.defaultFont.pointSize / 10)
    implicitWidth: Math.max(nu ? 0 : 112 * echelle, contenu.implicitWidth + leftPadding + rightPadding)
    implicitHeight: Math.round(36 * echelle)
    leftPadding: nu ? 0 : 18 * echelle; rightPadding: nu ? 8 * echelle : 18 * echelle
    hoverEnabled: true
    font { family: Kirigami.Theme.defaultFont.family; pixelSize: Math.round(14 * echelle); weight: Font.DemiBold; hintingPreference: Font.PreferNoHinting }
    Keys.onReturnPressed: click()
    Keys.onEnterPressed: click()
    contentItem: Item {
        implicitWidth: contenu.implicitWidth
        Row {
            id: contenu
            anchors.centerIn: parent
            spacing: 6 * b.echelle
            opacity: !b.enabled ? .45 : b.nu && !b.hovered ? .70 : 1
            TipposGlyphe { visible: b.nu; width: 16 * b.echelle; height: width; anchors.verticalCenter: parent.verticalCenter; rotation: b.checked ? 180 : 0; trace: "M7 10l5 5 5-5"; trait: 2.2 }
            Text { text: b.affiche; textFormat: Text.PlainText; font: b.font; color: b.principal ? "#ffffff" : Kirigami.Theme.textColor; anchors.verticalCenter: parent.verticalCenter }
        }
    }
    background: Item {
        Rectangle {
            visible: !b.nu
            anchors.fill: parent; radius: height / 2
            color: Qt.alpha(Kirigami.Theme.textColor, b.down ? .22 : b.hovered ? .17 : .11)
            gradient: b.principal ? plein : null
            border { width: 1; color: b.principal ? Qt.rgba(1, 1, 1, .20) : Qt.alpha(Kirigami.Theme.textColor, .06) }
            opacity: !b.enabled ? .5 : b.principal && b.down ? .78 : b.principal && b.hovered ? .92 : 1
            Gradient { id: plein; GradientStop { position: 0; color: "#6a8dff" } GradientStop { position: 1; color: "#4f6dff" } }
        }
        Rectangle { visible: b.visualFocus; anchors { fill: parent; margins: -3; leftMargin: b.nu ? -8 : -3 } radius: height / 2; color: "transparent"; border { width: 2; color: Qt.rgba(106/255, 141/255, 1, .8) } }
    }
    scale: down && !nu ? .97 : 1
    Behavior on scale { NumberAnimation { duration: Kirigami.Units.shortDuration; easing.type: Easing.OutCubic } }
}
'''
GLYPHE = LICENCE + r'''// Petit dessin au trait, 1,9 px pour 24
import QtQuick
import QtQuick.Shapes
import org.kde.kirigami as Kirigami

Item {
    id: glyphe
    property string trace
    property color couleur: Kirigami.Theme.textColor
    property real trait: 1.9
    Shape {
        width: 24; height: 24
        scale: glyphe.width / 24
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: glyphe.couleur; strokeWidth: glyphe.trait; fillColor: "transparent"
            capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
            PathSvg { path: glyphe.trace }
        }
    }
}
'''
TUILE = LICENCE + r'''// Le dessin de la fenêtre : glyphe blanc sur dégradé d'accent, ou l'icône donnée par l'appli
import QtQuick
import org.kde.kirigami as Kirigami

Item {
    id: tuile
    property string trace
    property var icone
    property real echelle: 1
    implicitWidth: Math.round(52 * echelle); implicitHeight: implicitWidth
    Kirigami.ShadowedRectangle {
        visible: tuile.trace !== ""
        anchors.fill: parent; radius: Math.round(15 * tuile.echelle)
        color: "#5f7cff"
        shadow { size: 16; yOffset: 5; color: Qt.rgba(50/255, 70/255, 200/255, .35) }
        Rectangle {
            anchors.fill: parent; radius: parent.radius
            gradient: Gradient { GradientStop { position: 0; color: "#7f9cff" } GradientStop { position: 1; color: "#4f6dff" } }
            border { width: 1; color: Qt.rgba(1, 1, 1, .20) }
        }
        TipposGlyphe { anchors.centerIn: parent; width: Math.round(26 * tuile.echelle); height: width; couleur: "#ffffff"; trace: tuile.trace }
    }
    Kirigami.Icon { visible: tuile.trace === ""; anchors.fill: parent; source: tuile.icone ?? ""; fallback: "dialog-question" }
}
'''
PIECES = (("Verre", VERRE), ("Bouton", BOUTON), ("Glyphe", GLYPHE), ("Tuile", TUILE))
# Flou qui suit exactement le panneau, et vraie ombre de fenêtre (dessinée par KWin, hors de la fenêtre)
ENTETE = r'''// TippOS
// SPDX-License-Identifier: LGPL-2.0-or-later
#pragma once
#include <KWindowEffects>
#include <KWindowShadow>
#include <QColor>
#include <QImage>
#include <QPainterPath>
#include <QPolygon>
#include <QRegion>
#include <QWindow>
#include <algorithm>
#include <cmath>

namespace Tippos
{
constexpr int Rayon = 24, MargeH = 84, MargeHaut = 66, MargeBas = 112, Dedans = 104;

inline double distance(double x, double y, double l, double h, double r) // au bord du panneau ; négatif = dedans
{
    const double qx = std::abs(x - l / 2) - l / 2 + r, qy = std::abs(y - h / 2) - h / 2 + r;
    return std::hypot(std::max(qx, 0.), std::max(qy, 0.)) + std::min(std::max(qx, qy), 0.) - r;
}

inline QImage ombre() // deux ombres (large et proche), évidées sous le panneau : le verre ne les voit pas
{
    const int c = 2 * Dedans + 8; // côté du panneau modèle, découpé ensuite en neuf
    QImage i(c + 2 * MargeH, c + MargeHaut + MargeBas, QImage::Format_ARGB32);
    for (int y = 0; y < i.height(); ++y) {
        for (int x = 0; x < i.width(); ++x) {
            const double px = x + .5 - MargeH, py = y + .5 - MargeHaut;
            const double large = .42 * .5 * std::erfc(distance(px, py - 24, c, c, Rayon) / (30 * M_SQRT2));
            const double proche = .25 * .5 * std::erfc(distance(px, py - 2, c, c, Rayon) / (4 * M_SQRT2));
            const double bord = std::min({px + MargeH, py + MargeHaut, c + MargeH - px, c + MargeBas - py}) / 16; // s'éteint avant le bord de l'image
            const double dehors = std::clamp(distance(px, py, c, c, Rayon) + .5, 0., 1.);
            i.setPixelColor(x, y, QColor(0, 0, 20, qRound(255 * (1 - (1 - large) * (1 - proche)) * dehors * std::clamp(bord, 0., 1.))));
        }
    }
    return i.convertToFormat(QImage::Format_ARGB32_Premultiplied);
}

inline void habiller(QWindow *f)
{
    if (!f) {
        return;
    }
    auto flou = [f] {
        if (f->width() <= 0 || f->height() <= 0) {
            return;
        }
        QPainterPath p;
        p.addRoundedRect(QRectF(0, 0, f->width(), f->height()), Rayon, Rayon);
        KWindowEffects::enableBlurBehind(f, true, QRegion(p.toFillPolygon().toPolygon()));
    };
    QObject::connect(f, &QWindow::widthChanged, f, flou);
    QObject::connect(f, &QWindow::heightChanged, f, flou);
    flou();
    const QImage i = ombre();
    const int g = MargeH + Dedans, h = MargeHaut + Dedans, b = MargeBas + Dedans, d = i.width() - g, e = i.height() - b;
    auto tuile = [&i](int x, int y, int l, int k) {
        auto t = KWindowShadowTile::Ptr::create();
        t->setImage(i.copy(x, y, l, k));
        t->create();
        return t;
    };
    auto *s = new KWindowShadow(f);
    s->setTopLeftTile(tuile(0, 0, g, h));
    s->setTopTile(tuile(g, 0, d - g, h));
    s->setTopRightTile(tuile(d, 0, g, h));
    s->setLeftTile(tuile(0, h, g, e - h));
    s->setRightTile(tuile(d, h, g, e - h));
    s->setBottomLeftTile(tuile(0, e, g, b));
    s->setBottomTile(tuile(g, e, d - g, b));
    s->setBottomRightTile(tuile(d, e, g, b));
    s->setPadding(QMargins(MargeH, MargeHaut, MargeH, MargeBas));
    s->setWindow(f);
    s->create();
}
}
'''
TRACES = dict(
    cadenas="M8.2 10.5h7.6a3.2 3.2 0 0 1 3.2 3.2v3.6a3.2 3.2 0 0 1-3.2 3.2H8.2A3.2 3.2 0 0 1 5 17.3v-3.6a3.2 3.2 0 0 1 3.2-3.2zM8 10.5V8a4 4 0 0 1 8 0v2.5M12 14.5v2",
    camera="M6 7h6.5a3 3 0 0 1 3 3v4.5a3 3 0 0 1-3 3H6a3 3 0 0 1-3-3V10a3 3 0 0 1 3-3zM15.5 11l5-2.5v7.5l-5-2.5",
    micro="M12 3.5a3 3 0 0 1 3 3v5a3 3 0 0 1-6 0v-5a3 3 0 0 1 3-3zM6 11.5a6 6 0 0 0 12 0M12 17.5v3",
    lieu="M12 21s-7-6-7-11a7 7 0 0 1 14 0c0 5-7 11-7 11zM12 7.5a2.5 2.5 0 1 1 0 5 2.5 2.5 0 0 1 0-5z",
    ecran="M6 4.5h12a3 3 0 0 1 3 3V14a3 3 0 0 1-3 3H6a3 3 0 0 1-3-3V7.5a3 3 0 0 1 3-3zM9 20.5h6M12 14V8.5M9.5 10.5L12 8l2.5 2.5",
    capture="M4 8V6.5A2.5 2.5 0 0 1 6.5 4H8M16 4h1.5A2.5 2.5 0 0 1 20 6.5V8M20 16v1.5a2.5 2.5 0 0 1-2.5 2.5H16M8 20H6.5A2.5 2.5 0 0 1 4 17.5V16M12 8.5a3.5 3.5 0 1 1 0 7 3.5 3.5 0 0 1 0-7z",
    clavier="M5.5 6h13a3 3 0 0 1 3 3v6a3 3 0 0 1-3 3h-13a3 3 0 0 1-3-3V9a3 3 0 0 1 3-3zM6.5 10h.1M10.2 10h.1M13.9 10h.1M17.5 10h.1M8 14.2h8",
    souris="M12 3.5a5.5 5.5 0 0 1 5.5 5.5v6a5.5 5.5 0 0 1-11 0V9A5.5 5.5 0 0 1 12 3.5zM12 7.5v3",
    image="M6.5 4.5h11a3 3 0 0 1 3 3v9a3 3 0 0 1-3 3h-11a3 3 0 0 1-3-3v-9a3 3 0 0 1 3-3zM4 16l4.5-4.5 4 4 2.5-2.5 5 4.5M15.5 8.5h.1",
    cle="M12 20.5V4M9.5 6.5L12 3.5l2.5 3M12 17l-4.5-3v-2.5M12 14.5l4.5-3V9M7.5 10.5h.1M16.5 8h.1",
    applis="M6 4.5h3A1.5 1.5 0 0 1 10.5 6v3A1.5 1.5 0 0 1 9 10.5H6A1.5 1.5 0 0 1 4.5 9V6A1.5 1.5 0 0 1 6 4.5zM15 4.5h3A1.5 1.5 0 0 1 19.5 6v3a1.5 1.5 0 0 1-1.5 1.5h-3A1.5 1.5 0 0 1 13.5 9V6A1.5 1.5 0 0 1 15 4.5zM6 13.5h3a1.5 1.5 0 0 1 1.5 1.5v3A1.5 1.5 0 0 1 9 19.5H6A1.5 1.5 0 0 1 4.5 18v-3A1.5 1.5 0 0 1 6 13.5zM15 13.5h3a1.5 1.5 0 0 1 1.5 1.5v3a1.5 1.5 0 0 1-1.5 1.5h-3a1.5 1.5 0 0 1-1.5-1.5v-3a1.5 1.5 0 0 1 1.5-1.5z",
    moi="M12 4a4 4 0 1 1 0 8 4 4 0 0 1 0-8zM4.5 20a7.5 7.5 0 0 1 15 0",
    question="M12 3.5a8.5 8.5 0 1 1 0 17 8.5 8.5 0 0 1 0-17zM9.7 9.5a2.4 2.4 0 1 1 3.5 2.2c-.8.4-1.2.9-1.2 1.8M12 16.5h.1")
def tracer(s):
    for k, v in TRACES.items(): s = s.replace(f"@{k}@", v)
    return s
# Une langue que TippOS ne parle pas encore garde la traduction de KDE (dernier argument)
DIRE = '''    function dire(en, fr, ja, autre) {
        const l = Qt.locale().name.slice(0, 2);
        return l === "fr" ? fr : l === "ja" ? ja : l === "en" || l === "C" ? en : autre;
    }
'''

# ======== Mot de passe administrateur ========
def motdepasse():
    Q, C = "qml/QuickAuthDialog.qml", "QuickAuthDialog.cpp"
    exactement(C, r'(?:property|setProperty)\("(\w+)"', "identitiesModel identitiesCurrentIndex password inlineMessageType inlineMessageText selectedIdentity")
    exactement(C, r'(?:insert\(|\{)"(\w+)", ', "mainText descriptionString descriptionActionId descriptionVendorName descriptionVendorUrl")
    exactement(C, r"S(?:IGNAL|LOT)\((\w+)\(", "accept okClicked reject rejected userSelected authenticationFailure show hide request")
    exactement(Q, r"^    signal (\w+)", "accept reject userSelected")
    exactement(Q, r"^    function (\w+)", "rejectPassword authenticationFailure request")
    exactement(Q, r"^    property (?:alias|bool|string) (\w+)", "password inlineMessageType inlineMessageText inlineMessageIcon identitiesModel identitiesCurrentIndex selectedIdentity waitingForAuthentication mainText subtitle descriptionString descriptionActionId descriptionVendorName descriptionVendorUrl")
    couper(Q, "    // add separator to window decorations\n")
    changer(Q,
     ('    title: i18n("Authentication Required")\n', '    title: i18n("Authentication Required")\n    flags: Qt.Window | Qt.FramelessWindowHint      // TippOS : verre, sans barre de titre ; on la déplace par le fond\n    color: "transparent"\n    background: TipposVerre {}\n'),
     ("    property alias inlineMessageType: inlineMessage.type\n    property alias inlineMessageText: inlineMessage.text\n    property alias inlineMessageIcon: inlineMessage.icon\n",
      "    property int inlineMessageType: Kirigami.MessageType.Information\n    property string inlineMessageText\n    property string inlineMessageIcon\n"),
     ("    property string descriptionVendorUrl\n", """    property string descriptionVendorUrl
    // TippOS : qui demande. « appli » n'est rempli que pour un programme du système reconnu (demandeur() dans QuickAuthDialog.cpp) ; sinon on montre le chemin, jamais un nom inventé.
    property string appli
    property string programme
    property string actionDemandee
    readonly property real echelle: Math.max(.8, Kirigami.Theme.defaultFont.pointSize / 10)
""" + DIRE),
     ("        inlineMessage.type = Kirigami.MessageType.Error;\n        inlineMessage.text = ", "        inlineMessageType = Kirigami.MessageType.Error;\n        inlineMessageText = "),
     ("intendedWindowWidth: Kirigami.Units.gridUnit * 35\n", "intendedWindowWidth: Math.round(440 * echelle)\n"))
    ecrire(Q, lire(Q) + tracer(r'''    DragHandler { target: null; onActiveChanged: if (active) root.startSystemMove() }

    RejectPasswordAnimation {
        id: rejectPasswordAnim
        target: column
    }

    component Texte: Text {
        property real px: 14
        color: Kirigami.Theme.textColor
        textFormat: Text.PlainText       // le texte vient du programme qui demande : jamais de mise en forme
        wrapMode: Text.Wrap
        Layout.fillWidth: true
        font { family: Kirigami.Theme.defaultFont.family; pixelSize: Math.round(px * root.echelle); weight: Font.Medium; hintingPreference: Font.PreferNoHinting }
    }
    component Rang: ColumnLayout {
        id: rang
        property string nom
        property string valeur
        property bool premier: false
        default property alias suite: droite.data
        spacing: 0
        Layout.fillWidth: true
        Rectangle { visible: !rang.premier; Layout.fillWidth: true; implicitHeight: 1; color: Qt.alpha(Kirigami.Theme.textColor, .08) }
        RowLayout {
            id: droite
            spacing: 16 * root.echelle
            Layout.topMargin: 9 * root.echelle; Layout.bottomMargin: 9 * root.echelle
            Texte { text: rang.nom; opacity: .6; Layout.fillWidth: false; Layout.preferredWidth: 76 * root.echelle; Layout.alignment: Qt.AlignTop; wrapMode: Text.NoWrap; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 11 }
            Texte { text: rang.valeur; font.weight: Font.DemiBold; wrapMode: Text.WrapAtWordBoundaryOrAnywhere }
        }
    }

    ColumnLayout {
        id: column
        spacing: 0
        anchors { top: parent.top; left: parent.left; right: parent.right; margins: Math.round(24 * root.echelle) }

        RowLayout {
            spacing: 16 * root.echelle
            TipposTuile { echelle: root.echelle; trace: "@cadenas@" }
            Texte {
                text: root.appli !== "" ? root.dire("%1 asks for your permission", "%1 demande ton autorisation", "%1 が許可を求めています", i18n("Authentication Required")).replace("%1", root.appli)
                                        : root.dire("Your permission is needed", "Ton autorisation est demandée", "許可が必要です", i18n("Authentication Required"))
                px: 20; font.weight: Font.Bold; font.letterSpacing: -.4 * root.echelle; lineHeight: 1.04
                Accessible.role: Accessible.Heading; Accessible.name: text
            }
        }
        Texte { text: root.mainText; px: 14.5; opacity: .78; lineHeight: 1.12; Layout.topMargin: 16 * root.echelle; visible: text !== "" }

        Rectangle {
            Layout.fillWidth: true
            Layout.topMargin: 16 * root.echelle
            implicitHeight: fiche.implicitHeight + 8 * root.echelle
            radius: 16 * root.echelle
            color: Qt.alpha(Kirigami.Theme.textColor, .06)
            ColumnLayout {
                id: fiche
                spacing: 0
                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 16 * root.echelle }
                Rang { premier: true; nom: root.dire("App", "Appli", "アプリ", "App"); valeur: root.appli || root.programme || root.dire("Unknown program", "Programme inconnu", "不明なプログラム", "?") }
                Rang { nom: root.dire("Action", "Action", "操作", i18n("Action:").replace(/\s*[:：]$/, "")); valeur: root.descriptionString || root.actionDemandee }
                Rang {
                    nom: root.dire("Account", "Compte", "アカウント", "Account"); valeur: identitiesSwitchButton.currentDisplay
                    SwitchButton { id: identitiesSwitchButton; visible: count > 1; text: root.dire("Change…", "Changer…", "変更…", i18n("Switch…")); font { family: Kirigami.Theme.defaultFont.family; underline: hovered; pixelSize: Math.round(13.5 * root.echelle); weight: Font.DemiBold } }
                }
                Rang { visible: details.checked; nom: root.dire("ID", "Identifiant", "ID", i18n("ID:").replace(/\s*[:：]$/, "")); valeur: root.actionDemandee }
                Rang { visible: details.checked && root.programme !== ""; nom: root.dire("Program", "Programme", "プログラム", "/usr"); valeur: root.programme }
                Rang { visible: details.checked && valeur !== ""; nom: root.dire("Vendor", "Éditeur", "提供元", i18n("Vendor:").replace(/\s*[:：]$/, "")); valeur: [root.descriptionVendorName, root.descriptionVendorUrl].filter(x => x).join("\n") }
            }
        }

        Kirigami.PasswordField {
            id: passwordField
            Layout.fillWidth: true
            Layout.topMargin: 16 * root.echelle
            implicitHeight: Math.round(42 * root.echelle)
            leftPadding: Math.round(18 * root.echelle)
            font { family: Kirigami.Theme.defaultFont.family; pixelSize: Math.round(15 * root.echelle); weight: Font.Medium; hintingPreference: Font.PreferNoHinting }
            placeholderText: i18n("Password…")
            placeholderTextColor: Qt.alpha(Kirigami.Theme.textColor, .6)
            onAccepted: root.accept()
            background: Rectangle {
                radius: height / 2
                color: Qt.alpha(Kirigami.Theme.textColor, .09)
                opacity: passwordField.enabled ? 1 : .6
                border { width: passwordField.activeFocus ? 2 : 1; color: passwordField.activeFocus ? "#6a8dff" : Qt.alpha(Kirigami.Theme.textColor, .08) }
            }
        }
        Texte {
            id: inlineMessage
            text: root.inlineMessageText
            visible: text !== ""
            px: 13; font.weight: Font.DemiBold
            Layout.topMargin: 10 * root.echelle; Layout.leftMargin: 18 * root.echelle; Layout.rightMargin: 18 * root.echelle
            color: root.inlineMessageType === Kirigami.MessageType.Error ? Kirigami.Theme.negativeTextColor : Kirigami.Theme.textColor
            Accessible.role: Accessible.AlertMessage; Accessible.name: text
        }

        // Refuser : même taille, même place, et Échap. Aussi facile que d'accepter.
        RowLayout {
            spacing: 10 * root.echelle
            Layout.topMargin: 20 * root.echelle
            TipposBouton { id: details; nu: true; checkable: true; text: i18n("Details") }
            Item { Layout.fillWidth: true }
            TipposBouton { text: root.dire("Deny", "Refuser", "拒否", i18n("Cancel")); onClicked: root.reject() }
            TipposBouton { principal: true; text: root.dire("Allow", "Autoriser", "許可", i18n("OK")); onClicked: root.accept() }
        }
    }
}
'''))
    for n, t in PIECES: ecrire(f"qml/Tippos{n}.qml", t)
    changer("QuickAuthDialog.qrc", ("        <file>qml/SwitchButton.qml</file>\n", "        <file>qml/SwitchButton.qml</file>\n" + "".join(f"        <file>qml/Tippos{n}.qml</file>\n" for n, _ in PIECES)))
    ecrire("tippos_verre.h", ENTETE)
    changer("CMakeLists.txt", ("  CoreAddons\n  Crash\n", "  CoreAddons\n  Crash\n  Config\n"), ("    KF6::CoreAddons\n", "    KF6::CoreAddons\n    KF6::ConfigCore\n"))
    # Afficher qui demande. Polkit donne le numéro du programme ; on ne montre un nom d'appli que si ce programme est dans /usr (que seul le
    # système peut écrire) et qu'une appli installée pour tous le lance. Rien de tout ça n'entre dans la décision.
    changer(C,
     ('#include "IdentitiesModel.h"\n', '#include "IdentitiesModel.h"\n#include "tippos_verre.h"\n'),
     ("#include <QQmlApplicationEngine>\n", "#include <KConfigGroup>\n#include <KDesktopFile>\n#include <KShell>\n#include <QDir>\n#include <QFileInfo>\n#include <QStandardPaths>\n\n#include <QQmlApplicationEngine>\n"),
     ("QuickAuthDialog::QuickAuthDialog(const QString &actionId,\n", r'''static void demandeur(const PolkitQt1::Details &details, QVariantMap &props) // TippOS : affichage seulement
{
    bool ok = false;
    const qlonglong pid = details.lookup(QStringLiteral("polkit.subject-pid")).toLongLong(&ok);
    if (!ok || pid <= 0) {
        return;
    }
    const QString exe = QFile::symLinkTarget(QStringLiteral("/proc/%1/exe").arg(pid));
    if (exe.isEmpty()) {
        return;
    }
    props.insert(QStringLiteral("programme"), exe);
    if (!exe.startsWith(QLatin1String("/usr/")) || exe.startsWith(QLatin1String("/usr/local/")) || exe.endsWith(QLatin1String(" (deleted)"))) {
        return;
    }
    const QDir dossier(QStringLiteral("/usr/share/applications"));
    QString nom;
    const auto fichiers = dossier.entryList({QStringLiteral("*.desktop")}, QDir::Files, QDir::Name);
    for (const QString &f : fichiers) {
        const KDesktopFile d(dossier.filePath(f));
        const QString premier = KShell::splitArgs(d.desktopGroup().readEntry("Exec")).value(0);
        if (premier.isEmpty() || QFileInfo(premier).fileName() != QFileInfo(exe).fileName()) {
            continue;
        }
        const QString chemin = premier.startsWith(QLatin1Char('/')) ? premier : QStandardPaths::findExecutable(premier, {QStringLiteral("/usr/bin"), QStringLiteral("/usr/sbin")});
        if (QFileInfo(chemin).canonicalFilePath() != exe) {
            continue;
        }
        if (nom.isEmpty() || !d.noDisplay()) {
            nom = d.readName();
        }
        if (!d.noDisplay()) {
            break;
        }
    }
    props.insert(QStringLiteral("appli"), nom);
}

QuickAuthDialog::QuickAuthDialog(const QString &actionId,
'''),
     ('        {"mainText", message},\n    };\n', '        {"mainText", message},\n        {"actionDemandee", actionId},\n    };\n    demandeur(details, props);\n'),
     ("    auto engine = new QQmlApplicationEngine(this);\n", "    QQuickWindow::setDefaultAlphaBuffer(true);\n    auto engine = new QQmlApplicationEngine(this);\n"),
     ("    m_theDialog = qobject_cast<QQuickWindow *>(engine->rootObjects().constFirst());\n", "    m_theDialog = qobject_cast<QQuickWindow *>(engine->rootObjects().constFirst());\n    Tippos::habiller(m_theDialog);\n"))

# ======== Autorisations et partage d'écran ========
def portail():
    P = "src/PortalDialog.qml"
    exactement(P, r"^    (?:required |readonly |default )*property (?:alias |\S+ )(?:/\*.*?\*/ )?(\w+)", "mainText subtitle iconName actions mainItem scrollable headerItem footerItem dialogButtonBox standardButtons dialogButtonBoxLeftItem acceptable layout contentPadding contentWidth contentHeight edgeSpacing accepted")
    exactement(P, r"^    signal (\w+)", "accept reject")
    exactement(P, r"^    function (\w+)", "present")
    couper(P, "    Item {\n        id: contentLayout\n")
    changer(P,
     ("import Qt5Compat.GraphicalEffects\n", ""),
     ("    flags: Qt.Dialog | Qt.WindowCloseButtonHint | Qt.WindowTitleHint | Qt.WindowSystemMenuHint\n",
      "    flags: Qt.Dialog | Qt.FramelessWindowHint      // TippOS : verre, sans barre de titre ; on la déplace par le fond\n    color: \"transparent\"\n    background: TipposVerre {}\n    readonly property real echelle: Math.max(.8, Kirigami.Theme.defaultFont.pointSize / 10)\n    readonly property real largeur: Math.round(440 * echelle)\n    property string ditOui\n    property string ditNon\n"),
     ("    readonly property real edgeSpacing: Kirigami.Units.largeSpacing\n", "    readonly property real edgeSpacing: Math.round(14 * echelle)\n"),
     ("    readonly property alias contentHeight: contentLayout.implicitHeight\n", "    readonly property alias contentHeight: contentLayout.implicitHeight\n" + DIRE))
    ecrire(P, lire(P) + tracer(r'''    // Le dessin selon ce qui est demandé ; sinon l'icône donnée par l'appli
    readonly property string trace: {
        const n = iconName;
        if (/^camera/.test(n)) return "@camera@";
        if (/microphone|audio-input/.test(n)) return "@micro@";
        if (/location/.test(n)) return "@lieu@";
        if (/screenshot/.test(n)) return "@capture@";
        if (/keyboard-shortcut/.test(n)) return "@clavier@";
        if (/input-devices/.test(n)) return "@souris@";
        if (/wallpaper/.test(n)) return "@image@";
        if (/media-usb/.test(n)) return "@cle@";
        if (/applications-all/.test(n)) return "@applis@";
        if (n === "krfb" || n === "ecran") return "@ecran@";
        if (n === "moi") return "@moi@";
        return n === "" || n === "dialog-question" ? "@question@" : "";
    }

    Item {
        id: contentLayout
        anchors.fill: parent
        implicitWidth: column.implicitWidth + 2 * column.anchors.margins
        implicitHeight: column.implicitHeight + 2 * column.anchors.margins

        focus: true
        Keys.onEnterPressed: root.accept()
        Keys.onReturnPressed: root.accept()
        Keys.onEscapePressed: root.reject()

        DragHandler { target: null; onActiveChanged: if (active) root.startSystemMove() }

        ColumnLayout {
            id: column
            anchors { fill: parent; margins: Math.round(24 * root.echelle) }
            spacing: 0

            RowLayout {
                visible: titre.text.length > 0 || soustitre.text.length > 0
                spacing: 16 * root.echelle
                TipposTuile { echelle: root.echelle; trace: root.trace; icone: root.iconName; Layout.alignment: titre.lineCount + soustitre.lineCount > 3 ? Qt.AlignTop : Qt.AlignVCenter }
                ColumnLayout {
                    spacing: 3 * root.echelle
                    Text {
                        id: titre
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap; textFormat: Text.RichText
                        text: root.mainText.replace(/\s*[:：]$/, "")
                        color: Kirigami.Theme.textColor
                        font { family: Kirigami.Theme.defaultFont.family; pixelSize: Math.round(20 * root.echelle); weight: Font.Bold; letterSpacing: -.4 * root.echelle; hintingPreference: Font.PreferNoHinting }
                        Accessible.role: Accessible.Heading; Accessible.name: text
                    }
                    Text {
                        id: soustitre
                        Layout.fillWidth: true
                        visible: text.length > 0
                        wrapMode: Text.Wrap; textFormat: Text.RichText
                        text: root.subtitle ?? ""
                        color: Qt.alpha(Kirigami.Theme.textColor, .66)
                        font { family: Kirigami.Theme.defaultFont.family; pixelSize: Math.round(14 * root.echelle); weight: Font.Medium; hintingPreference: Font.PreferNoHinting }
                    }
                }
            }
            QQC2.Control { topPadding: 0; bottomPadding: 0; leftPadding: 0; rightPadding: 0; Layout.fillWidth: true; Layout.topMargin: 16 * root.echelle; contentItem: root.headerItem; visible: root.headerItem?.visible ?? false }

            Component {
                id: contentComponent
                QQC2.Control { topPadding: 0; bottomPadding: 0; leftPadding: 0; rightPadding: 0; background: null; contentItem: root.mainItem }
            }
            Component {
                id: scrollComponent
                QQC2.ScrollView {
                    contentWidth: availableWidth
                    topPadding: 0; bottomPadding: 0; leftPadding: 0; rightPadding: Math.round(18 * root.echelle)      // la barre de défilement vit dans la marge
                    background: null
                    Loader { anchors { left: parent?.left; right: parent?.right } sourceComponent: contentComponent }
                }
            }
            Loader {
                id: contentsControl
                Layout.fillWidth: true; Layout.fillHeight: true
                Layout.topMargin: 16 * root.echelle
                Layout.rightMargin: root.scrollable ? -Math.round(18 * root.echelle) : 0
                sourceComponent: root.scrollable ? scrollComponent : contentComponent
                visible: !!root.mainItem && !(root.mainItem["tipposVide"] ?? false)
            }

            QQC2.Control { topPadding: 0; bottomPadding: 0; leftPadding: 0; rightPadding: 0; Layout.fillWidth: true; Layout.topMargin: 14 * root.echelle; contentItem: root.footerItem; visible: root.footerItem?.visible ?? false }
            RowLayout {
                spacing: 14 * root.echelle
                Layout.topMargin: 20 * root.echelle
                visible: footerButtonBox.visible || gauche.visible
                QQC2.Control { id: gauche; topPadding: 0; bottomPadding: 0; leftPadding: 0; rightPadding: 0; Layout.fillWidth: true; contentItem: root.dialogButtonBoxLeftItem; visible: root.dialogButtonBoxLeftItem?.visible ?? false }
                Item { Layout.fillWidth: true; visible: !gauche.visible }
                // Refuser à gauche d'accepter, même taille, et Échap partout
                QQC2.DialogButtonBox {
                    id: footerButtonBox
                    padding: 0; spacing: 10 * root.echelle; background: null
                    alignment: Qt.AlignRight
                    buttonLayout: QQC2.DialogButtonBox.GnomeLayout
                    delegate: TipposBouton {
                        principal: QQC2.DialogButtonBox.buttonRole === QQC2.DialogButtonBox.AcceptRole
                        dit: principal ? root.ditOui : QQC2.DialogButtonBox.buttonRole === QQC2.DialogButtonBox.RejectRole ? root.ditNon : ""
                    }
                    visible: count > 0 || root.actions.length > 0
                    standardButtons: root.standardButtons
                    onAccepted: root.accept()
                    onRejected: root.reject()
                    Repeater {
                        model: root.actions
                        delegate: TipposBouton {
                            required property var modelData
                            required property int index
                            action: modelData
                            principal: index === 0 && root.standardButtons === QQC2.DialogButtonBox.NoButton
                        }
                    }
                }
            }
        }
    }
}
'''))
    # Partage d'un seul écran : KDE n'offrait pas de bouton pour refuser (seulement la croix de la fenêtre). Il y en a un.
    changer("src/ScreenChooserDialog.qml",
     ("QQC2.DialogButtonBox.Ok | QQC2.DialogButtonBox.Cancel : QQC2.DialogButtonBox.NoButton", "QQC2.DialogButtonBox.Ok | QQC2.DialogButtonBox.Cancel : QQC2.DialogButtonBox.Cancel"),
     ("    width: Kirigami.Units.gridUnit * 41\n    height: Kirigami.Units.gridUnit * 41\n", "    iconName: \"ecran\"\n    width: Math.round(760 * echelle)\n    height: Math.round(Math.min(620 * echelle, Screen.desktopAvailableHeight - 80))\n"),
     ("                font.bold: true\n                text: KI18n.i18nc(\"@label separator line label", "                opacity: .6\n                font.weight: Font.DemiBold\n                text: root.dire(\"Windows\", \"Fenêtres\", \"ウィンドウ\", \"\") || KI18n.i18nc(\"@label separator line label"),
     ("                Layout.fillWidth: true\n                visible: !chipsFlow.visible\n", "                visible: false\n"),
     ("                id: searchField\n", "                id: searchField\n                Layout.fillWidth: !chipsFlow.visible\n"),
     ("        text: KI18n.i18nc(\"@option:check\", \"Allow the application", "        text: root.dire(\"Don't ask again for this app\", \"Ne plus demander pour cette appli\", \"このアプリでは次回から確認しない\", \"\") || KI18n.i18nc(\"@option:check\", \"Allow the application"))
    changer("src/UserInfoDialog.qml", ("    width: Kirigami.Units.gridUnit * 28\n", "    iconName: \"moi\"\n    width: Kirigami.Units.gridUnit * 28\n"))
    for f in ("AccessDialog", "RemoteDesktopDialog", "InputCaptureDialog", "DynamicLauncherDialog"): changer(f"src/{f}.qml", ("    width: contentWidth\n", "    width: largeur\n"))
    changer("src/AccessDialog.qml",
     ("    ColumnLayout {\n        spacing: Kirigami.Units.smallSpacing\n        QQC2.Label {\n            id: bodyLabel\n            Layout.fillWidth: true\n",
      "    ColumnLayout {\n        readonly property bool tipposVide: bodyLabel.text === \"\" && !(root.choices?.length > 0)\n        spacing: Kirigami.Units.smallSpacing\n        QQC2.Label {\n            id: bodyLabel\n            Layout.fillWidth: true\n            visible: text !== \"\"\n            lineHeight: 1.12\n            opacity: .78\n            font { pixelSize: Math.round(14.5 * root.echelle); hintingPreference: Font.PreferNoHinting }\n"),
     ("    width: largeur\n", "    width: largeur\n    ditOui: acceptLabel || dire(\"Allow\", \"Autoriser\", \"許可\", \"\")\n    ditNon: rejectLabel || dire(\"Deny\", \"Refuser\", \"拒否\", \"\")\n"))
    # Cartes d'écrans et de fenêtres : verre clair, contour d'accent sur le choix, sans fond flouté calculé en plus
    D = "src/PipeWireDelegate.qml"
    if not lire(D).rstrip().endswith("            return defaultBackground\n        })\n    }\n}"): sys.exit(f"{D} a changé : fond des cartes")
    couper(D, "    Component.onCompleted: {\n        // Awkwardly apply a conditional background.")
    ecrire(D, lire(D) + '''    padding: 12
    background: Rectangle {
        radius: 18
        color: root.checked ? Qt.rgba(106/255, 141/255, 1, .22) : Qt.alpha(Kirigami.Theme.textColor, root.down ? .13 : root.hovered ? .10 : .06)
        border { width: root.checked || root.activeFocus ? 2 : 0; color: "#6a8dff" }
    }
}
''')
    changer(D, ("                level: 2\n", "                level: 4\n                font.weight: Font.DemiBold\n"), ("            font.bold: true\n            elide: Text.ElideRight\n            text: root.itemName\n", "            font.weight: Font.DemiBold\n            elide: Text.ElideRight\n            text: root.itemName\n"),
     ("radius: Kirigami.Units.cornerRadius\n                shadow.size: 2", "radius: 12\n                shadow.size: 2"),
     ("                // we want to shrink the combobox a bit but not make it look supersquished with no padding at all\n                bottomPadding: 1\n                topPadding: 1\n                implicitHeight: contentItem.contentHeight + topPadding + bottomPadding\n", "                implicitHeight: 30\n                leftPadding: 14\n"),
     ("            Layout.preferredHeight: Kirigami.Units.gridUnit * 8\n", "            Layout.preferredHeight: Kirigami.Units.gridUnit * 9.5\n"),
     ("import QtQuick.Controls as QQC2\n", "import QtQuick.Controls as QQC2\nimport QtQuick.Templates as T\n"),
     ("        QQC2.CheckBox {\n            checked: root.checked\n", """        T.CheckBox {
            implicitWidth: 22; implicitHeight: 22
            indicator: Rectangle {
                width: 22; height: 22; radius: 11
                gradient: parent.checked ? plein : null
                color: Qt.alpha(Kirigami.Theme.textColor, parent.hovered ? .14 : .06)
                border { width: parent.checked ? 0 : 1.5; color: Qt.alpha(Kirigami.Theme.textColor, .38) }
                Gradient { id: plein; GradientStop { position: 0; color: "#6a8dff" } GradientStop { position: 1; color: "#4f6dff" } }
                TipposGlyphe { visible: parent.parent.checked; anchors.centerIn: parent; width: 15; height: 15; couleur: "#ffffff"; trait: 3; trace: "M5 12.5l4.5 4.5L19 7.5" }
            }
            checked: root.checked
"""))
    for n, t in PIECES: ecrire(f"src/Tippos{n}.qml", t)
    changer("src/CMakeLists.txt", ("        PortalDialog.qml\n", "        PortalDialog.qml\n" + "".join(f"        Tippos{n}.qml\n" for n, _ in PIECES)))
    ecrire("src/tippos_verre.h", ENTETE)
    changer("src/quickdialog.cpp",
     ('#include "quickdialog.h"\n', '#include "quickdialog.h"\n#include "tippos_verre.h"\n'),
     ("    auto engine = new QQmlApplicationEngine(this);\n", "    QQuickWindow::setDefaultAlphaBuffer(true);\n    auto engine = new QQmlApplicationEngine(this);\n"),
     ("    m_theDialog = qobject_cast<QQuickWindow *>(rootObjects.constFirst());\n", "    m_theDialog = qobject_cast<QQuickWindow *>(rootObjects.constFirst());\n    Tippos::habiller(m_theDialog);\n"))

# ======== Capture d'écran ========
def capture():
    G = "src/Gui"
    ecrire(f"{G}/TipposOutil.qml", LICENCE + r'''// Bouton d'outil : coins ronds, dessin d'une seule couleur ; « principal » : le dégradé d'accent
import QtQuick
import QtQuick.Controls as QQC
import org.kde.kirigami as Kirigami
import org.kde.spectacle.private

QQC.ToolButton {
    id: b
    property bool principal: false
    readonly property bool seul: display === QQC.ToolButton.IconOnly
    readonly property color encre: principal ? "#ffffff" : palette.windowText
    implicitHeight: QmlUtils.iconTextButtonHeight
    implicitWidth: seul ? implicitHeight : contenu.implicitWidth + (principal ? 28 : 22)
    padding: 0
    contentItem: Item {
        Row {
            id: contenu
            anchors.centerIn: parent
            spacing: 8
            opacity: b.enabled ? 1 : .35
            Kirigami.Icon { visible: b.display !== QQC.ToolButton.TextOnly && b.icon.name !== ""; width: 20; height: 20; source: b.icon.name === "camera-photo" ? "camera-photo-symbolic" : b.icon.name; color: b.encre; isMask: true; anchors.verticalCenter: parent.verticalCenter }
            Text { visible: !b.seul; text: b.text.replace(/&(?!&)/, ""); textFormat: Text.PlainText; color: b.encre; font { family: b.font.family; pixelSize: 14; weight: Font.DemiBold; hintingPreference: Font.PreferNoHinting } anchors.verticalCenter: parent.verticalCenter }
        }
    }
    background: Rectangle {
        radius: 14
        color: b.checked ? Qt.rgba(106/255, 141/255, 1, .34) : Qt.alpha(b.palette.windowText, b.down ? .20 : b.hovered ? .12 : 0)
        gradient: b.principal ? plein : null
        opacity: b.principal ? (b.down ? .78 : b.hovered ? .92 : 1) : 1
        border { width: b.visualFocus ? 2 : 0; color: "#6a8dff" }
        Gradient { id: plein; GradientStop { position: 0; color: "#6a8dff" } GradientStop { position: 1; color: "#4f6dff" } }
    }
}
''')
    changer("src/CMakeLists.txt", ("    Gui/TtToolButton.qml\n", "    Gui/TipposOutil.qml\n    Gui/TtToolButton.qml\n"))
    changer(f"{G}/TtToolButton.qml", ("QQC.ToolButton {\n    implicitHeight: QmlUtils.iconTextButtonHeight\n", "TipposOutil {\n"))
    changer(f"{G}/AnnotationsToolBarContents.qml", ("    component ToolButton: QQC.ToolButton {\n        id: button\n        property string extraHelp: \"\"\n        implicitHeight: QmlUtils.iconTextButtonHeight\n", "    component ToolButton: TipposOutil {\n        id: button\n        property string extraHelp: \"\"\n"))
    changer(f"{G}/QmlUtils.qml", ("iconTextButtonHeight: iconTextButton.implicitHeight\n", "iconTextButtonHeight: Math.max(36, iconTextButton.implicitHeight)\n"))
    changer(f"{G}/FloatingBackground.qml",
     ("    radius: Kirigami.Units.mediumSpacing / 2\n    shadow.color: Qt.rgba(0,0,0,0.2)\n    shadow.size: 9\n    shadow.yOffset: 2\n", "    radius: 14\n    shadow.color: Qt.rgba(0, 0, 20/255, 0.36)\n    shadow.size: 32\n    shadow.yOffset: 8\n"))
    changer(f"{G}/FloatingToolBar.qml",
     ("    property real radius: Kirigami.Units.mediumSpacing / 2 + background.border.width\n", "    property real radius: 20\n    readonly property bool sombre: palette.window.hslLightness < .5\n"),
     ("backgroundColorOpacity: 0.95", "backgroundColorOpacity: 0.92"), ("    spacing: Kirigami.Units.mediumSpacing\n", "    spacing: 4\n"),
     ("        color: Qt.rgba(root.palette.window.r,\n                       root.palette.window.g,\n                       root.palette.window.b, root.backgroundColorOpacity)\n", "        color: root.sombre ? Qt.rgba(34/255, 34/255, 58/255, root.backgroundColorOpacity) : Qt.rgba(248/255, 248/255, 1, root.backgroundColorOpacity)\n"),
     ("        border.color: Qt.rgba(root.palette.windowText.r,\n                              root.palette.windowText.g,\n                              root.palette.windowText.b, 0.2)\n", "        border.color: Qt.rgba(1, 1, 1, root.sombre ? .18 : .7)\n"))
    changer(f"{G}/CaptureOverlay.qml",
     ('                layer.enabled: true // improves the visuals of the opacity animation\n', "", 1), # une couche coupe l'ombre au carré
     ('            layer.enabled: true // improves the visuals of the opacity animation\n', "", 2), # une couche coupe l'ombre au carré
     ("action: AcceptAction {}\n", "action: AcceptAction {}\n                    principal: true\n", 2), ("action: RecordAction {}\n", "action: RecordAction {}\n                    principal: true\n"),
     ("        sourceComponent: Kirigami.Heading {\n            id: cropToolHelp\n", "        sourceComponent: Kirigami.Heading {\n            id: cropToolHelp\n            level: 3\n            font.weight: Font.DemiBold\n"),
     ("                color: Qt.alpha(palette.window, 0.9)\n            }\n            FontMetrics", "                color: palette.window.hslLightness < .5 ? Qt.rgba(34/255, 34/255, 58/255, .92) : Qt.rgba(248/255, 248/255, 1, .92)\n                border { width: 1; color: Qt.rgba(1, 1, 1, .18) }\n            }\n            FontMetrics"),
     ("        strokeWidth: dprRound(1)\n        strokeColor: if (enabled) {\n            return palette.active.highlight\n", "        strokeWidth: dprRound(SpectacleCore.videoPlatform.isRecording ? 1 : 2)\n        strokeColor: if (enabled) {\n            return \"#6a8dff\"\n"))
    changer(f"{G}/RecordingView.qml", ('        layer.enabled: true // makes opacity animations look better\n', ""))
    changer(f"{G}/SizeLabel.qml", ("    color: palette.windowText\n", "    color: palette.windowText\n    font { weight: Font.DemiBold; features: { \"tnum\": 1 } }\n"))
    # Poignées : ronds pleins cerclés de blanc, au lieu de quarts de disque
    changer(f"{G}/Handle.qml",
     ("    function sweepAngleForEdges(edges = root.edges) {\n", "    function sweepAngleForEdges(edges = root.edges) {\n        return 360 // TippOS\n"),
     ("strokeColor: enabled ? palette.active.highlightedText : palette.disabled.highlightedText\n    property real strokeWidth: 0\n", "strokeColor: \"#ffffff\"\n    property real strokeWidth: 2\n"), ("dprRoundEven(18)", "dprRoundEven(16)", 2))

# ======== « Exécuter » ========
def executer():
    changer("krunner/CMakeLists.txt", ("QML_FILES qml/RunCommand.qml", "QML_FILES qml/RunCommand.qml qml/TipposResultat.qml qml/TipposGlyphe.qml"))
    ecrire("krunner/qml/TipposGlyphe.qml", GLYPHE)
    ecrire("krunner/qml/TipposResultat.qml", LICENCE + r'''// Un résultat : icône, nom, et à droite son détail. Même rôle que Milou.ResultDelegate, que la liste pilote au clavier (actions, Maj+Entrée).
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami
import org.kde.milou as Milou

T.ItemDelegate {
    id: res
    required property int index
    required property var model
    property var actions: model.actions ?? []
    property string displayText: model.display ?? ""
    property string categorie: ListView.section
    property var icone: model.decoration
    property Item glisseur
    property int activeAction: -1
    readonly property bool choisi: ListView.isCurrentItem
    readonly property real echelle: Math.max(.8, Kirigami.Theme.defaultFont.pointSize / 10)
    onChoisiChanged: if (!choisi) activeAction = -1
    function activateNextAction() { if (activeAction === boutons.count - 1) return false; ++activeAction; return true }
    function activatePreviousAction() { if (activeAction < 0) return false; --activeAction; return true }
    function activateLastAction() { activeAction = boutons.count - 1 }
    readonly property string langue: Qt.locale().name.slice(0, 2)
    readonly property string detail: model.subtext || (choisi && icone ? ({ fr: "Entrée pour ouvrir", ja: "Enter で開く", en: "Enter to open", C: "Enter to open" })[langue] ?? "" : "")

    implicitHeight: Math.max(48 * echelle, nom.implicitHeight + 24 * echelle)
    leftPadding: 12 * echelle; rightPadding: 12 * echelle
    hoverEnabled: true
    down: appui.pressed
    Accessible.role: Accessible.ListItem; Accessible.name: displayText; Accessible.description: [model.subtext, categorie].filter(x => x).join(", ")
    onClicked: { ListView.view.currentIndex = index; ListView.view.runCurrentIndex() }
    onHoveredChanged: if (hovered) ListView.view.currentIndex = index
    background: null

    contentItem: Item {
        TapHandler { id: appui; onTapped: res.clicked() }        // le glisser-déposer bloque sinon le clic
        DragHandler {
            id: glisse
            enabled: !!res.glisseur
            target: null
            grabPermissions: PointerHandler.TakeOverForbidden
            onActiveChanged: {
                if (!active) { res.glisseur.Drag.active = false; return }
                const liste = res.ListView.view.model;
                dessin.grabToImage(image => {
                    const donnees = liste.getMimeData(liste.index(res.index, 0));
                    if (!donnees) return;
                    res.glisseur.Drag.imageSource = image.url;
                    res.glisseur.Drag.mimeData = Milou.MouseHelper.generateMimeDataMap(donnees);
                    res.glisseur.Drag.active = glisse.active;
                });
            }
        }
        RowLayout {
            anchors.fill: parent
            spacing: 14 * res.echelle
            Kirigami.Icon { id: dessin; visible: !!res.icone; implicitWidth: 30 * res.echelle; implicitHeight: implicitWidth; source: res.icone ?? ""; animated: false; roundToIconSize: false }
            Text {
                id: nom
                text: res.displayText
                color: Kirigami.Theme.textColor
                textFormat: res.model.multiLine ? Text.StyledText : Text.PlainText
                wrapMode: res.model.multiLine ? Text.Wrap : Text.NoWrap
                elide: Text.ElideMiddle
                Layout.fillWidth: true
                Layout.maximumWidth: implicitWidth + 1
                Layout.minimumWidth: Math.min(implicitWidth, 340 * res.echelle)       // le nom passe avant le détail
                font { family: Kirigami.Theme.defaultFont.family; pixelSize: Math.round(15 * res.echelle); weight: res.choisi ? Font.DemiBold : Font.Medium; hintingPreference: Font.PreferNoHinting }
            }
            Text {
                text: res.detail
                color: Qt.alpha(Kirigami.Theme.textColor, .6)
                textFormat: Text.PlainText; elide: Text.ElideMiddle; horizontalAlignment: Text.AlignRight
                Layout.fillWidth: true; Layout.minimumWidth: 0
                font { family: Kirigami.Theme.defaultFont.family; pixelSize: Math.round(13 * res.echelle); weight: Font.Medium; hintingPreference: Font.PreferNoHinting }
            }
            Row {
                visible: res.choisi && boutons.count > 0
                spacing: 4
                Repeater {
                    id: boutons
                    model: res.actions
                    T.ToolButton {
                        id: act
                        required property var modelData
                        required property int index
                        implicitWidth: 32 * res.echelle; implicitHeight: implicitWidth
                        hoverEnabled: true
                        checked: res.activeAction === index
                        focus: checked
                        Accessible.role: Accessible.Button; Accessible.name: modelData.text
                        Keys.onTabPressed: e => res.ListView.view.Keys.tabPressed(e)
                        Keys.onBacktabPressed: e => res.ListView.view.Keys.backtabPressed(e)
                        onClicked: res.ListView.view.runAction(index)
                        contentItem: Item { Kirigami.Icon { anchors.centerIn: parent; width: 20 * res.echelle; height: width; source: act.modelData.iconSource || "" } }
                        background: Rectangle { radius: height / 2; color: Qt.alpha(Kirigami.Theme.textColor, act.checked || act.hovered ? .16 : 0) }
                    }
                }
            }
        }
    }
}
''')
    GROUPE = r'''
            section.delegate: Text {
                required property string section
                text: section
                width: ListView.view.width
                leftPadding: 12; topPadding: 12; bottomPadding: 6
                color: Qt.alpha(Kirigami.Theme.textColor, .6)
                textFormat: Text.PlainText; elide: Text.ElideRight
                font { family: Kirigami.Theme.defaultFont.family; pixelSize: Math.round(12.5 * root.echelle); weight: Font.DemiBold; hintingPreference: Font.PreferNoHinting }
            }
'''
    CHOIX = "Rectangle { radius: 14; color: Qt.alpha(Kirigami.Theme.textColor, .12) }"
    changer("krunner/qml/RunCommand.qml",
     ("    // Spacing needs to be 0 to not make the last spacer item add a fake margin\n", """    readonly property real echelle: Math.max(.8, Kirigami.Theme.defaultFont.pointSize / 10)
    Item { // glisser un résultat vers une autre fenêtre
        id: porteur
        visible: false
        Drag.dragType: Drag.Automatic
        Drag.supportedActions: Qt.CopyAction | Qt.LinkAction
        Drag.onDragFinished: { Drag.mimeData = {}; Drag.imageSource = "" }
    }
    // Spacing needs to be 0 to not make the last spacer item add a fake margin
"""),
     ("            visible: root.runnerWindow.helpEnabled\n", "            visible: false // TippOS : « ? » dans le champ montre toujours l'aide\n"),
     ('            visible: KAuthorized.authorizeControlModule("kcm_krunnersettings")\n', "            visible: false // TippOS : dans les réglages\n"),
     ("            id: pinButton\n", "            id: pinButton\n            visible: root.runnerWindow.pinned // pour libérer une fenêtre épinglée avant la 1.6\n"),
     ("            Layout.minimumWidth: Kirigami.Units.gridUnit * 25\n            Layout.maximumWidth: Kirigami.Units.gridUnit * 25\n", """            Layout.fillWidth: true
            Layout.minimumWidth: Math.round(620 * root.echelle)
            implicitHeight: Math.round(44 * root.echelle)
            leftPadding: Math.round(50 * root.echelle)
            font { family: Kirigami.Theme.defaultFont.family; pixelSize: Math.round(20 * root.echelle); weight: Font.DemiBold; letterSpacing: -.2; hintingPreference: Font.PreferNoHinting }
"""),
     ("            background.z: -2 // The fadedTextCompletion has -1, so it appears over the background\n", "            background: Item { z: -2 }\n"),
     ("                renderType: parent.renderType\n", "                renderType: parent.renderType\n                font: parent.font\n"),
     ("            id: results\n            queryString: root.query\n", "            id: results\n            highlight: " + CHOIX + "\n            delegate: TipposResultat { width: ListView.view.width; glisseur: porteur }" + GROUPE + "            queryString: root.query\n"),
     ("        Layout.maximumHeight: Math.max(listView.contentHeight, results.contentHeight)\n", "        Layout.maximumHeight: Math.min(Math.round(500 * root.echelle), Math.max(listView.contentHeight, results.contentHeight))\n        QQC2.ScrollBar.vertical.policy: QQC2.ScrollBar.AlwaysOff\n"),
     ("        Layout.maximumHeight: listView.contentHeight\n", "        Layout.maximumHeight: Math.min(Math.round(500 * root.echelle), listView.contentHeight)\n        QQC2.ScrollBar.vertical.policy: QQC2.ScrollBar.AlwaysOff\n"),
     ("            highlight: PlasmaExtras.Highlight {}\n", "            highlight: " + CHOIX + "\n"),
     ("            delegate: Milou.ResultDelegate {\n                id: resultDelegate\n", "            delegate: TipposResultat {\n                id: resultDelegate\n"),
     ('                typeText: index === 0 ? i18n("Recent Queries") : ""\n', ""))
    # Seulement « Exécuter », sans le reste de plasma-workspace
    ecrire("CMakeLists.txt", '''cmake_minimum_required(VERSION 3.16)
project(tippos-executer VERSION @V@)
set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
find_package(ECM 6.30 REQUIRED NO_MODULE)
set(CMAKE_MODULE_PATH ${ECM_MODULE_PATH})
include(KDEInstallDirs)
include(KDECMakeSettings)
include(KDECompilerSettings NO_POLICY_SCOPE)
include(ECMQmlModule)
include(ECMGenerateDBusServiceFile)
include(ECMConfiguredInstall)
include(CMakePackageConfigHelpers)
find_package(Qt6 6.11 CONFIG REQUIRED COMPONENTS Core Gui Quick Qml DBus Widgets)
find_package(KF6 6.30 REQUIRED COMPONENTS Config CoreAddons Service KIO I18n DBusAddons Crash Runner WindowSystem)
find_package(Plasma REQUIRED)
find_package(PlasmaQuick REQUIRED)
find_package(PlasmaActivities REQUIRED)
find_package(LayerShellQt REQUIRED)
find_package(LibKWorkspace REQUIRED)
add_definitions(-DQT_NO_KEYWORDS -DTRANSLATION_DOMAIN="krunner")
add_subdirectory(krunner)
'''.replace("@V@", re.search(r'set\(PROJECT_VERSION "([\d.]+)"\)', lire("CMakeLists.txt"))[1]))

{"motdepasse": motdepasse, "portail": portail, "capture": capture, "executer": executer}[QUOI]()
print(f"dialogues.py : {QUOI} redessiné")
