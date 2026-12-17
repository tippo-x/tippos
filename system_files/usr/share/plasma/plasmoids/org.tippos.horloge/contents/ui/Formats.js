.pragma library
// Dates écrites comme dans la langue de la personne, sans rien inventer : tout part du format long de son système.

// « dddd d MMMM yyyy » → « d MMMM » ; « yyyy年M月d日dddd » → « M月d日 » ; « dddd, MMMM d, yyyy » → « MMMM d »
function jourMois(loc) {
    const bouts = loc.dateFormat(0).match(/'[^']*'|d+|M+|y+|[^'dMy]/g) || [];
    let a = -1, b = -1;
    bouts.forEach((x, i) => { if (/^(d{1,2}|M+)$/.test(x)) { if (a < 0) a = i; b = i; } });
    if (a < 0 || a === b) return "d MMMM";
    while (b + 1 < bouts.length && /^'?[日일号號.]'?$/.test(bouts[b + 1])) b++;
    return bouts.slice(a, b + 1).join("").replace(/d+/, "d");
}
function premierDuMois(texte, d, loc) { return d.getDate() === 1 && langue(loc) === "fr" ? texte.replace(/\b1 /, "1er ") : texte; }
function langue(loc) { return loc.name.slice(0, 2); }
function majuscule(s) { return s.charAt(0).toUpperCase() + s.slice(1); }

// Grand titre : « 17 décembre »
function titre(d, loc) { return premierDuMois(d.toLocaleDateString(loc, jourMois(loc)), d, loc); }
// Barre : « jeu. 17 déc. », « Thu Dec 17 », « 12月17日(木) »
function court(d, loc) {
    const l = langue(loc), f = jourMois(loc).replace(/MMMM/, "MMM");
    return premierDuMois(d.toLocaleDateString(loc, l === "ja" || l === "ko" ? f + "(ddd)" : l === "zh" ? f + " ddd" : "ddd " + f), d, loc);
}
function heure(d, loc) { return d.toLocaleTimeString(loc, loc.timeFormat(1)).replace(/\u202f/g, "\u00a0"); }
function annee(a, loc) { const l = langue(loc); return a + (l === "ja" || l === "zh" ? "年" : l === "ko" ? "년" : ""); }
function cle(d) { return d.getFullYear() + "-" + (d.getMonth() + 1) + "-" + d.getDate(); }
