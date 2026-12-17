import QtQuick

// Un raccourci : survol, clavier ou clic = ses touches s'allument sur le clavier dessiné. Les touches commencent toutes à la même colonne.
Ligne {
    id: l
    property var app
    property var d
    readonly property bool actif: app.survol === d.id || app.choix === d.id
    pal: app.pal
    implicitHeight: detail !== "" ? 62 : 50
    titre: app.tr(d.titre)
    detail: d.aussi.length > 0 ? app.t("or ", "ou ", "または ") + d.aussi.map(c => c.split("+").map(k => app.nomTouche(k)).join(" + ")).join(", ") : ""
    cliquable: true
    Accessible.description: touches.Accessible.name + (detail !== "" ? ", " + detail : "")
    onClic: app.choix = app.choix === d.id ? "" : d.id
    data: [
        Rectangle { anchors { fill: parent; margins: 5 } radius: 11; color: Qt.alpha(l.app.pal.accent, .20); opacity: l.actif ? 1 : 0; z: -1; Behavior on opacity { NumberAnimation { duration: Systeme.sortie } } },
        HoverHandler { onHoveredChanged: if (hovered) l.app.survol = l.d.id; else if (l.app.survol === l.d.id) l.app.survol = "" }
    ]
    Item { width: l.app.colonneTouches; height: 28; Touches { id: touches; app: l.app; combo: l.d.touches; allume: l.actif } }
}
