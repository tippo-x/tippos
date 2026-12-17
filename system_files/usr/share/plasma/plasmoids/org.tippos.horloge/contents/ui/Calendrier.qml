// Le panneau : titre, mois, événements du jour choisi. Toutes les cotes sont celles de la maquette (344 px, marge 20).
import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import org.kde.kirigami as Kirigami
import "Formats.js" as F

FocusScope {
    id: vue
    required property var racine
    required property var detache
    readonly property var loc: racine.loc
    readonly property real echelle: racine ? racine.echelle : 1     // les cotes restent celles de la maquette ; tout est agrandi d'un bloc
    readonly property int margeG: detache ? detache.margeG : 0             // detache est nul un instant à la fermeture de la session
    readonly property int margeH: detache ? detache.margeH : 0
    readonly property int premier: loc.firstDayOfWeek % 7
    readonly property bool sombre: Kirigami.ColorUtils.brightnessForColor(Kirigami.Theme.backgroundColor) === Kirigami.ColorUtils.Dark
    readonly property color encre: sombre ? "#ffffff" : "#16171f"
    readonly property color accent: sombre ? "#9db4ff" : "#2d49cc"
    function duree(ms) { return Math.round(ms * Kirigami.Units.longDuration / 200); }     // 0 quand les animations sont réduites

    // ---- Aujourd'hui, jour choisi, mois montré
    readonly property string cleAuj: F.cle(racine.maintenant)
    readonly property date auj: { const p = cleAuj.split("-"); return new Date(p[0], p[1] - 1, p[2], 12); }
    property date choisi: auj
    readonly property string cleChoisi: F.cle(choisi)
    property int rang: rangDe(auj)                              // année × 12 + mois
    property string cleSurvol: ""
    readonly property bool jourVisible: rangDe(choisi) === rang // sinon on feuillette : le titre donne le mois
    readonly property bool surAuj: cleChoisi === cleAuj && jourVisible
    function rangDe(d) { return d.getFullYear() * 12 + d.getMonth(); }
    function repos(d) { return vue.loc.weekDays.indexOf(d.getDay()) < 0; }

    function aller(r, doux) {
        if (r === rang || r < 1900 * 12 || r > 2200 * 12) return;
        glisse.stop();
        const avant = page, apres = page === pageA ? pageB : pageA, sens = r > rang ? 1 : -1;
        apres.rang = r; rang = r; page = apres; cleSurvol = "";
        apres.z = 1; avant.z = 0;
        if (!doux || Kirigami.Units.longDuration === 0) { apres.opacity = 1; apres.x = grille.x; avant.opacity = 0; return; }
        glisse.avant = avant; glisse.apres = apres; glisse.sens = sens; glisse.start();
    }
    function choisir(d) { choisi = d; aller(rangDe(d), true); }
    function retour() { choisir(auj); }
    function ouvrir() {                                         // toujours rouvert sur aujourd'hui, sans animation de mois
        anime = false;
        choisi = Qt.binding(() => vue.auj); aller(rangDe(auj), false); lire();
        anime = true; entree.restart();
    }
    onCleAujChanged: if (!racine.expanded) { choisi = Qt.binding(() => vue.auj); aller(rangDe(auj), false); }

    // ---- Événements : jours fériés du pays et agenda, quand KDE les fournit
    property var agenda: ({})
    readonly property var duJour: jourVisible ? agenda[cleChoisi] || [] : []
    property var montres: []                                    // garde les derniers le temps de la fermeture
    onDuJourChanged: if (duJour.length) montres = duJour
    function teinte(e) { return e.couleur && !e.ferie ? e.couleur : e.ferie ? (sombre ? "#ff8f6b" : "#e8602c") : sombre ? "#7ea0ff" : "#4f6dff"; }
    function quand(e) {
        const a = new Date(e.debut), z = new Date(e.fin);
        if (e.entier || !isNaN(z) && F.cle(a) !== F.cle(z)) return racine.t("All day", "Toute la journée", "終日");
        return F.heure(a, loc) + (isNaN(z) || z <= a ? "" : " – " + F.heure(z, loc));
    }
    function lire() {
        if (rang < 1) return;
        const n = Object.assign({}, agenda), sources = [feries.item, perso.item].filter(s => s);
        for (let i = -6; i < 42; i++) {
            const d = new Date(Math.floor(rang / 12), rang % 12, 1 + i, 12), vus = {};
            const l = [].concat(...sources.map(s => s.evenements(d))).filter(e => e.titre && !vus[e.titre + e.debut] && (vus[e.titre + e.debut] = true));
            if (l.length) n[F.cle(d)] = l; else delete n[F.cle(d)];
        }
        agenda = n;
    }
    function brancher(l, nom, ferie) { l.setSource("Source.qml", { greffon: nom, ferie: ferie, premier: premier, rang: rang }); }
    Component.onCompleted: { brancher(feries, "holidaysevents", true); brancher(perso, "pimevents", false); }
    Loader { id: feries; onLoaded: { item.rang = Qt.binding(() => vue.rang); item.pret.connect(vue.lire); } }
    Loader { id: perso; onLoaded: { item.rang = Qt.binding(() => vue.rang); item.pret.connect(vue.lire); } }

    // ---- Taille : le panneau s'étire en douceur quand le mois ou les événements changent
    property bool anime: false
    readonly property int hautGrille: 108
    readonly property real placeEv: Math.max(37, Math.min(212, (Screen.height - 84) / echelle - 374))          // 374 : mois de six rangées et marges
    property real basGrille: hautGrille + page.rangees * 38
    property real hautEvenements: duJour.length ? Math.min(colEv.implicitHeight, placeEv) + 25 : 0
    Behavior on basGrille { enabled: vue.anime; NumberAnimation { duration: vue.duree(220); easing.type: Easing.OutCubic } }
    Behavior on hautEvenements { enabled: vue.anime; NumberAnimation { duration: vue.duree(220); easing.type: Easing.OutCubic } }
    Layout.preferredWidth: detache.largeurUtile; Layout.minimumWidth: Layout.preferredWidth; Layout.maximumWidth: Layout.preferredWidth
    Layout.preferredHeight: Math.round((Math.round(basGrille + hautEvenements) + 13) * echelle) - detache.margeH - detache.margeB
    Layout.minimumHeight: Layout.preferredHeight; Layout.maximumHeight: Layout.preferredHeight

    focus: true
    Keys.onPressed: e => {
        const pas = { [Qt.Key_Left]: -1, [Qt.Key_Right]: 1, [Qt.Key_Up]: -7, [Qt.Key_Down]: 7 }[e.key];
        e.accepted = true;
        if (pas && e.modifiers & Qt.ControlModifier) choisir(new Date(choisi.getFullYear(), choisi.getMonth(), choisi.getDate() + pas, 12));
        else if (pas) aller(rang + Math.sign(pas), true);
        else if (e.key === Qt.Key_PageUp) aller(rang - 1, true);
        else if (e.key === Qt.Key_PageDown) aller(rang + 1, true);
        else if (e.key === Qt.Key_Home) retour();
        else e.accepted = false;
    }
    WheelHandler {
        property real cumul: 0
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        orientation: Qt.Vertical
        onWheel: e => {
            cumul += e.angleDelta.y || e.angleDelta.x;
            if (Math.abs(cumul) >= 120) { vue.aller(vue.rang - Math.sign(cumul), true); cumul = 0; }
        }
    }

    Item {                                                      // repère de la maquette : 0,0 = coin du panneau visible
        id: cadre
        x: -vue.margeG; width: 344; height: parent.height / vue.echelle
        transform: [Scale { xScale: vue.echelle; yScale: vue.echelle }, Translate { id: decale; y: -vue.margeH }]
        NumberAnimation { id: entree; target: decale; property: "y"; from: -vue.margeH - 8; to: -vue.margeH; duration: vue.duree(200); easing.type: Easing.OutCubic }

        MouseArea {                                             // titre : revient à aujourd'hui
            id: titre
            x: 20; y: 20; width: reglages.x - 8 - x; height: 52
            enabled: !vue.surAuj; cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: vue.retour()
            Accessible.role: Accessible.Button
            Accessible.name: grand.text + " " + petit.text; Accessible.description: vue.racine.t("Back to today", "Revenir à aujourd'hui", "今日に戻る")
            Accessible.onPressAction: vue.retour()
            Texte {
                id: petit
                y: 0; taille: 14; font.weight: 600; color: vue.accent
                readonly property string an: F.annee(Math.floor(vue.rang / 12), vue.loc)
                text: !vue.jourVisible ? an : F.majuscule(vue.choisi.toLocaleDateString(vue.loc, "dddd")) + (vue.choisi.getFullYear() === vue.auj.getFullYear() ? "" : " · " + an)
            }
            Texte {
                id: grand
                y: 18; width: parent.width; height: 34; verticalAlignment: Text.AlignVCenter
                taille: 27; font.weight: 700; font.letterSpacing: -.6; color: vue.encre
                fontSizeMode: Text.HorizontalFit; minimumPointSize: 12
                text: vue.jourVisible ? F.titre(vue.choisi, vue.loc) : F.majuscule(vue.loc.standaloneMonthName(vue.rang % 12, Locale.LongFormat))
            }
        }
        Rond {
            id: reglages
            x: avant.x - 34; y: avant.y; encre: vue.encre; discret: true
            nom: vue.racine.t("Date and time settings", "Régler la date et l'heure", "日付と時刻の設定")
            trace: "M5 9h7.2M17.200 9h1.800M5 15h1.800M11.800 15h7.200M12.200 9a2.500 2.500 0 1 0 5 0a2.500 2.500 0 1 0 -5 0M6.800 15a2.500 2.500 0 1 0 5 0a2.500 2.500 0 1 0 -5 0"
            onClicked: vue.racine.reglages()
        }
        Rond { id: avant; x: 257; y: 39; encre: vue.encre; nom: vue.racine.t("Previous month", "Mois précédent", "前の月"); trace: "M13.600 7.600L10.100 11.100L13.600 14.600"; onClicked: vue.aller(vue.rang - 1, true) }
        Rond { x: 293; y: 39; encre: vue.encre; nom: vue.racine.t("Next month", "Mois suivant", "次の月"); trace: "M10.400 7.600L13.900 11.100L10.400 14.600"; onClicked: vue.aller(vue.rang + 1, true) }

        Repeater {                                              // initiales des jours
            model: 7
            Texte {
                required property int index
                x: 20 + Math.round((index + .5) * grille.width / 7) - width / 2; y: 86; width: 32; horizontalAlignment: Text.AlignHCenter
                taille: 12; font.weight: 700; color: vue.encre; opacity: vue.sombre ? .45 : .7
                text: vue.loc.standaloneDayName((vue.premier + index) % 7, Locale.NarrowFormat)
            }
        }
        Item {
            id: grille
            x: 20; y: vue.hautGrille; width: 304; height: 228
        }
        Mois { id: pageA; calendrier: vue; x: grille.x; y: grille.y; width: grille.width; height: rangees * 38; rang: vue.rangDe(new Date()) }
        Mois { id: pageB; calendrier: vue; x: grille.x; y: grille.y; width: grille.width; height: rangees * 38; opacity: 0 }
        ParallelAnimation {
            id: glisse
            property Item avant
            property Item apres
            property int sens: 1
            NumberAnimation { target: glisse.avant; property: "opacity"; to: 0; duration: vue.duree(90) }
            NumberAnimation { target: glisse.avant; property: "x"; to: grille.x - glisse.sens * 32; duration: vue.duree(220); easing.type: Easing.OutCubic }
            SequentialAnimation {                              // les deux mois ne se lisent jamais l'un sur l'autre
                PropertyAction { target: glisse.apres; property: "opacity"; value: 0 }
                PauseAnimation { duration: vue.duree(60) }
                NumberAnimation { target: glisse.apres; property: "opacity"; to: 1; duration: vue.duree(160) }
            }
            NumberAnimation { target: glisse.apres; property: "x"; from: grille.x + glisse.sens * 40; to: grille.x; duration: vue.duree(240); easing.type: Easing.OutCubic }
        }
        MouseArea {                                             // une seule zone pour toutes les cases
            x: grille.x; y: grille.y; width: grille.width; height: vue.page.height
            hoverEnabled: true
            onPositionChanged: m => { const d = vue.page.jourA(m.x, m.y); vue.cleSurvol = d ? F.cle(d) : ""; }
            onExited: vue.cleSurvol = ""
            onClicked: m => { const d = vue.page.jourA(m.x, m.y); if (d) vue.choisir(d); }
        }

        Item {                                                  // événements du jour choisi
            y: vue.basGrille; width: parent.width; height: vue.hautEvenements
            clip: true; visible: height > 0
            opacity: vue.duJour.length ? 1 : 0
            Behavior on opacity { enabled: vue.anime; NumberAnimation { duration: vue.duree(160) } }
            Rectangle { x: 20; y: 12; width: 304; height: 1; color: vue.encre; opacity: .10 }
            Flickable {
                x: 20; y: 25; width: 304; height: parent.height - 25
                contentHeight: colEv.implicitHeight; interactive: contentHeight > vue.placeEv; boundsBehavior: Flickable.StopAtBounds
                clip: interactive
                Column {
                    id: colEv
                    width: parent.width; spacing: 10
                    Repeater {
                        model: vue.montres
                        Item {
                            id: ev
                            required property var modelData
                            width: colEv.width; height: Math.max(37, textes.height)
                            Rectangle { width: 4; height: parent.height; radius: 2; color: vue.teinte(ev.modelData) }
                            Column {
                                id: textes
                                x: 14; width: parent.width - x
                                Texte { width: parent.width; taille: 14.5; font.weight: 600; color: vue.encre; text: ev.modelData.titre; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight }
                                Texte { width: parent.width; taille: 13; font.weight: 500; color: vue.encre; opacity: vue.sombre ? .6 : .72; text: vue.quand(ev.modelData); elide: Text.ElideRight }
                            }
                        }
                    }
                }
            }
        }
    }
    property Mois page: pageA
}
