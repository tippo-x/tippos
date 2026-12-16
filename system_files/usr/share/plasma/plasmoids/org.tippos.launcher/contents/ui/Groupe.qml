import QtQuick
import org.kde.plasma.components as PC3
import org.kde.kirigami as Kirigami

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

    PC3.Label {
        visible: !g.meilleur
        text: g.titre
        leftPadding: 12; topPadding: 8; bottomPadding: 2
        font.pointSize: Kirigami.Theme.smallFont.pointSize
        font.weight: Font.DemiBold
        opacity: .55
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
                titre: rang.model.display ?? ""
                sous: rang.model.description ?? ""
                icone: rang.model.decoration
                grand: g.meilleur
                reponse: g.reponse
                courant: g.moteur.cg === g.gid && g.moteur.ci === rang.index
                aide: !courant ? "" : (g.reponse ? "↵  " + (g.moteur.copie ? g.moteur.tr("copie") : g.moteur.tr("copier")) : "↵")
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
                icone: rangL.modelData.icone
                grand: g.meilleur
                courant: g.moteur.cg === g.gid && g.moteur.ci === rangL.index
                aide: courant ? "↵" : ""
                onMontrer: item => g.montrer(item)
                onDevient: g.moteur.actif = ll
                onPart: if (g.moteur.actif === ll) g.moteur.actif = null
                onActive: g.moteur.lancerLocal(rangL.modelData.id)
            }
        }
    }
}
