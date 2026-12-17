.pragma library
// Rangement et dessins de l'Aide : catégories des fiches, dessin de chaque fiche et de chaque geste (commun/glyphes)
var CATEGORIES = [
 { titre: { en: "First steps", fr: "Premiers pas", ja: "はじめの設定" }, fiches: ["wifi", "bluetooth", "imprimer", "deuxieme-ecran", "fond", "japonais", "connexion"] },
 { titre: { en: "Apps and games", fr: "Applis et jeux", ja: "アプリとゲーム" }, fiches: ["installer-appli", "exe", "jouer", "appli-bloquee"] },
 { titre: { en: "Capture the screen", fr: "Capturer l'écran", ja: "画面を撮る" }, fiches: ["capture", "filmer", "texte-ecran"] },
 { titre: { en: "Look after TippOS", fr: "Prendre soin de TippOS", ja: "TippOS のお手入れ" }, fiches: ["mise-a-jour", "retour-version", "place"] },
 { titre: { en: "Code", fr: "Coder", ja: "コーディング" }, fiches: ["terminal", "dev"] }
];
var FICHES = {
 "wifi": ["wifi", "bleu"], "bluetooth": ["bluetooth", "bleu"], "imprimer": ["imprimante", "gris"], "deuxieme-ecran": ["ecran", "violet"], "fond": ["image", "rose"], "japonais": ["clavier", "lagon"], "connexion": ["cadenas", "nuit"],
 "installer-appli": ["telecharger", "bleu"], "exe": ["fenetres", "gris"], "jouer": ["manette", "violet"], "appli-bloquee": ["alerte", "orange"],
 "capture": ["capture", "lagon"], "filmer": ["video", "rose"], "texte-ecran": ["texte", "bleu"],
 "mise-a-jour": ["actualiser", "lagon"], "retour-version": ["retour", "violet"], "place": ["disque", "gris"],
 "terminal": ["terminal", "nuit"], "dev": ["code", "bleu"]
};
var GESTES = { "menu": ["grille", "bleu"], "cote-a-cote": ["cote", "violet"], "toutes-fenetres": ["fenetres", "lagon"], "controle": ["reglages", "nuit"], "texte-ecran": ["texte", "rose"] };
// Une seule phrase par geste, à côté des touches ; l'explication complète (decouvrir.js) vient au survol
var COURT = {
 "menu": { en: "All your apps are there. Type to search.", fr: "Toutes tes applis y sont. Écris pour chercher.", ja: "アプリはすべてここに。入力で検索できます。" },
 "cote-a-cote": { en: "Each one takes half of the screen.", fr: "Chacune prend la moitié de l'écran.", ja: "画面の半分ずつになります。" },
 "toutes-fenetres": { en: "Click one to go to it.", fr: "Clique sur l'une d'elles pour y aller.", ja: "クリックするとそのウィンドウへ移動します。" },
 "controle": { en: "Quick settings, like night mode.", fr: "Les réglages rapides, comme le mode nuit.", ja: "夜間モードなどのクイック設定です。" },
 "texte-ecran": { en: "Draw around it, then paste with Ctrl+V.", fr: "Entoure-le, puis colle-le avec Ctrl+V.", ja: "四角で囲んで、Ctrl+V で貼り付けます。" }
};
// Touches qui portent un dessin plutôt qu'un mot : [glyphe, rotation]
var SIGNES = { "Left": ["fleche", 0], "Up": ["fleche", 90], "Right": ["fleche", 180], "Down": ["fleche", 270] };
var SIGNES_CLAVIER = { "Left": ["fleche", 0], "Up": ["fleche", 90], "Right": ["fleche", 180], "Down": ["fleche", 270], "Shift": ["touche-maj", 0], "Caps": ["touche-verr", 0], "Tab": ["touche-tab", 0], "Backspace": ["touche-effacer", 0], "Enter": ["touche-entree", 0] };
