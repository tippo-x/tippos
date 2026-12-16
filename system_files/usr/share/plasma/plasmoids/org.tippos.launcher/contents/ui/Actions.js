.pragma library
// Actions du système trouvables par des mots simples (français, anglais, japonais).
// t : [anglais, français, japonais]. mots : expressions séparées par « | ».
var ACTIONS = [
    { id: "eteindre", icone: "system-shutdown-symbolic", t: ["Shut down", "Éteindre", "シャットダウン"],
      mots: "shutdown|shut down|power off|poweroff|turn off|switch off|eteindre|arreter|extinction|éteindre|シャットダウン|電源を切る|電源オフ|電源" },
    { id: "redemarrer", icone: "system-reboot-symbolic", t: ["Restart", "Redémarrer", "再起動"],
      mots: "restart|reboot|redemarrer|redemarrage|relancer|再起動|リブート" },
    { id: "veille", icone: "system-suspend-symbolic", t: ["Sleep", "Veille", "スリープ"],
      mots: "sleep|suspend|standby|veille|mettre en veille|スリープ|休止" },
    { id: "verrouiller", icone: "system-lock-screen-symbolic", t: ["Lock screen", "Verrouiller l’écran", "画面をロック"],
      mots: "lock|lock screen|verrouiller|verrouillage|ecran de verrouillage|ロック|画面ロック" },
    { id: "deconnexion", icone: "system-log-out-symbolic", t: ["Sign out", "Se déconnecter", "サインアウト"],
      mots: "sign out|log out|logout|deconnexion|deconnecter|ログアウト|サインアウト" },
    { id: "capture", icone: "applets-screenshots-symbolic", t: ["Take a screenshot", "Capture d’écran", "スクリーンショット"],
      mots: "screenshot|screen shot|capture|capture d'ecran|capturer|copie d'ecran|スクリーンショット|画面キャプチャ|キャプチャ" },
    { id: "sombre", icone: "weather-clear-night-symbolic", t: ["Dark mode", "Mode sombre", "ダークモード"],
      mots: "dark|dark mode|night|mode sombre|sombre|theme sombre|nuit|ダーク|ダークモード|夜" },
    { id: "clair", icone: "weather-clear-symbolic", t: ["Light mode", "Mode clair", "ライトモード"],
      mots: "light|light mode|day|mode clair|clair|theme clair|jour|ライト|ライトモード|昼" },
    { id: "versions", icone: "update-none-symbolic", t: ["TippOS versions", "Versions de TippOS", "TippOS のバージョン"],
      mots: "version|versions|update|updates|rollback|mise a jour|mises a jour|restaurer|retour arriere|バージョン|アップデート|更新|ロールバック" },
    { id: "pin", icone: "dialog-password-symbolic", t: ["Sign-in PIN", "Code PIN", "PINコード"],
      mots: "pin|code pin|code|password|mot de passe|connexion|sign-in|sign in|login|パスワード|サインイン|暗証番号|ピン" }
];

function loc(locale) { return locale.indexOf("fr") === 0 ? 1 : (locale.indexOf("ja") === 0 ? 2 : 0); }

// Minuscules, sans accents.
function norm(s) {
    return (s || "").toLowerCase().replace(/[àâä]/g, "a").replace(/[éèêë]/g, "e").replace(/[îï]/g, "i")
        .replace(/[ôö]/g, "o").replace(/[ùûü]/g, "u").replace(/ç/g, "c").replace(/[’`]/g, "'").trim();
}
function cjk(s) { return /[\u3040-\u30ff\u3400-\u9fff]/.test(s); }

// 3 = mot exact, 2 = début de mot, 1 = contenu. 0 = rien.
function score(q, mots) {
    var best = 0, ps = mots.split("|");
    for (var i = 0; i < ps.length; i++) {
        var p = norm(ps[i]);
        if (p === q) return 3;
        if (p.indexOf(q) === 0) best = Math.max(best, 2);
        else if (q.length >= 3 || cjk(q)) {
            var ws = p.split(" ");
            for (var j = 0; j < ws.length; j++) if (ws[j].indexOf(q) === 0) best = Math.max(best, 2);
            if (best < 1 && p.indexOf(q) >= 0) best = 1;
        }
    }
    return best;
}

function chercher(texte, locale) {
    var q = norm(texte), r = [], l = loc(locale);
    if (q.length < 1 || (!cjk(q) && q.length < 2)) return r;
    for (var i = 0; i < ACTIONS.length; i++) {
        var a = ACTIONS[i], s = score(q, a.mots + "|" + a.t.join("|"));
        if (s > 0) r.push({ id: a.id, icone: a.icone, titre: a.t[l], sous: "", score: s, ordre: i });
    }
    r.sort(function (x, y) { return y.score - x.score || x.ordre - y.ordre; });
    return r.slice(0, 4);
}

// Réécrit une saisie « humaine » pour les runners de calcul et de conversion de KDE.
function requeteReponse(t) {
    var s = t.trim();
    s = s.replace(/(\d),(\d)/g, "$1.$2");
    s = s.replace(/^([\d.]+)\s*%\s*(?:of|de|d'|d’|の)\s*([\d.]+)$/i, "$1/100*$2");
    s = s.replace(/^([\d.]+)\s*([+\-])\s*([\d.]+)\s*%$/, "$1*(1$2$3/100)");
    // Les mots de liaison dépendent de la langue du système (« dans », « vers » en français) : « > » marche partout.
    if (/^[\d.]+\s*\S/.test(s)) s = s.replace(/\s+(?:en|vers|dans|in|into|to|as|à|→)\s+/i, " > ");
    s = s.replace(/×/g, "*").replace(/÷/g, "/").replace(/(\d)\s*x\s*(\d)/g, "$1*$2");
    return s;
}
