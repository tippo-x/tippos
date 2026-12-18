// Win+A (centre de contrôle) et Win+X (menu du T) s'ouvrent sur l'écran où se trouve la souris, comme la touche Win (que Plasma
// traite déjà ainsi). Chaque barre du haut a ses propres éléments ; leurs raccourcis « activate widget N » sont muets (voir
// system_files/usr/libexec/tippos/barres-ecrans et les dispositions). Ici : on cherche l'élément de l'écran de la souris, puis on l'appelle.
function chercher(type, x, y) {
    return "var x=" + Math.round(x) + ",y=" + Math.round(y) + ",t='" + type + "',e=0,id=-1,tout=-1;"
        + "for(var s=0;s<screenCount;s++){var g=screenGeometry(s);if(x>=g.x&&x<g.x+g.width&&y>=g.y&&y<g.y+g.height)e=s;}"
        + "panels().forEach(function(p){p.widgetIds.forEach(function(i){if(p.widgetById(i).type==t){tout=i;if(p.screen==e)id=i;}})});"
        + "if(id<0)id=tout;print(id);id";
}
function ouvrir(type) {
    var c = workspace.cursorPos;
    callDBus("org.kde.plasmashell", "/PlasmaShell", "org.kde.PlasmaShell", "evaluateScript", chercher(type, c.x, c.y), function (reponse) {
        var m = /-?\d+/.exec(String(reponse));
        if (!m || Number(m[0]) < 0) return;
        callDBus("org.kde.kglobalaccel", "/component/plasmashell", "org.kde.kglobalaccel.Component", "invokeShortcut", "activate widget " + m[0], "default");
    });
}
registerShortcut("TipposControleEcran", "Centre de contrôle (écran de la souris)", "Meta+A", function () { ouvrir("org.tippos.controle"); });
registerShortcut("TipposMenuEcran", "Menu du T (écran de la souris)", "Meta+X", function () { ouvrir("org.tippos.menu"); });
