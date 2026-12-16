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
    titre: icone_co.connectionIcon.includes("wired") ? centre.t("Ethernet", "Ethernet", "有線接続") : "Wi-Fi"
    detail: brut.includes(":") ? brut.slice(brut.indexOf(":") + 1).trim() : brut
    icone: icone_co.connectionIcon || "network-wireless-symbolic"
    actif: titre === "Wi-Fi" ? actives.wirelessEnabled : true
    onBascule: titre === "Wi-Fi" ? gestion.enableWireless(!actives.wirelessEnabled) : centre.ouvrir("kcm_networkmanagement")
    onDetails: centre.ouvrir("kcm_networkmanagement")
}
