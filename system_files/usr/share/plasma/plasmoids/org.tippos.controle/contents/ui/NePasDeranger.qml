import QtQuick
import org.kde.notificationmanager as Notifs
Tuile {
    id: n
    required property var centre
    Notifs.Settings { id: regl }
    compacte: true
    titre: centre.t("Do not disturb", "Ne pas déranger", "応答不可")
    icone: actif ? "notifications-disabled-symbolic" : "notifications-symbolic"
    actif: { const d = regl.notificationsInhibitedUntil; return !isNaN(d.getTime()) && d.getTime() > Date.now(); }
    onBascule: { if (actif) regl.notificationsInhibitedUntil = undefined; else { const d = new Date(); d.setFullYear(d.getFullYear() + 1); regl.notificationsInhibitedUntil = d; } regl.save(); }
}
