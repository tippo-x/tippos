// Nom d'une fenêtre dans Alt+Tab et la vue d'ensemble. Le même fichier sert aux deux : build_files/vue.titres.js et org.tippos.alttab/contents/ui/titres.js
// SPDX-License-Identifier: GPL-2.0-or-later
.pragma library

// Applis rebaptisées par TippOS (mêmes noms que dans build.sh)
const NOMS = {
    "org.kde.dolphin": { en: "Files", fr: "Fichiers", ja: "ファイル", ko: "파일", de: "Dateien", es: "Archivos" },
    "org.kde.konsole": { en: "Terminal", ja: "ターミナル", ko: "터미널" },
    "org.kde.kwrite": { en: "Notepad", fr: "Bloc-notes", ja: "メモ帳", ko: "메모장", de: "Editor", es: "Bloc de notas" },
    "org.kde.spectacle": { en: "Screenshot", fr: "Capture d'écran", ja: "スクリーンショット", ko: "스크린샷", de: "Bildschirmfoto", es: "Captura de pantalla" },
    "systemsettings": { en: "Settings", fr: "Réglages", ja: "設定", ko: "설정", de: "Einstellungen", es: "Configuración" },
    "io.github.kolunmi.Bazaar": { en: "Software", fr: "Boutique", ja: "ストア", ko: "스토어", es: "Tienda" }
};

function choisir(noms, langue) { return noms[String(langue).slice(0, 2)] ?? noms.en; }
function serrer(s) { return String(s).toLowerCase().replace(/[\s\-_.·–—]/g, ""); }

// « Dossier personnel — Dolphin » → « Dossier personnel » ; « Bazaar » → « Boutique » ; « tippo — Terminal » → « Terminal · tippo » (un nom de dossier seul ne dit rien)
function titre(brut, fichier, classe, langue) {
    const id = String(fichier ?? "").replace(/\.desktop$/, ""), court = serrer(id.split(".").pop());
    const app = NOMS[id] ? choisir(NOMS[id], langue) : "";
    let t = String(brut ?? "").trim(), suite = "";
    const double = /\s<(\d+)>$/.exec(t);                                // KWin numérote deux fenêtres du même nom
    if (double) { suite = " (" + double[1] + ")"; t = t.slice(0, double.index).trim(); }
    const coupe = /^(.*\S)\s+([—–-])\s+(\S.*)$/.exec(t);
    if (coupe && coupe[3].indexOf("(") < 0) {                           // « (ne répond pas) » reste toujours visible
        const fin = serrer(coupe[3]);
        const connus = [court, serrer(classe ?? "")].filter(c => c.length > 2);
        if (fin === serrer(app) || (coupe[2] === "—" && /^(org\.kde\.|org\.tippos\.|tippos-|systemsettings)/.test(id))
            || connus.some(c => fin.indexOf(c) >= 0 || (fin.length > 3 && c.indexOf(fin) >= 0))) t = coupe[1];
    }
    if (app && (!t || serrer(t) === court)) t = app;
    if (id === "org.kde.konsole" && t !== app) t = app + " · " + t;
    return t + suite;
}
