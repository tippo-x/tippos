import QtQuick
import org.kde.plasma.networkmanagement as PlasmaNM
Tuile {
    required property var centre
    PlasmaNM.EnabledConnections { id: actives }
    PlasmaNM.NetworkStatus { id: statut }
    PlasmaNM.ConnectionIcon { id: icone_co }
    PlasmaNM.Handler { id: gestion }
    readonly property bool wifi: actives.wirelessHwEnabled
    readonly property string brut: statut.activeConnections.split("\n")[0]
    readonly property string phrase: brut.includes(":") ? brut.slice(brut.indexOf(":") + 1).trim() : brut
    // « Connecté à Maison » : seul le nom du réseau compte ; pour un câble, « Connecté » suffit.
    readonly property string reseau: { const r = phrase.match(/^(?:Connected to|Connecté à) (.+)$/) || phrase.match(/^(.+?) ?に接続/); return r ? r[1] : ""; }
    readonly property bool filaire: icone_co.connectionIcon.includes("wired")
    titre: filaire ? centre.t("Ethernet", "Ethernet", "有線接続") : "Wi-Fi"
    detail: reseau === "" ? phrase : filaire ? centre.t("Connected", "Connecté", "接続済み") : reseau
    icone: {
        const i = icone_co.connectionIcon;
        if (filaire) return "ethernet";
        if (i !== "" && !i.includes("wireless")) return i.endsWith("-symbolic") ? i : i + "-symbolic";     // partage de connexion, modem…
        if (!actives.wirelessEnabled) return "wifi-non";
        const n = i.match(/-(\d+)/);
        if (n) return Number(n[1]) >= 60 ? "wifi-3" : Number(n[1]) >= 30 ? "wifi-2" : "wifi-1";
        return i.includes("weak") || i.includes("none") ? "wifi-1" : i.includes("ok") ? "wifi-2" : "wifi-3";
    }
    actif: titre === "Wi-Fi" ? actives.wirelessEnabled : true
    onBascule: titre === "Wi-Fi" ? gestion.enableWireless(!actives.wirelessEnabled) : centre.ouvrir("kcm_networkmanagement")
    onDetails: centre.ouvrir("kcm_networkmanagement")
}
