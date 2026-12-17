// Une source d'événements de KDE (jours fériés, agenda). À part : si KDE change cette interface, seuls les événements disparaissent.
import QtQuick
import org.kde.plasma.workspace.calendar as PlasmaCalendar

Item {
    id: s
    property string greffon
    property bool ferie: false
    property int rang                          // mois montré : année × 12 + mois
    property int premier: 1
    signal pret()
    function evenements(jour) {
        return cal.daysModel.eventsForDate(jour).map(e => ({ titre: e.title, debut: e.startDateTime, fin: e.endDateTime, entier: e.isAllDay, mineur: e.isMinor, couleur: String(e.eventColor || ""), ferie: s.ferie }));
    }
    PlasmaCalendar.EventPluginsManager { id: gestion }
    PlasmaCalendar.Calendar { id: cal; days: 7; weeks: 6; firstDayOfWeek: s.premier; displayedDate: new Date(Math.floor(s.rang / 12), s.rang % 12, 1, 12) }
    Connections {
        target: cal.daysModel
        function onAgendaUpdated() { Qt.callLater(s.pret); }
        function onModelReset() { Qt.callLater(s.pret); }
    }
    Component.onCompleted: {
        const m = gestion.model;
        for (let i = 0; i < m.rowCount(); i++) if (m.get(i, "pluginId") === greffon) gestion.enabledPlugins = [greffon];
        cal.daysModel.setPluginsManager(gestion);
    }
}
