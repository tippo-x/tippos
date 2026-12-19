import QtQuick
import org.kde.plasma.plasma5support as P5Support
// Tuile branchée sur /usr/libexec/tippos/bascule. Son état est relu à chaque ouverture du panneau ; absente si le PC ne sait pas le faire.
Tuile {
    id: a
    required property var centre
    required property string nom
    property bool montrer: false
    readonly property string outil: "/usr/libexec/tippos/bascule " + nom + " "
    compacte: true
    onDetails: if (nom === "perf") centre.page = "perf"
    onBascule: { const v = actif; actif = !v; c.connectSource(outil + (v ? "non" : "oui")); }
    function lire() { c.connectSource(outil + "etat"); }
    Component.onCompleted: lire()
    Connections { target: a.centre; function onExpandedChanged() { if (a.centre.expanded) a.lire(); } }
    P5Support.DataSource { id: c; engine: "executable"
        onNewData: (s, d) => { disconnectSource(s); if (s.endsWith("etat")) { const e = d.stdout.trim(); a.montrer = e === "oui" || e === "non"; a.actif = e === "oui"; } else if (d["exit code"] !== 0) a.lire(); } }
}
