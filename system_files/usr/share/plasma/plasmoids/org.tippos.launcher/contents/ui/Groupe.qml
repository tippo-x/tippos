import QtQuick
import "Textes.js" as Textes

// Un groupe de résultats : un titre discret puis ses lignes.
// « source » : modèle d'un runner KDE ; « tableau » : lignes locales (actions, web).
// « meilleur » : n'affiche que la première ligne, en grand, sans titre.
Column {
    id: g
    required property var moteur
    property int gid: 0
    property var source: null
    property var tableau: []
    property bool local: false
    property string titre
    property int cap: 5
    property bool meilleur: false
    property bool sauter: false          // la première ligne est déjà montrée en grand
    property bool reponse: false
    signal montrer(var item)

    readonly property int n: local ? tableau.length : (source ? Math.min(source.count, cap) : 0)
    readonly property int visibles: meilleur ? Math.min(n, 1) : Math.max(0, n - (sauter ? 1 : 0))
    visible: visibles > 0
    width: parent ? parent.width : 0
    spacing: 2

    Texte {
        visible: !g.meilleur
        text: g.titre
        leftPadding: 12; topPadding: 16; bottomPadding: 6
        px: 14; font.weight: 650; second: true
    }
    // Lignes d'un runner
    Repeater {
        model: g.local ? null : g.source
        delegate: Loader {
            id: rang
            required property int index
            required property var model
            visible: active      // une ligne sautée ne doit pas laisser de trou
            active: g.meilleur ? index === 0 : (index >= (g.sauter ? 1 : 0) && index < g.cap)
            width: g.width
            sourceComponent: Ligne {
                id: l
                titre: g.gid === 0 ? Textes.nom(rang.model.favoriteId, rang.model.display ?? "", Qt.locale().name) : (rang.model.display ?? "")
                sous: g.moteur.racine.estEspace(rang.model.description) ? g.moteur.tr("espace") : (rang.model.description ?? "")
                glyphe: typeof rang.model.decoration === "string" && rang.model.decoration.endsWith("-symbolic") ? rang.model.decoration : ""      // une icône nue reçoit la même pastille que les nôtres
                icone: g.moteur.racine.iconeDe(rang.model.description, rang.model.decoration)
                grand: g.meilleur
                reponse: g.reponse
                courant: g.moteur.cg === g.gid && g.moteur.ci === rang.index
                aide: g.moteur.tr(!g.reponse ? "ouvrir" : g.moteur.copie ? "copie" : "copier")
                onMontrer: item => g.montrer(item)
                onDevient: g.moteur.actif = l
                onPart: if (g.moteur.actif === l) g.moteur.actif = null
                onActive: {
                    if (g.reponse) g.moteur.copier(titre);
                    else { g.source.trigger(rang.index, "", null); g.moteur.fermer(); }
                }
            }
        }
    }
    // Lignes locales
    Repeater {
        model: g.local ? g.tableau : null
        delegate: Loader {
            id: rangL
            required property int index
            required property var modelData
            visible: active
            active: g.meilleur ? index === 0 : index >= (g.sauter ? 1 : 0)
            width: g.width
            sourceComponent: Ligne {
                id: ll
                titre: rangL.modelData.titre
                sous: rangL.modelData.sous ?? ""
                glyphe: rangL.modelData.icone
                grand: g.meilleur
                courant: g.moteur.cg === g.gid && g.moteur.ci === rangL.index
                onMontrer: item => g.montrer(item)
                onDevient: g.moteur.actif = ll
                onPart: if (g.moteur.actif === ll) g.moteur.actif = null
                onActive: g.moteur.lancerLocal(rangL.modelData.id)
            }
        }
    }
}
