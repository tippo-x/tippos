// TippOS : « Ranger les fenêtres » (Win+Z). Un panneau de verre propose 6 dispositions ; la fenêtre active va dans la zone choisie
// (animation douce), puis les autres zones proposent les fenêtres restantes. Échap s'arrête là.
import QtQuick
import QtQuick.Window as QW
import org.kde.kwin

Item {
    id: racine

    // ---- langue : t("anglais", "français", "日本語")
    function t(en, fr, ja) {
        var l = Qt.locale().name;
        return l.indexOf("ja") === 0 ? ja : (l.indexOf("fr") === 0 ? fr : en);
    }

    // ---- état
    property string mode: "off"            // off | choix | remplir
    property var sortie: null              // écran concerné
    property var voileObj: null
    onModeChanged: {
        if (mode !== "off" && !voileObj) voileObj = voileComp.createObject(null);
        else if (mode === "off" && voileObj) { voileObj.destroy(30); voileObj = null; }
        racine.dire("tippos_ranger: mode=" + mode + " voile=" + (voileObj ? voileObj.visible : "aucun"));
    }
    property rect zone: Qt.rect(0, 0, 1, 1) // zone de travail réelle (sans barre ni Dock)
    property var cible: null               // fenêtre à placer en premier
    property var dispo: null               // disposition choisie
    property var zonesFaites: []
    property var restantes: []             // fenêtres pas encore rangées
    property int courant: 0                // zone / carte au clavier
    readonly property bool clair: Qt.styleHints.colorScheme === Qt.Light
    // Muet : le journal du système n'a pas à contenir le titre des fenêtres. Le test l'allume ([Script-tippos_ranger] bavard=true)
    function dire(t) { if (KWin.readConfig("bavard", false)) console.info(t); }
    readonly property color verre: clair ? "#f2f4f4f8" : "#f21c1e24"
    readonly property color encre: clair ? "#1b1d22" : "#f2f3f6"
    readonly property color doux: clair ? "#8a8d96" : "#9a9ea8"
    readonly property color accent: "#4f7cff"
    readonly property string police: Qt.application.font.family
    readonly property int espace: 8        // vide entre deux fenêtres

    // ---- dispositions : [x, y, largeur, hauteur] entre 0 et 1
    function dispositions(z) {
        var r = z.width / z.height;
        if (r > 2.2)   // très large
            return [[[0,0,.5,1],[.5,0,.5,1]], [[0,0,.25,1],[.25,0,.5,1],[.75,0,.25,1]], [[0,0,2/3,1],[2/3,0,1/3,1]],
                    [[0,0,1/3,1],[1/3,0,1/3,1],[2/3,0,1/3,1]], [[0,0,.25,1],[.25,0,.25,1],[.5,0,.25,1],[.75,0,.25,1]], [[.25,0,.5,1]]];
        if (r < 0.9)   // vertical
            return [[[0,0,1,.5],[0,.5,1,.5]], [[0,0,1,2/3],[0,2/3,1,1/3]], [[0,0,1,1/3],[0,1/3,1,2/3]],
                    [[0,0,1,1/3],[0,1/3,1,1/3],[0,2/3,1,1/3]], [[0,0,.5,.5],[.5,0,.5,.5],[0,.5,.5,.5],[.5,.5,.5,.5]], [[.06,.12,.88,.76]]];
        return [[[0,0,.5,1],[.5,0,.5,1]], [[0,0,2/3,1],[2/3,0,1/3,1]], [[0,0,1/3,1],[1/3,0,2/3,1]],
                [[0,0,1/3,1],[1/3,0,1/3,1],[2/3,0,1/3,1]], [[0,0,.5,.5],[.5,0,.5,.5],[0,.5,.5,.5],[.5,.5,.5,.5]], [[.1,.08,.8,.84]]];
    }
    function rectZone(r, a) {
        var g = espace / 2;
        var x0 = Math.round(a.x + r[0] * a.width), y0 = Math.round(a.y + r[1] * a.height);
        var x1 = Math.round(a.x + (r[0] + r[2]) * a.width), y1 = Math.round(a.y + (r[1] + r[3]) * a.height);
        return Qt.rect(x0 + g, y0 + g, x1 - x0 - 2 * g, y1 - y0 - 2 * g);
    }
    property var toutes: []                // les 6 dispositions de l'écran courant
    // liste à plat des zones du panneau : [{d: n° de disposition, z: n° de zone}]
    function plat() {
        var l = [];
        for (var d = 0; d < toutes.length; d++) for (var z = 0; z < toutes[d].length; z++) l.push({ d: d, z: z });
        return l;
    }

    // ---- fenêtres
    function eligible(w) {
        if (!w || w.deleted) return false;
        if (w.internal || w.specialWindow || !w.normalWindow || w.skipTaskbar || w.minimized) return false;
        if (w.fullScreen || !w.resizeable || !w.moveable) return false;
        return w.onAllDesktops || !w.desktops || w.desktops.length === 0 || w.desktops.indexOf(Workspace.currentDesktop) >= 0;
    }
    function fenetresRangeables() {   // la plus récente d'abord
        var o = Workspace.stackingOrder, l = [];
        for (var i = o.length - 1; i >= 0; i--) if (eligible(o[i])) l.push(o[i]);
        return l;
    }

    // ---- ouverture / fermeture
    function ouvrir() {
        if (mode !== "off") { fermer(); return; }
        var l = fenetresRangeables();
        if (l.length === 0) return;
        var a = Workspace.activeWindow;
        cible = eligible(a) ? a : l[0];
        sortie = cible.output || Workspace.activeScreen;
        zone = Workspace.clientArea(Workspace.MaximizeArea, sortie, Workspace.currentDesktop);
        toutes = dispositions(zone);
        dispo = null; zonesFaites = []; courant = 0;
        restantes = l.filter(function (w) { return w !== cible; });
        mode = "choix";
    }
    function fermer() {
        var w = cible;
        mode = "off"; dispo = null;
        if (w && !w.deleted) Workspace.activeWindow = w;
    }

    // ---- placement animé
    property var travaux: []
    function placer(w, r) {
        if (!w || w.deleted || !eligible(w)) return false;
        if (w.tile) w.tile = null;
        if (w.maximizable !== false) w.setMaximize(false, false);
        var fin = Qt.rect(r.x, r.y, r.width, r.height);
        racine.dire("tippos_ranger: place '" + w.caption + "' -> " + Math.round(r.x) + "," + Math.round(r.y) + " " + Math.round(r.width) + "x" + Math.round(r.height));
        var duree = dureeAnim;
        var dep = w.frameGeometry;
        travaux = travaux.filter(function (j) { return j.w !== w; });
        if (duree === 0) { finir(w, fin); return true; }
        travaux.push({ w: w, de: Qt.rect(dep.x, dep.y, dep.width, dep.height), a: fin, t0: Date.now(), duree: duree });
        horloge.start();
        return true;
    }
    Loader { id: dureeL; source: "Duree.qml" }
    readonly property int dureeAnim: dureeL.item ? dureeL.item.longue : 200
    readonly property bool reduit: dureeAnim === 0
    function dans(g, a) {   // ramène une géométrie dans la zone de travail : jamais hors de l'écran
        var w = Math.min(g.width, a.width), h = Math.min(g.height, a.height);
        var x = Math.max(a.x, Math.min(g.x, a.x + a.width - w)), y = Math.max(a.y, Math.min(g.y, a.y + a.height - h));
        return Qt.rect(x, y, w, h);
    }
    function finir(w, c) {
        w.frameGeometry = c;
        verif.w = w; verif.restart();
    }
    Timer {
        id: verif
        property var w: null
        interval: 250
        onTriggered: {
            if (!w || w.deleted) return;
            var s = Workspace.screenAt(Qt.point(w.frameGeometry.x + 10, w.frameGeometry.y + 10)) || Workspace.activeScreen;
            var a = Workspace.clientArea(Workspace.MaximizeArea, s, Workspace.currentDesktop);
            var g = w.frameGeometry, c = dans(g, a);
            if (c.x !== g.x || c.y !== g.y || c.width !== g.width || c.height !== g.height) w.frameGeometry = c;
            racine.dire("tippos_ranger: geometrie '" + w.caption + "' " + Math.round(w.frameGeometry.x) + "," + Math.round(w.frameGeometry.y) + " " + Math.round(w.frameGeometry.width) + "x" + Math.round(w.frameGeometry.height));
        }
    }
    Timer {
        id: horloge
        interval: 16; repeat: true
        onTriggered: {
            var now = Date.now(), restes = [];
            for (var i = 0; i < travaux.length; i++) {
                var j = travaux[i];
                if (!j.w || j.w.deleted) continue;
                var p = Math.min(1, (now - j.t0) / j.duree), e = 1 - Math.pow(1 - p, 3);
                if (p >= 1) { finir(j.w, j.a); continue; }
                j.w.frameGeometry = Qt.rect(Math.round(j.de.x + (j.a.x - j.de.x) * e), Math.round(j.de.y + (j.a.y - j.de.y) * e),
                                            Math.round(j.de.width + (j.a.width - j.de.width) * e), Math.round(j.de.height + (j.a.height - j.de.height) * e));
                restes.push(j);
            }
            travaux = restes;
            if (restes.length === 0) stop();
        }
    }

    // ---- actions
    function choisir(d, z) {   // une zone du panneau
        dispo = toutes[d];
        var zs = dispo.map(function (r) { return rectZone(r, zone); });
        zonesFaites = dispo.map(function () { return false; });
        zonesFaites[z] = true;
        placer(cible, zs[z]);
        var rest = restantes.length;
        if (dispo.length < 2 || rest === 0) { fermer(); return; }
        mode = "remplir";
        courant = 0;
        while (courant < zonesFaites.length && zonesFaites[courant]) courant++;
    }
    function remplir(z, w) {   // une fenêtre restante dans une zone libre
        if (!dispo || zonesFaites[z]) return;
        placer(w, rectZone(dispo[z], zone));
        var f = zonesFaites.slice(); f[z] = true; zonesFaites = f;
        restantes = restantes.filter(function (x) { return x !== w; });
        var libre = -1;
        for (var k = 1; k <= f.length; k++) { var n = (z + k) % f.length; if (!f[n]) { libre = n; break; } }
        if (libre < 0 || restantes.length === 0) { fermer(); return; }
        courant = libre;
    }
    // clavier : flèches, chiffres, Entrée, Échap
    function touche(nom) {
        if (mode === "off") return;
        if (nom === "Echap") { fermer(); return; }
        if (mode === "choix") {
            var p = plat();
            if (nom === "Entree") { var c = p[Math.min(courant, p.length - 1)]; choisir(c.d, c.z); return; }
            if (nom === "Droite" || nom === "Bas") courant = Math.min(p.length - 1, courant + 1);
            else if (nom === "Gauche" || nom === "Haut") courant = Math.max(0, courant - 1);
            else if (nom.length === 1) {
                var n = parseInt(nom) - 1;
                if (n >= 0 && n < toutes.length) for (var i = 0; i < p.length; i++) if (p[i].d === n) { courant = i; break; }
            }
        } else {
            var libres = [];
            for (var i2 = 0; i2 < zonesFaites.length; i2++) if (!zonesFaites[i2]) libres.push(i2);
            var pos = libres.indexOf(courant);
            if (nom === "Entree") { remplir(courant, restantes[0]); return; }
            if (nom === "Droite" || nom === "Bas") courant = libres[(pos + 1) % libres.length];
            else if (nom === "Gauche" || nom === "Haut") courant = libres[(pos + libres.length - 1) % libres.length];
            else if (nom.length === 1) { var m = parseInt(nom) - 1; if (m >= 0 && m < restantes.length) remplir(courant, restantes[m]); }
        }
    }

    ShortcutHandler {
        name: "TipposRanger"
        text: t("Arrange windows", "Ranger les fenêtres", "ウィンドウを整える")
        sequence: "Meta+Z"
        onActivated: racine.ouvrir()
    }
    // Les touches ne sont prises que pendant que le panneau est ouvert.
    Loader {
        active: racine.mode !== "off"
        sourceComponent: Item {
            ShortcutHandler { name: "Ranger-Echap"; text: "Ranger : Échap"; sequence: "Escape"; onActivated: racine.touche("Echap") }
            ShortcutHandler { name: "Ranger-Entree"; text: "Ranger : Entrée"; sequence: "Return"; onActivated: racine.touche("Entree") }
            ShortcutHandler { name: "Ranger-Droite"; text: "Ranger : droite"; sequence: "Right"; onActivated: racine.touche("Droite") }
            ShortcutHandler { name: "Ranger-Gauche"; text: "Ranger : gauche"; sequence: "Left"; onActivated: racine.touche("Gauche") }
            ShortcutHandler { name: "Ranger-Haut"; text: "Ranger : haut"; sequence: "Up"; onActivated: racine.touche("Haut") }
            ShortcutHandler { name: "Ranger-Bas"; text: "Ranger : bas"; sequence: "Down"; onActivated: racine.touche("Bas") }
            Repeater {
                model: 9
                delegate: Item {
                    ShortcutHandler { name: "Ranger-" + (index + 1); text: "Ranger : " + (index + 1); sequence: "" + (index + 1); onActivated: racine.touche("" + (index + 1)) }
                }
            }
        }
    }

    // ---- affichage : une fenêtre transparente sur tout l'écran concerné
    Component {
    id: voileComp
    QW.Window {
        id: voile
        visible: true
        flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.Tool
        color: "transparent"
        x: racine.sortie ? racine.sortie.geometry.x : 0
        y: racine.sortie ? racine.sortie.geometry.y : 0
        width: racine.sortie ? racine.sortie.geometry.width : 1
        height: racine.sortie ? racine.sortie.geometry.height : 1
        // origine de la zone de travail dans la fenêtre
        onVisibleChanged: racine.dire("tippos_ranger: voile visible=" + visible + " " + x + "," + y + " " + width + "x" + height)
        onActiveChanged: racine.dire("tippos_ranger: voile active=" + active)
        readonly property real ox: racine.zone.x - x
        readonly property real oy: racine.zone.y - y

        Item {
            anchors.fill: parent
            focus: true
            Keys.onPressed: function (e) {
                var n = { [Qt.Key_Escape]: "Echap", [Qt.Key_Return]: "Entree", [Qt.Key_Enter]: "Entree", [Qt.Key_Right]: "Droite",
                          [Qt.Key_Left]: "Gauche", [Qt.Key_Up]: "Haut", [Qt.Key_Down]: "Bas" }[e.key];
                if (!n && e.key >= Qt.Key_1 && e.key <= Qt.Key_9) n = "" + (e.key - Qt.Key_0);
                if (n) { racine.touche(n); e.accepted = true; }
            }
            Rectangle { anchors.fill: parent; color: "black"; opacity: racine.mode === "choix" ? 0.18 : 0.10; Behavior on opacity { NumberAnimation { duration: racine.reduit ? 0 : 160 } } }
            MouseArea { anchors.fill: parent; onClicked: racine.fermer() }

            // -- le panneau des 6 dispositions
            Rectangle {
                id: panneau
                visible: racine.mode === "choix"
                readonly property int colonnes: racine.zone.width >= 1100 ? 6 : 3
                readonly property int carteL: 138
                readonly property int carteH: 92
                width: colonnes * carteL + (colonnes + 1) * 12
                height: 56 + Math.ceil(6 / colonnes) * (carteH + 28) + 18
                x: voile.ox + (racine.zone.width - width) / 2
                y: voile.oy + 14
                radius: 22
                color: racine.verre
                border.width: 1; border.color: racine.clair ? "#22000000" : "#26ffffff"
                MouseArea { anchors.fill: parent }   // ne pas fermer en cliquant sur le panneau
                Text {
                    x: 20; y: 16
                    text: racine.t("Arrange windows", "Ranger les fenêtres", "ウィンドウを整える")
                    color: racine.encre; font.family: racine.police; font.pixelSize: 15; font.weight: Font.DemiBold
                }
                Text {
                    anchors.right: parent.right; anchors.rightMargin: 20; y: 18
                    text: racine.t("Pick a spot  ·  arrows, 1-6, Enter, Esc", "Choisis une place  ·  flèches, 1-6, Entrée, Échap", "場所を選ぶ  ·  矢印・1〜6・Enter・Esc")
                    color: racine.doux; font.family: racine.police; font.pixelSize: 12
                }
                Repeater {
                    model: racine.toutes.length
                    delegate: Item {
                        id: carte
                        readonly property int d: index
                        x: 12 + (index % panneau.colonnes) * (panneau.carteL + 12)
                        y: 52 + Math.floor(index / panneau.colonnes) * (panneau.carteH + 28)
                        width: panneau.carteL; height: panneau.carteH + 22
                        Rectangle {
                            id: mini
                            width: parent.width; height: panneau.carteH
                            radius: 10; clip: true
                            color: racine.clair ? "#14000000" : "#1affffff"
                            Repeater {
                                model: racine.toutes[carte.d]
                                delegate: Rectangle {
                                    readonly property var r: modelData
                                    readonly property int flatIndex: { var p = racine.plat(), n = 0; for (var i = 0; i < p.length; i++) if (p[i].d === carte.d && p[i].z === index) n = i; return n; }
                                    readonly property bool actif: racine.courant === flatIndex
                                    x: r[0] * mini.width + 3; y: r[1] * mini.height + 3
                                    width: r[2] * mini.width - 6; height: r[3] * mini.height - 6
                                    radius: 6
                                    color: actif ? racine.accent : (racine.clair ? "#33000000" : "#40ffffff")
                                    Behavior on color { ColorAnimation { duration: 90 } }
                                    MouseArea {
                                        anchors.fill: parent; hoverEnabled: true
                                        onEntered: racine.courant = parent.flatIndex
                                        onClicked: racine.choisir(carte.d, index)
                                    }
                                }
                            }
                        }
                        Text {
                            y: panneau.carteH + 4; width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: "" + (index + 1)
                            color: racine.doux; font.family: racine.police; font.pixelSize: 12
                        }
                    }
                }
            }

            // -- les zones à remplir
            Repeater {
                model: racine.mode === "remplir" ? racine.dispo.length : 0
                delegate: Rectangle {
                    id: lieu
                    readonly property int nz: index
                    readonly property rect g: racine.rectZone(racine.dispo[nz], racine.zone)
                    readonly property bool faite: racine.zonesFaites[nz]
                    readonly property int pas: 50
                    x: g.x - voile.x; y: g.y - voile.y; width: g.width; height: g.height
                    radius: 16
                    color: faite ? "#264f7cff" : racine.verre
                    border.width: racine.courant === nz && !faite ? 2 : 1
                    border.color: faite || racine.courant === nz ? racine.accent : (racine.clair ? "#22000000" : "#26ffffff")
                    Text {
                        visible: lieu.faite; anchors.centerIn: parent
                        text: "✓"; color: racine.accent; font.pixelSize: 34; font.family: racine.police
                    }
                    Column {
                        visible: !lieu.faite
                        anchors.fill: parent; anchors.margins: 10; spacing: 6; clip: true
                        Repeater {
                            model: lieu.faite ? 0 : Math.min(racine.restantes.length, Math.max(1, Math.floor((lieu.height - 20) / (lieu.pas + 6))))
                            delegate: Rectangle {
                                readonly property var w: racine.restantes[index]
                                width: parent.width; height: lieu.pas; radius: 11
                                color: ma.containsMouse || (racine.courant === lieu.nz && index === 0) ? "#334f7cff" : (racine.clair ? "#12000000" : "#14ffffff")
                                Loader {
                                    id: ico
                                    x: 10; anchors.verticalCenter: parent.verticalCenter; width: 28; height: 28
                                    source: "Icone.qml"
                                    onLoaded: item.fenetre = Qt.binding(function () { return w; })
                                }
                                Text {
                                    x: 48; width: parent.width - 86; anchors.verticalCenter: parent.verticalCenter
                                    text: w ? w.caption : ""; elide: Text.ElideRight
                                    color: racine.encre; font.family: racine.police; font.pixelSize: 13
                                }
                                Text {
                                    anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter
                                    text: index < 9 ? "" + (index + 1) : ""; color: racine.doux; font.family: racine.police; font.pixelSize: 12
                                }
                                MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onEntered: racine.courant = lieu.nz; onClicked: racine.remplir(lieu.nz, w) }
                            }
                        }
                    }
                }
            }
            Text {
                visible: racine.mode === "remplir"
                x: voile.ox + (racine.zone.width - width) / 2; y: voile.oy + racine.zone.height - 34
                text: racine.t("Pick a window for each spot  ·  Esc to stop", "Choisis une fenêtre pour chaque zone  ·  Échap pour finir", "各エリアに入れるウィンドウを選ぶ  ·  Escで終了")
                color: racine.encre; font.family: racine.police; font.pixelSize: 13
                style: Text.Outline; styleColor: racine.clair ? "#80ffffff" : "#80000000"
            }
        }
    }
    }
}
