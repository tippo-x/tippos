import QtQuick
import org.kde.bluezqt as BluezQt
Tuile {
    required property var centre
    readonly property var gest: BluezQt.Manager
    titre: "Bluetooth"
    icone: actif ? "network-bluetooth-symbolic" : "network-bluetooth-inactive-symbolic"
    actif: gest.bluetoothOperational && !gest.bluetoothBlocked
    detail: gest.adapters.length === 0 ? centre.t("Not available", "Indisponible", "利用できません") : !actif ? centre.t("Off", "Désactivé", "オフ") : gest.connectedDevices.length > 0 ? gest.connectedDevices.map(d => d.name).join(", ") : centre.t("On", "Activé", "オン")
    onBascule: { const e = !actif; gest.bluetoothBlocked = !e; for (const a of gest.adapters) a.powered = e; }
    onDetails: centre.ouvrir("kcm_bluetooth")
}
