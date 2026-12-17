// Les jours d'un mois, sur 4, 5 ou 6 rangées.
import QtQuick
import QtQuick.Effects
import "Formats.js" as F

Item {
    id: page
    property var calendrier
    property int rang
    readonly property int annee: Math.floor(rang / 12)
    readonly property int mois: rang % 12
    readonly property int decalage: (new Date(annee, mois, 1, 12).getDay() - calendrier.premier + 7) % 7
    readonly property int rangees: Math.ceil((decalage + new Date(annee, mois + 1, 0, 12).getDate()) / 7)
    readonly property real colonne: width / 7
    function jourA(x, y) {
        const c = Math.floor(x / colonne), r = Math.floor(y / 38);
        return c < 0 || c > 6 || r < 0 || r >= rangees ? null : new Date(annee, mois, 1 - decalage + r * 7 + c, 12);
    }
    visible: opacity > 0

    Repeater {
        model: 42
        Item {
            id: cas
            required property int index
            readonly property date jour: new Date(page.annee, page.mois, 1 - page.decalage + index, 12)
            readonly property string cle: F.cle(jour)
            readonly property bool dedans: jour.getMonth() === page.mois
            readonly property bool auj: dedans && cle === page.calendrier.cleAuj
            readonly property bool choisi: dedans && !auj && cle === page.calendrier.cleChoisi
            readonly property var marques: dedans ? (page.calendrier.agenda[cle] || []).filter(e => !e.mineur) : []
            x: Math.round((index % 7 + .5) * page.colonne) - 19; y: Math.floor(index / 7) * 38
            width: 38; height: 38
            visible: index < page.rangees * 7
            Accessible.role: Accessible.Button
            Accessible.name: jour.toLocaleDateString(page.calendrier.loc, Locale.LongFormat)
            Accessible.onPressAction: page.calendrier.choisir(jour)

            Loader {                           // aujourd'hui : rond plein et sa lueur (une seule case la crée)
                active: cas.auj; anchors.fill: parent
                sourceComponent: Item {
                    RectangularShadow { anchors.fill: parent; radius: 19; blur: 14; offset.y: 4; color: Qt.rgba(79 / 255, 109 / 255, 1, page.calendrier.sombre ? .55 : .38); cached: true }
                    Rectangle { anchors.fill: parent; radius: 19; gradient: Gradient { GradientStop { position: 0; color: page.calendrier.sombre ? "#6a8dff" : "#5a7dfb" } GradientStop { position: 1; color: page.calendrier.sombre ? "#4f6dff" : "#3f5df0" } } }
                }
            }
            Rectangle {
                anchors.fill: parent; radius: 19; visible: opacity > 0
                color: page.calendrier.encre
                opacity: cas.choisi ? (page.calendrier.sombre ? .18 : .13) : !cas.auj && page.calendrier.cleSurvol === cas.cle && page.calendrier.rang === page.rang ? (page.calendrier.sombre ? .08 : .07) : 0
            }
            Texte {
                anchors { centerIn: parent; verticalCenterOffset: 1 }
                text: Number(cas.jour.getDate()).toLocaleString(page.calendrier.loc, "f", 0)
                taille: 15.5; colonnes: true; font.weight: cas.auj || cas.choisi ? 700 : 600
                color: cas.auj ? "#ffffff" : page.calendrier.encre
                opacity: cas.auj || cas.choisi ? 1 : !cas.dedans ? (page.calendrier.sombre ? .24 : .32) : page.calendrier.repos(cas.jour) ? (page.calendrier.sombre ? .62 : .66) : 1
            }
            Rectangle {
                visible: cas.marques.length > 0
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 4 }
                width: 4; height: 4; radius: 2
                color: cas.auj ? "#ffffff" : cas.marques.length ? page.calendrier.teinte(cas.marques[0]) : "transparent"
            }
        }
    }
}
