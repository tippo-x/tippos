.pragma library
// Textes de l'interface (français, japonais, anglais par défaut).
var T = {
    rechercher: ["Search an app, a setting, a file", "Rechercher une appli, un réglage, un fichier", "アプリ、設定、ファイルを検索"],
    espace: ["Code space", "Espace de code", "コード用スペース"],
    compte: ["My account", "Mon compte", "アカウント"],
    arreter: ["Power", "Arrêter le PC", "電源"],
    epinglees: ["Pinned", "Épinglées", "ピン留め済み"],
    toutes: ["All apps", "Toutes les applications", "すべてのアプリ"],
    rien: ["Nothing found for “%1”. Try another word, or search the web.", "Rien trouvé pour “%1”. Essaie un autre mot, ou cherche sur le web.", "「%1」は見つかりませんでした。別の言葉を試すか、ウェブで検索してください。"],
    grpApps: ["Applications", "Applications", "アプリ"],
    grpReponse: ["Answer", "Réponse", "答え"],
    grpReglages: ["Settings", "Réglages", "設定"],
    grpFichiers: ["Files", "Fichiers", "ファイル"],
    grpActions: ["Actions", "Actions", "操作"],
    grpWeb: ["Web", "Web", "ウェブ"],
    web: ["Search the web for “%1”", "Chercher “%1” sur le web", "ウェブで「%1」を検索"],
    copier: ["Copy", "Copier", "コピー"],
    copie: ["Copied", "Copié", "コピーしました"],
    ouvrir: ["Open", "Ouvrir", "開く"],
    epingler: ["Pin to Start", "Épingler au menu", "スタートにピン留めする"],
    detacher: ["Unpin from Start", "Retirer du menu", "スタートからピン留めを外す"],
    reglages: ["Settings", "Réglages", "設定"],
    fichiers: ["Files", "Fichiers", "ファイル"],
    verrouiller: ["Lock", "Verrouiller", "ロック"],
    deconnexion: ["Sign out", "Se déconnecter", "サインアウト"],
    veille: ["Sleep", "Veille", "スリープ"],
    windows: ["Restart into Windows", "Redémarrer sous Windows", "Windows で再起動"],
    redemarrer: ["Restart", "Redémarrer", "再起動"],
    eteindre: ["Shut down", "Éteindre", "シャットダウン"],
    apropos: ["About this PC", "À propos de ce PC", "このPCについて"],
    logiciels: ["Get software", "Installer des applications", "アプリを入手"],
    bienvenue: ["Welcome and setup", "Bienvenue et configuration", "ようこそ・初期設定"],
    taches: ["Task Manager", "Gestionnaire des tâches", "タスクマネージャー"],
    executer: ["Run…", "Exécuter…", "ファイル名を指定して実行…"],
    terminal: ["Terminal", "Terminal", "ターミナル"],
    forcer: ["Force quit a window…", "Forcer une fenêtre à quitter…", "ウィンドウを強制終了…"],
    bureau: ["Desktop", "Bureau", "デスクトップ"]
};
function t(cle, locale) {
    var i = locale.indexOf("fr") === 0 ? 1 : (locale.indexOf("ja") === 0 ? 2 : 0);
    return T[cle][i];
}

// Noms clairs pour les applis livrées sous leur nom de projet.
var NOMS = {
    "org.kde.gwenview": ["Photos", "Photos", "フォト"], "org.kde.okular": ["Documents", "Documents", "ドキュメント"], "org.kde.kcalc": ["Calculator", "Calculatrice", "電卓"],
    "org.kde.haruna": ["Videos", "Vidéos", "ビデオ"], "io.github.Faugus.faugus-launcher": ["Windows apps", "Programmes Windows", "Windows アプリ"], "it.mijorus.gearlever": ["AppImages", "AppImages", "AppImage"]
};
function nom(id, defaut, locale) {
    var k = (id || "").replace(/^applications:/, "").replace(/\.desktop$/, "");
    return NOMS[k] ? NOMS[k][locale.indexOf("fr") === 0 ? 1 : (locale.indexOf("ja") === 0 ? 2 : 0)] : defaut;
}

// Japonais : la ligne ne se coupe qu'après une espace, « ・ », « の » ou « を », jamais au milieu d'un mot (U+2060 soude deux lettres).
function souder(s) { return /[\u3040-\u30ff\u3400-\u9fff]/.test(s) ? s.replace(/([^\s・のを])(?=[^\s])/g, "$1\u2060") : s; }
