pragma Singleton
import QtQuick

// Ce que partagent les trois écrans hors du bureau : verrouillage, connexion, quitter.
QtObject {
    readonly property string police: Qt.application.font.family
    // 1 = taille normale ; suit la taille de texte choisie dans les réglages
    readonly property real u: Math.max(0.8, Math.min(1.6, (Qt.application.font.pointSize > 0 ? Qt.application.font.pointSize : 10) / 10))
    // Fond d'écran clair : il faut l'assombrir davantage pour que le texte blanc reste lisible
    readonly property bool clair: Application.styleHints.colorScheme === Qt.ColorScheme.Light
    property int place: 0                       // augmente quand un élément change de place : le verre relit ce qu'il a derrière lui
    readonly property string langue: Qt.locale().name.slice(0, 2)

    // Textes TippOS ; « autre » (la phrase traduite par KDE) sert aux langues que TippOS n'écrit pas lui-même
    function t(en: string, fr: string, ja: string, autre: string): string {
        return langue === "fr" ? fr : langue === "ja" ? ja : langue === "en" || !autre ? en : sansRaccourci(autre);
    }
    // « Slee&p » ou « スリープ(&P) » : sans la lettre de raccourci
    function sansRaccourci(s: string): string {
        return s.replace(/\s*\(&.\)/, "").replace(/&/g, "");
    }
    function heure(d: date): string {
        const l = Qt.locale();
        return d.toLocaleTimeString(l, Locale.ShortFormat).replace(l.amText, "").replace(l.pmText, "").replace(/^([^\d]*\d+\D\d+)\D\d+/, "$1").trim();
    }
    // Le jour et le mois, dans l'ordre de la langue, sans l'année
    function jour(d: date): string {
        const l = Qt.locale();
        const f = l.dateFormat(Locale.LongFormat).replace(/,?\s*('de'|'del')?\s*y+\s*('г'\.?|'m'\.|년|年)?\s*/, "").replace(/^[\s.,]+|[\s,]+$/g, "");
        return d.toLocaleDateString(l, f);
    }
}
