import QtQuick
import org.kde.plasma.private.kicker as Kicker
import "Textes.js" as Textes
import "Actions.js" as Actions

// Tout ce qu'on tape dans le menu : applis, réponses (calcul, unités, monnaies, heure), réglages, fichiers,
// actions du système et recherche web. Les réponses viennent des runners de KDE ; rien n'est calculé ici.
// Groupes : 0 applis, 1 réponse, 2 réglages, 3 fichiers, 4 actions, 5 web.
Item {
    id: res
    required property var racine
    property string texte: ""
    signal fermer()
    function tr(cle) { return Textes.t(cle, Qt.locale().name); }

    readonly property string saisie: texte.trim()

    // --- Runners : un modèle par groupe, chacun interrogé en parallèle et sans bloquer l'interface
    Kicker.RunnerModel { id: mApps; appletInterface: res.racine; favoritesModel: res.racine.favoris; mergeResults: true; runners: ["krunner_services"]; query: res.saisie }
    Kicker.RunnerModel { id: mRep; appletInterface: res.racine; mergeResults: true; runners: ["calculator", "unitconverter", "org.kde.datetime"]; query: Actions.requeteReponse(res.saisie) }
    Kicker.RunnerModel { id: mReg; appletInterface: res.racine; mergeResults: true; runners: ["krunner_systemsettings"]; query: res.saisie }
    Kicker.RunnerModel { id: mFic; appletInterface: res.racine; mergeResults: true; runners: ["baloosearch", "plasma-runner-baloosearch", "krunner_recentdocuments", "locations"]; query: res.saisie.length > 1 ? res.saisie : "" }
    readonly property var sApps: mApps.count > 0 ? mApps.modelForRow(0) : null
    readonly property var sRep: mRep.count > 0 ? mRep.modelForRow(0) : null
    readonly property var sReg: mReg.count > 0 ? mReg.modelForRow(0) : null
    readonly property var sFic: mFic.count > 0 ? mFic.modelForRow(0) : null
    readonly property var actions: Actions.chercher(texte, Qt.locale().name)
    readonly property var webLigne: [{ id: "web", titre: tr("web").replace("%1", saisie), icone: "globe" }]
    readonly property var caps: [6, 3, 4, 5, 4, 1]

    function compte(g) {
        const s = [sApps, sRep, sReg, sFic][g];
        if (g === 4) return actions.length;
        if (g === 5) return saisie.length > 0 ? 1 : 0;
        return s ? Math.min(s.count, caps[g]) : 0;
    }
    readonly property bool enCours: (mApps.querying || mRep.querying || mReg.querying || mFic.querying) && !patient
    property bool patient: false     // au bout de 0,7 s, la recherche web peut devenir le choix par défaut
    onTexteChanged: { patient = false; copie = false; delai.restart(); aBouge = false; }
    Timer { id: delai; interval: 700; onTriggered: res.patient = true }

    function simple(t) { return String(t ?? "").toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, ""); }
    function nomContient(s) { return s && s.count > 0 ? simple(s.data(s.index(0, 0), Qt.DisplayRole)).split(/[\s,'’-]+/).some(m => m.startsWith(simple(saisie))) : false; }
    // Meilleur résultat : réponse, action évidente, appli, autre action, réglage, fichier ; le web en dernier recours.
    readonly property int meilleur: {
        if (saisie.length === 0) return -1;
        if (compte(1) > 0) return 1;
        if (compte(4) > 0 && actions[0].score >= 2) return 4;
        if (compte(0) > 0 && compte(2) > 0 && !nomContient(sApps) && nomContient(sReg)) return 2;      // « son » : le réglage du son, pas une appli qui en parle dans sa description
        if (compte(0) > 0) return 0;
        if (compte(4) > 0) return 4;
        if (compte(2) > 0) return 2;
        if (compte(3) > 0) return 3;
        return enCours ? -1 : 5;
    }
    readonly property int totalHorsWeb: compte(0) + compte(1) + compte(2) + compte(3) + compte(4)

    // --- Sélection au clavier
    property int cg: -1
    property int ci: 0
    property bool aBouge: false
    property var actif: null
    property bool copie: false
    readonly property var sequence: {
        const s = [];
        if (meilleur >= 0) s.push([meilleur, 0]);
        for (let g = 0; g < 6; g++)
            for (let i = (g === meilleur ? 1 : 0); i < compte(g); i++) s.push([g, i]);
        return s;
    }
    function position() { for (let k = 0; k < sequence.length; k++) if (sequence[k][0] === cg && sequence[k][1] === ci) return k; return -1; }
    onSequenceChanged: if (!aBouge || position() < 0) { cg = meilleur; ci = 0; aBouge = false; }
    function aller(k) {
        if (sequence.length === 0) return;
        k = Math.max(0, Math.min(sequence.length - 1, k));
        cg = sequence[k][0]; ci = sequence[k][1]; aBouge = true;
    }
    function suivant() { aller(position() + 1); }
    function precedent() { aller(position() - 1); }
    function groupe(sens) {
        const n = sequence.length, p = position();
        if (n === 0) return;
        let k = p < 0 ? 0 : p;
        for (let pas = 0; pas < n; pas++) {
            k = (k + sens + n) % n;
            // premier élément du groupe suivant ; en reculant, premier élément du groupe précédent
            if (sens > 0 && sequence[k][0] !== cg) { aller(k); return; }
            if (sens < 0 && sequence[k][0] !== cg) {
                const g = sequence[k][0];
                while (k > 0 && sequence[k - 1][0] === g) k--;
                aller(k); return;
            }
        }
    }
    function groupeSuivant() { groupe(1); }
    function groupePrecedent() { groupe(-1); }
    function valider() { if (actif) actif.active(); }

    // --- Actions
    TextEdit { id: presse; visible: false }
    function copier(s) { presse.text = s; presse.selectAll(); presse.copy(); copie = true; apresCopie.restart(); }
    Timer { id: apresCopie; interval: 550; onTriggered: res.fermer() }
    property string pending: ""
    Timer { id: retard; interval: 300; onTriggered: res.racine.systeme.lancer(res.pending) }
    function plusTard(cmd) { pending = cmd; fermer(); retard.restart(); }
    function lancerLocal(id) {
        const s = racine.session;
        switch (id) {
        case "web": Qt.openUrlExternally("https://www.google.com/search?q=" + encodeURIComponent(saisie)); fermer(); break;
        case "eteindre": s.requestShutdown(); fermer(); break;     // le dialogue de Plasma demande confirmation
        case "redemarrer": s.requestReboot(); fermer(); break;
        case "veille": fermer(); s.suspend(); break;
        case "verrouiller": fermer(); s.lock(); break;
        case "deconnexion": s.requestLogout(); fermer(); break;
        case "capture": plusTard("spectacle -r"); break;
        case "sombre": plusTard("/usr/libexec/tippos/apparence sombre"); break;
        case "clair": plusTard("/usr/libexec/tippos/apparence clair"); break;
        case "versions": plusTard("tippos-versions"); break;
        case "pin": plusTard("tippos-bienvenue --connexion"); break;
        }
    }

    // --- Affichage
    function defiler(item) {
        const y = item.mapToItem(contenu, 0, 0).y;
        if (y < 64) defile.contentY = 0;
        else if (y < defile.contentY) defile.contentY = y - 8;
        else if (y + item.height > defile.contentY + defile.height) defile.contentY = Math.min(y + item.height - defile.height + 8, Math.max(0, defile.contentHeight - defile.height));
    }
    function sourceDe(g) { return [sApps, sRep, sReg, sFic, null, null][g] ?? null; }
    function tableauDe(g) { return g === 4 ? actions : (g === 5 ? webLigne : []); }
    readonly property var titres: [tr("grpApps"), tr("grpReponse"), tr("grpReglages"), tr("grpFichiers"), tr("grpActions"), tr("grpWeb")]

    Flickable {
        id: defile
        anchors.fill: parent
        contentWidth: width; contentHeight: contenu.height + 12
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        onHeightChanged: contentY = Math.min(contentY, Math.max(0, contentHeight - height))
        Column {
            id: contenu
            width: defile.width
            spacing: 2
            Groupe { moteur: res; meilleur: true; gid: res.meilleur; source: res.sourceDe(res.meilleur); local: res.meilleur >= 4; tableau: res.tableauDe(res.meilleur); reponse: res.meilleur === 1; onMontrer: item => res.defiler(item) }
            Groupe { moteur: res; gid: 0; titre: res.titres[0]; source: res.sApps; cap: res.caps[0]; sauter: res.meilleur === 0; onMontrer: item => res.defiler(item) }
            Groupe { moteur: res; gid: 1; titre: res.titres[1]; source: res.sRep; cap: res.caps[1]; sauter: res.meilleur === 1; reponse: true; onMontrer: item => res.defiler(item) }
            Groupe { moteur: res; gid: 2; titre: res.titres[2]; source: res.sReg; cap: res.caps[2]; sauter: res.meilleur === 2; onMontrer: item => res.defiler(item) }
            Groupe { moteur: res; gid: 3; titre: res.titres[3]; source: res.sFic; cap: res.caps[3]; sauter: res.meilleur === 3; onMontrer: item => res.defiler(item) }
            Groupe { moteur: res; gid: 4; titre: res.titres[4]; local: true; tableau: res.actions; sauter: res.meilleur === 4; onMontrer: item => res.defiler(item) }
            Loader { width: contenu.width; active: visible; visible: res.saisie.length > 0 && res.totalHorsWeb === 0 && !res.enCours; sourceComponent: vide }
            Groupe { moteur: res; gid: 5; titre: res.titres[5]; local: true; tableau: res.webLigne; sauter: res.meilleur === 5; onMontrer: item => res.defiler(item) }
        }
    }
    Defilement { vue: defile }
    Component {
        id: vide
        Column {
            topPadding: 36; bottomPadding: 28; spacing: 14
            Icone { nom: "loupe"; taille: 40; opacity: .35; anchors.horizontalCenter: parent.horizontalCenter }
            Texte {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(parent.width - 48, 420)
                text: res.tr("rien").replace("%1", res.saisie)
                px: 15; second: true; lineHeight: 1.2
                wrapMode: Text.Wrap; horizontalAlignment: Text.AlignHCenter
            }
        }
    }
}
