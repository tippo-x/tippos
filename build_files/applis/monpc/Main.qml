import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import QtQuick.Controls.impl

ApplicationWindow {
    id: f
    visible: true
    width: 700; height: 840; minimumWidth: 560; minimumHeight: 560
    title: t("My PC", "Mon PC", "このPC")
    SystemPalette { id: systeme }
    readonly property bool sombre: systeme.window.hslLightness < .5
    readonly property var pal: ({ texte: systeme.windowText, accent: "#4f7cff", fond: systeme.window, ok: sombre ? "#3ddc97" : "#0b7a4b", alerte: sombre ? "#ff7b7b" : "#c22f2f", attention: sombre ? "#ffb454" : "#a85d00" })
    color: Qt.alpha(systeme.window, .72)
    font.family: Qt.application.font.family; font.weight: Font.Medium; font.pixelSize: 14

    readonly property int l: Qt.locale().name.startsWith("fr") ? 1 : Qt.locale().name.startsWith("ja") ? 2 : 0
    function t(en, fr, ja) { return l === 1 ? fr : l === 2 ? ja : en; }
    function arg(n) { const i = Qt.application.arguments.indexOf(n); return i > 0 ? Qt.application.arguments[i + 1] : ""; }
    readonly property string demo: arg("--demo")
    readonly property string outil: "/usr/libexec/tippos/monpc"

    property int onglet: 0                       // 0 : ma machine, 1 : essayer, 2 : rapport
    property var resume: null
    property var controles: []
    property bool charge: false                  // contrôles en cours
    // essayer
    property bool joue: false
    property string cote: ""
    property string sonMsg: ""                   // "", "ok", "erreur"
    property bool ecoute: false
    property bool microOccupe: false
    property int niveau: 0
    property string microMsg: ""
    property var apercu: null
    property string webcamMsg: ""                // "", "aucune_appli", "erreur"
    property var touches: []                     // dernières touches pressées
    property var tenues: ({})
    // rapport
    property string texteRapport: ""
    property bool rapportEnCours: false
    property string rapportMsg: ""               // "", "copie", "enregistre", "erreur"
    property string fichierRapport: ""

    function ct(id, etat, code, valeur, action) { return { id: id, etat: etat, code: code, valeur: valeur === undefined ? null : valeur, action: action === undefined ? null : action }; }
    function lire() {
        if (demo) return;
        charge = true;
        Systeme.executer("resume", [outil, "resume"]); Systeme.executer("controles", [outil, "controles"]);
    }

    Component.onCompleted: {
        Systeme.verre(f);
        if (demo) { cas(demo); if (arg("--capture")) minuteur.start(); } else lire();
    }
    Timer { id: minuteur; interval: 1500; onTriggered: { Systeme.capturer(f, f.arg("--capture")); Qt.quit(); } }

    // ---------- fausses données pour --demo ----------
    function cas(c) {
        const tout = [ct("gpu", "ok", "bon", "nvidia"), ct("3d", "ok", "bonne", "NVIDIA"), ct("son", "ok", "bon", 1), ct("micro", "ok", "bon", 1), ct("webcam", "ok", "bonne", 1, "essayer:webcam"),
            ct("wifi", "ok", "connecte"), ct("bluetooth", "ok", "allume"), ct("espace", "ok", "bon", { libre_go: 612, total_go: 930, pct: 66 }), ct("disques", "ok", "bon", 2),
            ct("temperatures", "ok", "bon", { max: { cpu: 52, gpu: 47, disque: 41 }, chaud: null }), ct("batterie", "absent", "aucune"), ct("maj", "ok", "rien"), ct("secureboot", "ok", "actif"), ct("manette", "ok", "presente")];
        resume = { cpu: { nom: "AMD Ryzen 7 5800X", coeurs: 8, threads: 16, virtuel: false }, memoire_go: 32,
            gpus: [{ nom: "NVIDIA GeForce RTX 4070", pilote: "nvidia", virtuel: false }], disques: [{ nom: "Disque NVMe 1 To", go: 1000, genre: "nvme" }, { nom: "Disque dur 2 To", go: 2000, genre: "hdd" }],
            espace: { libre_go: 612, total_go: 930 }, ecrans: [{ resolution: "2560×1440", hz: 165 }], tippos: "1.5.0", noyau: "6.17.7", virtuel: false, portable: false };
        controles = tout; charge = false; onglet = 0;
        if (c === "alerte") {
            controles = [ct("gpu", "regarder", "libre", "nouveau", "versions"), ct("3d", "regarder", "logiciel"), ct("son", "regarder", "coupe", null, "corriger:son"), ct("micro", "absent", "aucun"), ct("webcam", "absent", "aucune"),
                ct("wifi", "regarder", "coupe", null, "corriger:wifi"), ct("bluetooth", "inconnu", "service"), ct("espace", "probleme", "plein", { libre_go: 1.4, total_go: 250, pct: 1 }, "fichiers"),
                ct("disques", "probleme", "echec", "Disque dur 2 To", "sauvegarde"), ct("temperatures", "regarder", "chaud", { max: { cpu: 91, gpu: 60 }, chaud: "cpu" }),
                ct("batterie", "regarder", "usee", { usure: 46, niveau: 80, etat: "Discharging" }), ct("maj", "regarder", "attente", null, "versions"), ct("secureboot", "ok", "inactif"), ct("manette", "absent", "aucune")];
            resume.gpus = [{ nom: "NVIDIA GeForce GTX 1050 Ti", pilote: "nouveau", virtuel: false }]; resume.portable = true;
        } else if (c === "portable") {
            controles = [ct("gpu", "ok", "bon", "amdgpu"), ct("3d", "ok", "bonne", "radv"), ct("son", "ok", "bon", 1), ct("micro", "ok", "bon", 1), ct("webcam", "ok", "bonne", 1, "essayer:webcam"), ct("wifi", "ok", "connecte"),
                ct("bluetooth", "ok", "allume"), ct("espace", "ok", "bon", { libre_go: 310, total_go: 476, pct: 65 }), ct("disques", "inconnu", "jamais_lu"), ct("temperatures", "ok", "bon", { max: { cpu: 49, disque: 38 }, chaud: null }),
                ct("batterie", "ok", "bonne", { usure: 9, niveau: 74, etat: "Discharging" }), ct("maj", "ok", "rien"), ct("secureboot", "ok", "actif"), ct("manette", "absent", "aucune")];
            resume = { cpu: { nom: "AMD Ryzen 5 7640U", coeurs: 6, threads: 12, virtuel: false }, memoire_go: 16, gpus: [{ nom: "AMD Radeon 760M Graphics", pilote: "amdgpu", virtuel: false }],
                disques: [{ nom: "Disque NVMe 512 Go", go: 512, genre: "nvme" }], espace: { libre_go: 310, total_go: 476 }, ecrans: [{ resolution: "1920×1200", hz: 60 }], tippos: "1.5.0", noyau: "6.17.7", virtuel: false, portable: true };
        } else if (c === "vm") {
            controles = [ct("gpu", "ok", "virtuel", "virtio-pci"), ct("3d", "ok", "vm"), ct("son", "ok", "bon", 1), ct("micro", "absent", "aucun"), ct("webcam", "absent", "aucune"), ct("wifi", "absent", "aucun"), ct("bluetooth", "absent", "aucun"),
                ct("espace", "ok", "bon", { libre_go: 41, total_go: 60, pct: 68 }), ct("disques", "absent", "aucun"), ct("temperatures", "inconnu", "aucun_capteur"), ct("batterie", "absent", "aucune"), ct("maj", "ok", "rien"),
                ct("secureboot", "ok", "inactif"), ct("manette", "absent", "aucune")];
            resume = { cpu: { nom: "QEMU Virtual CPU version 2.5+", coeurs: 4, threads: 4, virtuel: true }, memoire_go: 8, gpus: [{ nom: "Red Hat Virtio 1.0 GPU", pilote: "virtio-pci", virtuel: true }],
                disques: [{ nom: "QEMU HARDDISK", go: 64, genre: "ssd" }], espace: { libre_go: 41, total_go: 60 }, ecrans: [{ resolution: "1920×1080", hz: 60 }], tippos: "1.5.0", noyau: "6.17.7", virtuel: true, portable: false };
        } else if (c === "chargement") { controles = []; resume = null; charge = true; }
        else if (c === "essai") { onglet = 1; ecoute = true; niveau = 62; touches = ["Ctrl", "Shift", "K", "Enter"]; tenues = { "Ctrl": true, "K": true }; sonMsg = "ok"; }
        else if (c === "rapport") { onglet = 2; texteRapport = composer(); }
    }

    // ---------- phrases ----------
    readonly property var titres: ({
        gpu: ["Graphics driver", "Pilote graphique", "グラフィックドライバー"], "3d": ["3D acceleration (Vulkan)", "Accélération 3D (Vulkan)", "3Dアクセラレーション (Vulkan)"],
        son: ["Sound", "Son", "サウンド"], micro: ["Microphone", "Micro", "マイク"], webcam: ["Webcam", "Webcam", "Webカメラ"], wifi: ["Wi-Fi", "Wi-Fi", "Wi-Fi"], bluetooth: ["Bluetooth", "Bluetooth", "Bluetooth"],
        espace: ["Disk space", "Place sur le disque", "ディスクの空き容量"], disques: ["Disk health", "Santé des disques", "ディスクの状態"], temperatures: ["Temperatures", "Températures", "温度"],
        batterie: ["Battery", "Batterie", "バッテリー"], maj: ["Updates", "Mises à jour", "アップデート"], secureboot: ["Secure Boot", "Secure Boot", "セキュアブート"], manette: ["Game controller", "Manette de jeu", "ゲームコントローラー"] })
    readonly property var phrases: ({
        "gpu.bon": ["Your graphics card uses its proper driver (%1).", "Ta carte graphique utilise son bon pilote (%1).", "グラフィックカードは正しいドライバー (%1) を使っています。"],
        "gpu.virtuel": ["This is a virtual machine: the graphics card is simulated.", "C'est une machine virtuelle : la carte graphique est simulée.", "仮想マシンなので、グラフィックカードはエミュレートされています。"],
        "gpu.libre": ["Your graphics card uses the free driver (%1), which is slower in games. Check that the NVIDIA version of TippOS is installed.", "Ta carte graphique utilise le pilote libre (%1), plus lent dans les jeux. Vérifie que la version de TippOS pour NVIDIA est installée.", "グラフィックカードはフリーのドライバー (%1) を使っており、ゲームでは遅くなります。NVIDIA 版の TippOS が入っているか確認してください。"],
        "gpu.sans_pilote": ["No driver is loaded for your graphics card: the screen works, but slowly, and games will struggle.", "Aucun pilote n'est chargé pour ta carte graphique : l'écran marche, mais lentement, et les jeux auront du mal.", "グラフィックカードのドライバーが読み込まれていません。画面は表示されますが遅く、ゲームは苦戦します。"],
        "gpu.reserve": ["The graphics card is set aside for a virtual machine.", "La carte graphique est réservée à une machine virtuelle.", "グラフィックカードは仮想マシン用に確保されています。"],
        "gpu.autre": ["The driver in use (%1) is not one I know, so I can't judge it.", "Le pilote utilisé (%1) ne m'est pas connu, je ne peux pas en juger.", "使用中のドライバー (%1) は不明なため、判断できません。"],
        "gpu.aucune_carte": ["I couldn't find your graphics card.", "Je n'ai pas trouvé ta carte graphique.", "グラフィックカードが見つかりませんでした。"],
        "3d.bonne": ["3D runs on the graphics card (%1).", "La 3D tourne sur la carte graphique (%1).", "3Dはグラフィックカード (%1) で動いています。"],
        "3d.vm": ["In a virtual machine, 3D is simulated: that's normal.", "Dans une machine virtuelle, la 3D est simulée : c'est normal.", "仮想マシンでは3Dはエミュレートされます。これは正常です。"],
        "3d.logiciel": ["3D only runs in software: games will be slow. An old card or a missing driver can cause this.", "La 3D ne tourne qu'avec le processeur : les jeux seront lents. Une carte ancienne ou un pilote absent peut en être la cause.", "3Dがプロセッサーだけで動いており、ゲームは遅くなります。古いカードやドライバーの不足が原因かもしれません。"],
        "3d.aucun_vulkan": ["No Vulkan graphics card found: games that use it won't run well.", "Aucune carte compatible Vulkan trouvée : les jeux qui l'utilisent tourneront mal.", "Vulkan対応のグラフィックカードが見つかりません。Vulkanを使うゲームはうまく動きません。"],
        "3d.sans_outil": ["I can't check Vulkan on this PC.", "Je ne peux pas vérifier Vulkan sur ce PC.", "このPCではVulkanを確認できません。"],
        "son.bon": ["A sound output is ready.", "Une sortie son est prête.", "音声出力の準備ができています。"],
        "son.aucune": ["No sound output found. If your PC has speakers or a headphone jack, look in the sound settings.", "Aucune sortie son trouvée. Si ton PC a des haut-parleurs ou une prise casque, regarde dans les réglages du son.", "音声出力が見つかりません。スピーカーやヘッドホン端子があるなら、サウンド設定を確認してください。"],
        "son.coupe": ["The sound is muted.", "Le son est coupé.", "音がミュートになっています。"],
        "son.service": ["I can't reach the sound system right now.", "Je n'arrive pas à joindre le système de son pour l'instant.", "今はサウンドシステムに接続できません。"],
        "micro.bon": ["A microphone is ready.", "Un micro est prêt.", "マイクの準備ができています。"],
        "micro.aucun": ["No microphone found. Not a problem if you don't need one.", "Aucun micro trouvé. Pas un problème si tu n'en as pas besoin.", "マイクが見つかりません。必要なければ問題ありません。"],
        "micro.coupe": ["The microphone is muted.", "Le micro est coupé.", "マイクがミュートになっています。"],
        "micro.service": ["I can't reach the sound system right now.", "Je n'arrive pas à joindre le système de son pour l'instant.", "今はサウンドシステムに接続できません。"],
        "webcam.bonne": ["A webcam is ready.", "Une webcam est prête.", "Webカメラの準備ができています。"],
        "webcam.aucune": ["No webcam found. Not a problem if you don't need one.", "Aucune webcam trouvée. Pas un problème si tu n'en as pas besoin.", "Webカメラが見つかりません。必要なければ問題ありません。"],
        "webcam.acces": ["A webcam is there, but your account isn't allowed to use it.", "Une webcam est là, mais ton compte n'a pas le droit de s'en servir.", "Webカメラはありますが、このアカウントでは使えません。"],
        "wifi.connecte": ["Connected to Wi-Fi.", "Connecté en Wi-Fi.", "Wi-Fiに接続しています。"],
        "wifi.aucun": ["No Wi-Fi card on this PC. Not a problem: a network cable works.", "Pas de carte Wi-Fi sur ce PC. Pas un problème : un câble réseau fonctionne.", "このPCにはWi-Fiカードがありません。LANケーブルを使えば問題ありません。"],
        "wifi.coupe": ["Wi-Fi is turned off.", "Le Wi-Fi est coupé.", "Wi-Fiがオフになっています。"],
        "wifi.indisponible": ["Wi-Fi isn't available. A switch or key on your PC may have turned it off.", "Le Wi-Fi n'est pas disponible. Un interrupteur ou une touche de ton PC l'a peut-être coupé.", "Wi-Fiが利用できません。PCのスイッチやキーでオフになっているかもしれません。"],
        "wifi.libre": ["Wi-Fi isn't used right now: you're on a cable.", "Le Wi-Fi n'est pas utilisé en ce moment : tu es sur câble.", "今はWi-Fiを使っていません。有線で接続しています。"],
        "wifi.deconnecte": ["Wi-Fi isn't connected to a network.", "Le Wi-Fi n'est connecté à aucun réseau.", "Wi-Fiはどのネットワークにも接続されていません。"],
        "wifi.service": ["I can't check the network right now.", "Je ne peux pas vérifier le réseau pour l'instant.", "今はネットワークを確認できません。"],
        "bluetooth.allume": ["Bluetooth is on.", "Le Bluetooth est activé.", "Bluetoothはオンです。"],
        "bluetooth.aucun": ["No Bluetooth on this PC. Not a problem.", "Pas de Bluetooth sur ce PC. Pas un problème.", "このPCにはBluetoothがありません。問題ありません。"],
        "bluetooth.eteint": ["Bluetooth is off.", "Le Bluetooth est éteint.", "Bluetoothはオフです。"],
        "bluetooth.service": ["I can't check Bluetooth right now.", "Je ne peux pas vérifier le Bluetooth pour l'instant.", "今はBluetoothを確認できません。"],
        "espace.bon": ["%1 GB free out of %2 GB.", "%1 Go libres sur %2 Go.", "%2 GB 中 %1 GB が空いています。"],
        "espace.plein": ["Only %1 GB free out of %2 GB. Free some space soon.", "Plus que %1 Go libres sur %2 Go. Fais de la place bientôt.", "%2 GB 中、空きは %1 GB だけです。早めに空きを作りましょう。"],
        "espace.sans_mesure": ["I can't measure the free space.", "Je ne peux pas mesurer la place libre.", "空き容量を測定できません。"],
        "disques.bon": ["The disks report no problem.", "Les disques ne signalent aucun problème.", "ディスクに問題は報告されていません。"],
        "disques.echec": ["A disk says it is failing (%1). Back up your files now.", "Un disque annonce qu'il va lâcher (%1). Sauvegarde tes fichiers maintenant.", "ディスク (%1) が故障しかけていると報告しています。今すぐファイルをバックアップしてください。"],
        "disques.secteurs": ["A disk has damaged areas (%1). Back up your files and keep an eye on it.", "Un disque a des zones abîmées (%1). Sauvegarde tes fichiers et surveille-le.", "ディスク (%1) に損傷した領域があります。ファイルをバックアップして様子を見てください。"],
        "disques.alerte": ["A disk reports a warning (%1). Back up your files.", "Un disque signale une alerte (%1). Sauvegarde tes fichiers.", "ディスク (%1) が警告を出しています。ファイルをバックアップしてください。"],
        "disques.reserve": ["A disk (%1) is almost out of spare cells. Back up your files.", "Un disque (%1) n'a presque plus de réserve. Sauvegarde tes fichiers.", "ディスク (%1) の予備領域がほとんどありません。ファイルをバックアップしてください。"],
        "disques.usure": ["A disk (%1) has reached its planned lifetime. It may still work for a while: back up your files.", "Un disque (%1) a atteint sa durée de vie prévue. Il peut encore tenir un moment : sauvegarde tes fichiers.", "ディスク (%1) は想定寿命に達しました。まだ動く可能性はありますが、バックアップしてください。"],
        "disques.temperature": ["A disk is running hot (%1).", "Un disque chauffe (%1).", "ディスク (%1) が高温になっています。"],
        "disques.jamais_lu": ["I can't read the disks' health without an administrator, so I don't know.", "Je ne peux pas lire la santé des disques sans administrateur, donc je ne sais pas.", "管理者権限なしではディスクの状態を読めないため、わかりません。"],
        "disques.desactive": ["The disk doesn't report its health, so I don't know.", "Le disque ne donne pas sa santé, donc je ne sais pas.", "ディスクが状態を報告しないため、わかりません。"],
        "disques.non_supporte": ["The disk doesn't report its health, so I don't know.", "Le disque ne donne pas sa santé, donc je ne sais pas.", "ディスクが状態を報告しないため、わかりません。"],
        "disques.indisponible": ["I can't reach the disk service right now, so I don't know.", "Je n'arrive pas à joindre le service des disques, donc je ne sais pas.", "ディスクのサービスに接続できないため、わかりません。"],
        "disques.aucun": ["No disk reports its health here. That's normal for a virtual machine or a USB drive.", "Aucun disque ne donne sa santé ici. C'est normal pour une machine virtuelle ou une clé USB.", "ここではディスクの状態を報告するものがありません。仮想マシンやUSBメモリでは普通のことです。"],
        "temperatures.bon": ["Everything is cool (%1).", "Tout est au frais (%1).", "温度は問題ありません (%1)。"],
        "temperatures.chaud": ["Something is hot right now (%1). Check that the vents are clear.", "Quelque chose chauffe en ce moment (%1). Vérifie que les aérations sont dégagées.", "今、高温になっている部分があります (%1)。通気口がふさがれていないか確認してください。"],
        "temperatures.aucun_capteur": ["I can't read temperatures on this PC.", "Je ne peux pas lire les températures sur ce PC.", "このPCでは温度を読み取れません。"],
        "batterie.bonne": ["The battery is in good shape (%1% worn).", "La batterie est en bon état (usée à %1 %).", "バッテリーは良好です (劣化 %1%)。"],
        "batterie.usee": ["The battery has lost %1% of its capacity.", "La batterie a perdu %1 % de sa capacité.", "バッテリーの容量が %1% 減っています。"],
        "batterie.invisible": ["This looks like a laptop, but I can't see a battery, so I don't know.", "On dirait un portable, mais je ne vois pas de batterie, donc je ne sais pas.", "ノートPCのようですがバッテリーが見えないため、わかりません。"],
        "batterie.aucune": ["No battery: normal for a desktop PC.", "Pas de batterie : normal pour un PC de bureau.", "バッテリーなし。デスクトップPCでは普通のことです。"],
        "batterie.sans_mesure": ["The battery doesn't report its wear, so I don't know.", "La batterie ne donne pas son usure, donc je ne sais pas.", "バッテリーが劣化度を報告しないため、わかりません。"],
        "maj.rien": ["Nothing is waiting.", "Rien n'est en attente.", "待機中のアップデートはありません。"],
        "maj.attente": ["An update is ready. It will apply when you restart.", "Une mise à jour est prête. Elle s'appliquera au redémarrage.", "アップデートの準備ができています。再起動すると適用されます。"],
        "maj.illisible": ["I can't tell if an update is waiting.", "Je ne peux pas savoir si une mise à jour attend.", "アップデートがあるかどうか判断できません。"],
        "secureboot.actif": ["Secure Boot is on.", "Secure Boot est activé.", "セキュアブートはオンです。"],
        "secureboot.inactif": ["Secure Boot is off. Nothing wrong with that.", "Secure Boot est désactivé. Il n'y a rien d'anormal.", "セキュアブートはオフです。問題ありません。"],
        "secureboot.bios": ["This PC starts in classic BIOS mode: Secure Boot doesn't exist there.", "Ce PC démarre en mode BIOS classique : Secure Boot n'existe pas.", "このPCは従来のBIOSモードで起動します。セキュアブートはありません。"],
        "secureboot.illisible": ["I can't read the Secure Boot state.", "Je n'arrive pas à lire l'état de Secure Boot.", "セキュアブートの状態を読み取れません。"],
        "manette.presente": ["A controller is connected.", "Une manette est branchée.", "コントローラーが接続されています。"],
        "manette.aucune": ["No controller. Not a problem: plug one in when you want to play.", "Pas de manette. Pas un problème : branches-en une quand tu veux jouer.", "コントローラーはありません。遊ぶときに接続すれば問題ありません。"] })

    function tempsTexte(v) {
        if (!v || !v.max) return "";
        const n = { cpu: t("processor", "processeur", "プロセッサー"), gpu: t("graphics card", "carte graphique", "グラフィックカード"), disque: t("disk", "disque", "ディスク") }; const r = [];
        for (const k of ["cpu", "gpu", "disque"]) if (v.max[k] !== undefined) r.push(n[k] + " " + v.max[k] + "°");
        return r.join(", ");
    }
    function phrase(c) {
        const p = phrases[c.id + "." + c.code];
        if (!p) return t("I can't tell.", "Je ne sais pas.", "判断できません。");
        const v = c.valeur; let a = "", b = "";
        if (c.id === "espace" && v) { a = String(v.libre_go).replace(".", t(".", ",", ".")); b = String(v.total_go); }
        else if (c.id === "batterie" && v) a = String(v.usure);
        else if (c.id === "temperatures") a = tempsTexte(v);
        else if (v !== null && typeof v !== "object") a = String(v);
        return t(p[0], p[1], p[2]).replace("%1", a).replace("%2", b);
    }
    function titreDe(id) { const x = titres[id]; return x ? t(x[0], x[1], x[2]) : id; }
    function couleur(e) { return e === "ok" ? pal.ok : e === "regarder" ? pal.attention : e === "probleme" ? pal.alerte : Qt.alpha(pal.texte, .5); }
    function signe(e) { return e === "ok" ? "✓" : e === "regarder" ? "!" : e === "probleme" ? "✕" : e === "inconnu" ? "?" : "–"; }
    function motEtat(e) { return e === "ok" ? t("OK", "OK", "OK") : e === "regarder" ? t("CHECK", "À REGARDER", "要確認") : e === "probleme" ? t("PROBLEM", "PROBLÈME", "問題") : e === "inconnu" ? t("UNKNOWN", "JE NE SAIS PAS", "不明") : t("NOT PRESENT (normal)", "ABSENT (normal)", "なし (問題なし)"); }
    function libelleAction(a) {
        if (a === "corriger:wifi") return t("Turn Wi-Fi on", "Activer le Wi-Fi", "Wi-Fiをオンにする");
        if (a === "corriger:bluetooth") return t("Turn Bluetooth on", "Activer le Bluetooth", "Bluetoothをオンにする");
        if (a === "corriger:son" || a === "corriger:micro") return t("Unmute", "Réactiver", "ミュート解除");
        if (a === "ouvrir:wifi") return t("Network settings", "Réglages du réseau", "ネットワーク設定");
        if (a === "son") return t("Sound settings", "Réglages du son", "サウンド設定");
        if (a === "essayer:webcam") return t("Try it", "Essayer", "試す");
        if (a === "versions") return t("Open Versions", "Ouvrir Versions", "バージョンを開く");
        return t("Open my files", "Ouvrir mes fichiers", "ファイルを開く");
    }
    function agir(c) {
        const a = c.action || "";
        if (demo) { if (a === "essayer:webcam") onglet = 1; return; }
        if (a.startsWith("corriger:")) { Systeme.executer("corriger", [outil, "corriger", a.slice(9)]); }
        else if (a === "essayer:webcam") onglet = 1;
        else if (a === "ouvrir:wifi") Systeme.detacher([outil, "ouvrir", "wifi"]);
        else if (a === "son") Systeme.detacher([outil, "ouvrir", "son"]);
        else if (a === "versions") Systeme.detacher([outil, "ouvrir", "versions"]);
        else Systeme.detacher([outil, "ouvrir", "fichiers"]);
    }

    readonly property var triees: {
        const rang = { probleme: 0, regarder: 1, inconnu: 2, ok: 3, absent: 4 };
        return controles.map((c, i) => ({ c: c, i: i })).sort((a, b) => (rang[a.c.etat] - rang[b.c.etat]) || (a.i - b.i)).map(x => x.c);
    }
    readonly property int nProbleme: controles.filter(c => c.etat === "probleme").length
    readonly property int nRegarder: controles.filter(c => c.etat === "regarder").length
    readonly property int nInconnu: controles.filter(c => c.etat === "inconnu").length
    readonly property string verdict: charge || controles.length === 0 ? "attente" : nProbleme > 0 ? "probleme" : nRegarder > 0 ? "regarder" : "ok"

    // ---------- le rapport ----------
    function ecran() { return (resume && resume.ecrans || []).map(e => e.resolution + " @ " + e.hz + " Hz").join(", "); }
    function composer() {
        const r = resume, L = [];
        L.push(t("TippOS - My PC report", "TippOS - Rapport Mon PC", "TippOS - このPCのレポート"));
        if (r) {
            L.push("");
            L.push("TippOS " + r.tippos + " · Linux " + r.noyau + (r.virtuel ? " · " + t("virtual machine", "machine virtuelle", "仮想マシン") : r.portable ? " · " + t("laptop", "portable", "ノートPC") : ""));
            L.push(t("Processor: ", "Processeur : ", "プロセッサー: ") + r.cpu.nom + " (" + r.cpu.coeurs + "/" + r.cpu.threads + ")");
            L.push(t("Memory: ", "Mémoire : ", "メモリ: ") + r.memoire_go + " GB");
            for (const g of r.gpus) L.push(t("Graphics: ", "Graphique : ", "グラフィック: ") + g.nom + " [" + t("driver ", "pilote ", "ドライバー ") + (g.pilote || t("none", "aucun", "なし")) + "]");
            for (const d of r.disques) L.push(t("Disk: ", "Disque : ", "ディスク: ") + d.nom + " " + d.go + " GB (" + d.genre + ")");
            L.push(t("Free space: ", "Place libre : ", "空き容量: ") + r.espace.libre_go + " / " + r.espace.total_go + " GB");
            if (r.ecrans.length) L.push(t("Screen: ", "Écran : ", "画面: ") + ecran());
        }
        L.push(""); L.push(t("Checks", "Contrôles", "チェック"));
        for (const c of triees) L.push("[" + motEtat(c.etat) + "] " + titreDe(c.id) + " : " + phrase(c));
        return L.join("\n");
    }
    function preparer() {
        rapportMsg = ""; fichierRapport = "";
        const brut = composer();
        if (demo) { texteRapport = brut; return; }
        rapportEnCours = true; Systeme.executerAvec("rapport", [outil, "rapport"], brut);
    }
    function copier() { zoneRapport.selectAll(); zoneRapport.copy(); zoneRapport.deselect(); rapportMsg = "copie"; }
    function enregistrer() { if (demo) { rapportMsg = "enregistre"; fichierRapport = "TippOS-rapport.txt"; return; } Systeme.executerAvec("enregistrer", [outil, "enregistrer"], texteRapport); }

    // ---------- essayer ----------
    function jouer() { sonMsg = ""; joue = true; seq.restart(); if (!demo) Systeme.executer("son", [outil, "son"]); }
    function basculerEcoute() { microMsg = ""; ecoute = !ecoute; if (!ecoute) niveau = 0; }
    function sansCamera() { webcamMsg = "erreur"; if (apercu) { apercu.destroy(); apercu = null; } }
    function basculerApercu() {
        webcamMsg = "";
        if (apercu) { apercu.destroy(); apercu = null; return; }
        if (demo) return;
        try {          // l'aperçu intégré demande Qt Multimedia ; s'il manque, on ouvre une appli de caméra
            apercu = Qt.createQmlObject('import QtQuick\nimport QtMultimedia\nItem { id: r; signal probleme()\n CaptureSession { camera: Camera { active: true; onErrorOccurred: r.probleme() } videoOutput: sortie }\n VideoOutput { id: sortie; anchors.fill: parent; fillMode: VideoOutput.PreserveAspectCrop } }', zoneVideo, "apercu");
            apercu.probleme.connect(sansCamera);
        } catch (e) { apercu = null; Systeme.executer("webcam", [outil, "ouvrir", "webcam"]); }
    }
    function nomsTouches() {
        const m = {};
        m[Qt.Key_Shift] = "Shift"; m[Qt.Key_Control] = "Ctrl"; m[Qt.Key_Alt] = "Alt"; m[Qt.Key_AltGr] = "Alt Gr"; m[Qt.Key_Meta] = "Win"; m[Qt.Key_Super_L] = "Win"; m[Qt.Key_Super_R] = "Win";
        m[Qt.Key_Return] = "Enter"; m[Qt.Key_Enter] = "Enter"; m[Qt.Key_Space] = "Space"; m[Qt.Key_Backspace] = "⌫"; m[Qt.Key_Tab] = "Tab"; m[Qt.Key_Escape] = "Esc"; m[Qt.Key_CapsLock] = "Caps";
        m[Qt.Key_Up] = "↑"; m[Qt.Key_Down] = "↓"; m[Qt.Key_Left] = "←"; m[Qt.Key_Right] = "→"; m[Qt.Key_Delete] = "Del"; m[Qt.Key_Home] = "Home"; m[Qt.Key_End] = "End";
        m[Qt.Key_PageUp] = "Page ↑"; m[Qt.Key_PageDown] = "Page ↓"; m[Qt.Key_Insert] = "Ins";
        return m;
    }
    function nomTouche(e) {
        if (e.key >= Qt.Key_F1 && e.key <= Qt.Key_F12) return "F" + (e.key - Qt.Key_F1 + 1);
        const m = nomsTouches(); if (m[e.key]) return m[e.key];
        if (e.text && e.text.length > 0 && e.text.charCodeAt(0) >= 32) return e.text.toUpperCase();
        return "#" + e.nativeScanCode;
    }
    function touchePressee(e) {
        if (e.isAutoRepeat) return;
        const n = nomTouche(e), x = Object.assign({}, tenues); x[n] = true; tenues = x;
        touches = touches.concat([n]).slice(-14);
    }
    function toucheRelachee(e) { if (e.isAutoRepeat) return; const x = Object.assign({}, tenues); delete x[nomTouche(e)]; tenues = x; }

    SequentialAnimation { id: seq
        ScriptAction { script: f.cote = "g" } PauseAnimation { duration: 500 } ScriptAction { script: f.cote = "" } PauseAnimation { duration: 200 }
        ScriptAction { script: f.cote = "d" } PauseAnimation { duration: 500 } ScriptAction { script: { f.cote = ""; f.joue = false; } } }
    Timer { interval: 60; repeat: true; running: f.ecoute && !f.microOccupe && !f.demo; onTriggered: { f.microOccupe = true; Systeme.executer("micro", [f.outil, "micro"]); } }

    Connections {
        target: Systeme
        function onFini(id, code, sortie) {
            if (id === "resume") { try { f.resume = JSON.parse(sortie); } catch (x) {} }
            else if (id === "controles") { try { f.controles = JSON.parse(sortie); } catch (x) {} f.charge = false; }
            else if (id === "corriger") f.lire();
            else if (id === "son") { f.sonMsg = code === 0 && sortie.indexOf("true") >= 0 ? "ok" : "erreur"; if (f.sonMsg === "erreur") { seq.stop(); f.cote = ""; f.joue = false; } }
            else if (id === "micro") {
                f.microOccupe = false;
                try { const n = JSON.parse(sortie).niveau; if (n === null || n === undefined) { f.ecoute = false; f.niveau = 0; f.microMsg = "erreur"; } else f.niveau = n; } catch (x) { f.ecoute = false; f.microMsg = "erreur"; }
            }
            else if (id === "webcam") { if (code !== 0) f.webcamMsg = "aucune_appli"; }
            else if (id === "rapport") { f.rapportEnCours = false; try { f.texteRapport = JSON.parse(sortie).texte; } catch (x) { f.texteRapport = ""; f.rapportMsg = "erreur"; } }
            else if (id === "enregistrer") { try { const r = JSON.parse(sortie); f.rapportMsg = r.ok ? "enregistre" : "erreur"; f.fichierRapport = r.nom; } catch (x) { f.rapportMsg = "erreur"; } }
        }
    }

    component Etiquette: Text { color: Qt.alpha(f.pal.texte, .62); font.pixelSize: 12; font.weight: Font.DemiBold; font.capitalization: Font.AllUppercase; font.letterSpacing: .6 }
    component Doux: Text { color: Qt.alpha(f.pal.texte, .72); wrapMode: Text.Wrap; Layout.fillWidth: true }
    component Pastille: Rectangle {
        property string etat: "ok"
        property int taille: 28
        implicitWidth: taille; implicitHeight: taille; radius: taille / 2
        color: Qt.alpha(f.couleur(etat), .18); border { width: 1.5; color: f.couleur(etat) }
        Text { anchors.centerIn: parent; text: f.signe(parent.etat); color: f.couleur(parent.etat); font.pixelSize: parent.taille * .52; font.weight: Font.Bold }
    }
    // Un fait sur la machine : un titre et une ou plusieurs lignes
    component Fait: Carte {
        id: fa
        property string titre
        property var lignes: []
        pal: f.pal
        Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
        implicitHeight: colF.implicitHeight + 32
        ColumnLayout { id: colF; anchors { fill: parent; margins: 16 } spacing: 4
            Etiquette { text: fa.titre; Layout.fillWidth: true }
            Repeater { model: fa.lignes
                Text { text: modelData; color: f.pal.texte; wrapMode: Text.Wrap; Layout.fillWidth: true; font.pixelSize: index === 0 ? 16 : 13; font.weight: index === 0 ? Font.DemiBold : Font.Normal; opacity: index === 0 ? 1 : .72 } }
        }
    }
    component Barre: Item {
        property real value: 0
        implicitHeight: 10
        Rectangle { anchors.fill: parent; radius: 5; color: Qt.alpha(f.pal.texte, .12) }
        Rectangle { radius: 5; height: parent.height; width: Math.max(height, parent.width * parent.value); color: parent.value > .85 ? f.pal.attention : f.pal.ok; Behavior on width { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } } }
    }

    ScrollView {
        anchors.fill: parent; contentWidth: availableWidth; clip: true
        ColumnLayout {
            width: f.width - 64; x: 32; spacing: 14
            Item { Layout.preferredHeight: 18 }
            RowLayout { spacing: 14; Layout.fillWidth: true
                IconImage { name: "tippos-monpc"; sourceSize: Qt.size(112, 112); Layout.preferredWidth: 52; Layout.preferredHeight: 52 }
                Text { text: f.title; color: f.pal.texte; font.pixelSize: 28; font.weight: Font.Bold; Layout.fillWidth: true }
            }
            Flow { Layout.fillWidth: true; spacing: 10
                Bouton { pal: f.pal; principal: f.onglet === 0; text: f.t("My PC", "Mon PC", "このPC"); onClicked: f.onglet = 0 }
                Bouton { pal: f.pal; principal: f.onglet === 1; text: f.t("Try", "Essayer", "試す"); onClicked: f.onglet = 1 }
                Bouton { pal: f.pal; principal: f.onglet === 2; text: f.t("Get help", "Demander de l'aide", "ヘルプを依頼"); onClicked: f.onglet = 2 }
            }

            // ===== Mon PC =====
            Carte { pal: f.pal; visible: f.onglet === 0; Layout.fillWidth: true; implicitHeight: ver.implicitHeight + 36
                border.color: f.verdict === "attente" ? Qt.alpha(f.pal.texte, .10) : f.couleur(f.verdict)
                RowLayout { id: ver; anchors { fill: parent; margins: 18 } spacing: 16
                    Pastille { etat: f.verdict === "attente" ? "inconnu" : f.verdict; taille: 48; visible: f.verdict !== "attente" }
                    ColumnLayout { spacing: 3; Layout.fillWidth: true
                        Text { Layout.fillWidth: true; wrapMode: Text.Wrap; color: f.pal.texte; font.pixelSize: 20; font.weight: Font.Bold
                            text: f.verdict === "attente" ? f.t("Taking a look…", "Je regarde…", "確認しています…")
                                : f.verdict === "ok" ? f.t("Everything looks fine", "Tout va bien", "すべて順調です")
                                : f.verdict === "regarder" ? f.t("Mostly fine, a few things to look at", "Presque tout va bien, quelques points à regarder", "ほぼ順調ですが、確認したい点があります")
                                : f.t("Something needs your attention", "Quelque chose demande ton attention", "対処が必要なものがあります") }
                        Doux { font.pixelSize: 13; visible: f.verdict !== "attente"
                            text: [f.nProbleme ? f.t("%1 to fix", "%1 à régler", "問題 %1 件").arg(f.nProbleme) : "", f.nRegarder ? f.t("%1 to look at", "%1 à regarder", "要確認 %1 件").arg(f.nRegarder) : "", f.nInconnu ? f.t("%1 I can't check", "%1 que je ne peux pas vérifier", "確認できない項目 %1 件").arg(f.nInconnu) : ""].filter(x => x).join(", ") || f.t("Everything I can check works.", "Tout ce que je peux vérifier marche.", "確認できる項目はすべて正常です。") }
                        Barre { visible: f.verdict === "attente"; Layout.fillWidth: true; value: 0.3
                            SequentialAnimation on value { running: f.verdict === "attente"; loops: Animation.Infinite; NumberAnimation { to: .9; duration: 1200 } NumberAnimation { to: .15; duration: 1200 } } }
                    }
                    Bouton { pal: f.pal; text: f.t("Check again", "Revérifier", "再チェック"); enabled: !f.charge; visible: f.verdict !== "attente"; onClicked: f.lire() }
                }
            }

            Etiquette { visible: f.onglet === 0 && f.resume !== null; text: f.t("Your machine", "Ta machine", "あなたのPC") }
            GridLayout { visible: f.onglet === 0 && f.resume !== null; columns: f.width > 640 ? 2 : 1; columnSpacing: 14; rowSpacing: 14; Layout.fillWidth: true
                Fait { titre: f.t("Processor", "Processeur", "プロセッサー"); lignes: f.resume ? [f.resume.cpu.nom, f.t("%1 cores, %2 threads", "%1 cœurs, %2 threads", "%1 コア、%2 スレッド").replace("%1", f.resume.cpu.coeurs).replace("%2", f.resume.cpu.threads)] : [] }
                Fait { titre: f.t("Memory", "Mémoire", "メモリ"); lignes: f.resume ? [f.resume.memoire_go + f.t(" GB", " Go", " GB")] : [] }
                Fait { titre: f.t("Graphics", "Graphique", "グラフィック")
                    lignes: { const r = []; if (f.resume) for (const g of f.resume.gpus) { r.push(g.nom || "?"); r.push(f.t("Driver in use: ", "Pilote utilisé : ", "使用中のドライバー: ") + (g.pilote || f.t("none", "aucun", "なし"))); } return r; } }
                Fait { titre: f.t("Screen", "Écran", "画面"); lignes: f.resume && f.resume.ecrans.length ? f.resume.ecrans.map(e => e.resolution + " · " + e.hz + " Hz") : [f.t("Not detected", "Non détecté", "検出できません")] }
                Fait { titre: f.t("Disks", "Disques", "ディスク")
                    lignes: { const r = []; if (f.resume) { for (const d of f.resume.disques) r.push(d.nom + " · " + (d.go >= 1000 ? (d.go / 1000).toFixed(d.go % 1000 ? 1 : 0) + f.t(" TB", " To", " TB") : d.go + f.t(" GB", " Go", " GB"))); r.push(f.t("%1 GB free out of %2 GB", "%1 Go libres sur %2 Go", "%2 GB 中 %1 GB 空き").replace("%1", f.resume.espace.libre_go).replace("%2", f.resume.espace.total_go)); } return r; } }
                Fait { titre: "TippOS"; lignes: f.resume ? ["TippOS " + f.resume.tippos, f.t("Linux kernel ", "Noyau Linux ", "Linux カーネル ") + f.resume.noyau].concat(f.resume.virtuel ? [f.t("Virtual machine", "Machine virtuelle", "仮想マシン")] : []) : [] }
            }

            Etiquette { visible: f.onglet === 0 && f.controles.length > 0; text: f.t("Is everything working?", "Est-ce que tout marche ?", "すべて動いていますか？") }
            Carte { pal: f.pal; visible: f.onglet === 0 && f.controles.length > 0; Layout.fillWidth: true; implicitHeight: liste.implicitHeight + 12
                ColumnLayout { id: liste; anchors { fill: parent; topMargin: 6; bottomMargin: 6; leftMargin: 18; rightMargin: 18 } spacing: 0
                    Repeater { model: f.triees
                        ColumnLayout { Layout.fillWidth: true; spacing: 0
                            Rectangle { visible: index > 0; Layout.fillWidth: true; Layout.preferredHeight: 1; color: Qt.alpha(f.pal.texte, .08) }
                            RowLayout { Layout.fillWidth: true; Layout.topMargin: 12; Layout.bottomMargin: 12; spacing: 14
                                Pastille { etat: modelData.etat; Layout.alignment: Qt.AlignTop }
                                ColumnLayout { Layout.fillWidth: true; spacing: 2
                                    Text { text: f.titreDe(modelData.id); color: f.pal.texte; font.weight: Font.DemiBold; font.pixelSize: 15; Layout.fillWidth: true; elide: Text.ElideRight }
                                    Doux { text: f.phrase(modelData); font.pixelSize: 13; color: Qt.alpha(f.pal.texte, modelData.etat === "absent" || modelData.etat === "inconnu" ? .6 : .78) }
                                }
                                Bouton { visible: !!modelData.action; Layout.alignment: Qt.AlignTop; pal: f.pal; principal: modelData.etat === "probleme"; text: f.libelleAction(modelData.action || ""); implicitHeight: 36; onClicked: f.agir(modelData) }
                            }
                        }
                    }
                }
            }

            // ===== Essayer =====
            Doux { visible: f.onglet === 1; text: f.t("Quick tests to be sure it really works. Nothing is recorded or kept.", "De petits essais pour être sûr que ça marche vraiment. Rien n'est enregistré ni gardé.", "実際に動くか確かめる簡単なテストです。録音や保存は一切しません。") }

            Carte { pal: f.pal; visible: f.onglet === 1; Layout.fillWidth: true; implicitHeight: cSon.implicitHeight + 36
                ColumnLayout { id: cSon; anchors { fill: parent; margins: 18 } spacing: 10
                    Text { text: f.t("Sound", "Son", "サウンド"); color: f.pal.texte; font.pixelSize: 18; font.weight: Font.Bold }
                    Doux { text: f.t("You should hear a short sound on the left, then another on the right.", "Tu dois entendre un petit son à gauche, puis un autre à droite.", "左で短い音、続いて右で別の音が聞こえるはずです。") }
                    RowLayout { spacing: 14
                        Rectangle { width: 46; height: 46; radius: 23; color: Qt.alpha(f.pal.accent, f.cote === "g" ? .9 : .12); border { width: 1; color: Qt.alpha(f.pal.texte, .2) }
                            Text { anchors.centerIn: parent; text: f.t("L", "G", "左"); color: f.cote === "g" ? "white" : f.pal.texte; font.weight: Font.Bold } Behavior on color { ColorAnimation { duration: 80 } } }
                        Bouton { pal: f.pal; principal: true; enabled: !f.joue; text: f.joue ? f.t("Playing…", "Lecture…", "再生中…") : f.t("Play a sound", "Jouer un son", "音を鳴らす"); onClicked: f.jouer() }
                        Rectangle { width: 46; height: 46; radius: 23; color: Qt.alpha(f.pal.accent, f.cote === "d" ? .9 : .12); border { width: 1; color: Qt.alpha(f.pal.texte, .2) }
                            Text { anchors.centerIn: parent; text: f.t("R", "D", "右"); color: f.cote === "d" ? "white" : f.pal.texte; font.weight: Font.Bold } }
                    }
                    Text { visible: f.sonMsg !== ""; Layout.fillWidth: true; wrapMode: Text.Wrap; font.weight: Font.DemiBold; color: f.sonMsg === "ok" ? f.pal.ok : f.pal.alerte
                        text: f.sonMsg === "ok" ? f.t("Heard nothing? Turn up the volume or check the sound settings.", "Rien entendu ? Monte le volume ou regarde les réglages du son.", "聞こえない場合は、音量を上げるかサウンド設定を確認してください。") : f.t("I couldn't play the sound. Check the sound settings.", "Je n'ai pas pu jouer le son. Regarde les réglages du son.", "音を再生できませんでした。サウンド設定を確認してください。") }
                    Bouton { visible: f.sonMsg !== ""; pal: f.pal; text: f.t("Sound settings", "Réglages du son", "サウンド設定"); onClicked: f.agir({ action: "son" }) }
                }
            }

            Carte { pal: f.pal; visible: f.onglet === 1; Layout.fillWidth: true; implicitHeight: cMicro.implicitHeight + 36
                ColumnLayout { id: cMicro; anchors { fill: parent; margins: 18 } spacing: 10
                    Text { text: f.t("Microphone", "Micro", "マイク"); color: f.pal.texte; font.pixelSize: 18; font.weight: Font.Bold }
                    Doux { text: f.t("Say a few words: the bar should move. What you say is not recorded.", "Dis quelques mots : la barre doit bouger. Ce que tu dis n'est pas enregistré.", "何か話してください。バーが動くはずです。話した内容は録音されません。") }
                    Barre { Layout.fillWidth: true; value: f.niveau / 100 }
                    Bouton { pal: f.pal; principal: !f.ecoute; text: f.ecoute ? f.t("Stop listening", "Arrêter d'écouter", "聞き取りを止める") : f.t("Listen", "Écouter", "聞き取る"); onClicked: f.basculerEcoute() }
                    Text { visible: f.microMsg === "erreur"; Layout.fillWidth: true; wrapMode: Text.Wrap; font.weight: Font.DemiBold; color: f.pal.alerte
                        text: f.t("I couldn't listen to the microphone. It may be muted or missing.", "Je n'ai pas pu écouter le micro. Il est peut-être coupé ou absent.", "マイクを聞き取れませんでした。ミュートか、接続されていない可能性があります。") }
                }
            }

            Carte { pal: f.pal; visible: f.onglet === 1; Layout.fillWidth: true; implicitHeight: cCam.implicitHeight + 36
                ColumnLayout { id: cCam; anchors { fill: parent; margins: 18 } spacing: 10
                    Text { text: f.t("Webcam", "Webcam", "Webカメラ"); color: f.pal.texte; font.pixelSize: 18; font.weight: Font.Bold }
                    Doux { text: f.t("A live preview, only on your screen. Nothing is recorded.", "Un aperçu en direct, seulement sur ton écran. Rien n'est enregistré.", "画面上だけのライブプレビューです。録画はしません。") }
                    Rectangle { visible: f.apercu !== null || f.demo && f.onglet === 1; Layout.fillWidth: true; Layout.preferredHeight: 220; radius: 14; color: Qt.alpha(f.pal.texte, .10); clip: true
                        Item { id: zoneVideo; anchors.fill: parent }
                        Text { visible: f.apercu === null; anchors.centerIn: parent; text: f.t("(preview)", "(aperçu)", "(プレビュー)"); color: Qt.alpha(f.pal.texte, .5) } }
                    Bouton { pal: f.pal; principal: f.apercu === null; text: f.apercu ? f.t("Stop the preview", "Arrêter l'aperçu", "プレビューを止める") : f.t("Show the preview", "Voir l'aperçu", "プレビューを表示"); onClicked: f.basculerApercu() }
                    Text { visible: f.webcamMsg !== ""; Layout.fillWidth: true; wrapMode: Text.Wrap; font.weight: Font.DemiBold; color: f.pal.alerte
                        text: f.webcamMsg === "aucune_appli" ? f.t("I couldn't show it here and no camera app is installed.", "Je n'ai pas pu l'afficher ici et aucune appli de caméra n'est installée.", "ここで表示できず、カメラアプリも入っていません。") : f.t("The webcam doesn't answer. Is it plugged in, or blocked by a switch on your PC?", "La webcam ne répond pas. Est-elle branchée, ou bloquée par un interrupteur de ton PC ?", "Webカメラが応答しません。接続されているか、PCのスイッチでブロックされていないか確認してください。") }
                }
            }

            Carte { pal: f.pal; visible: f.onglet === 1; Layout.fillWidth: true; implicitHeight: cClav.implicitHeight + 36
                ColumnLayout { id: cClav; anchors { fill: parent; margins: 18 } spacing: 10
                    Text { text: f.t("Keyboard", "Clavier", "キーボード"); color: f.pal.texte; font.pixelSize: 18; font.weight: Font.Bold }
                    Doux { text: f.t("Click the box, then press keys: each one should show up. A key that doesn't appear is not working.", "Clique dans le cadre, puis appuie sur des touches : chacune doit s'afficher. Une touche qui n'apparaît pas ne marche pas.", "枠をクリックしてからキーを押してください。押したキーが表示されるはずです。表示されないキーは動いていません。") }
                    Rectangle { id: zoneClavier; Layout.fillWidth: true; Layout.preferredHeight: 110; radius: 14; color: Qt.alpha(f.pal.texte, .06); border { width: activeFocus ? 2 : 1; color: activeFocus ? f.pal.accent : Qt.alpha(f.pal.texte, .14) }
                        activeFocusOnTab: true
                        Keys.onPressed: (e) => { f.touchePressee(e); e.accepted = true; }
                        Keys.onReleased: (e) => { f.toucheRelachee(e); e.accepted = true; }
                        MouseArea { anchors.fill: parent; onClicked: zoneClavier.forceActiveFocus() }
                        Text { visible: f.touches.length === 0; anchors.centerIn: parent; width: parent.width - 24; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; color: Qt.alpha(f.pal.texte, .55)
                            text: zoneClavier.activeFocus ? f.t("Press any key…", "Appuie sur une touche…", "キーを押してください…") : f.t("Click here first", "Clique ici d'abord", "最初にここをクリック") }
                        Flow { anchors { fill: parent; margins: 12 } spacing: 8
                            Repeater { model: f.touches
                                Rectangle { height: 34; width: Math.max(34, lab.implicitWidth + 20); radius: 8; color: f.tenues[modelData] ? f.pal.accent : Qt.alpha(f.pal.texte, .12); border { width: 1; color: Qt.alpha(f.pal.texte, .18) }
                                    Text { id: lab; anchors.centerIn: parent; text: modelData; color: f.tenues[modelData] ? "white" : f.pal.texte; font.weight: Font.DemiBold } } }
                        }
                    }
                    Bouton { visible: f.touches.length > 0; pal: f.pal; text: f.t("Clear", "Effacer", "クリア"); onClicked: { f.touches = []; f.tenues = ({}); zoneClavier.forceActiveFocus(); } }
                }
            }

            // ===== Rapport =====
            Carte { pal: f.pal; visible: f.onglet === 2; Layout.fillWidth: true; implicitHeight: cRap.implicitHeight + 36
                ColumnLayout { id: cRap; anchors { fill: parent; margins: 18 } spacing: 10
                    Text { text: f.t("Ask for help", "Demander de l'aide", "ヘルプを依頼"); color: f.pal.texte; font.pixelSize: 18; font.weight: Font.Bold }
                    Doux { text: f.t("This makes a text that describes your PC and what works. You can copy it or save it, then send it to whoever helps you. Nothing is sent by TippOS.", "Ça fabrique un texte qui décrit ton PC et ce qui marche. Tu peux le copier ou l'enregistrer, puis l'envoyer à la personne qui t'aide. TippOS n'envoie rien.", "PCの構成と動作状況を説明するテキストを作ります。コピーまたは保存して、助けてくれる人に送ってください。TippOS が自動で送信することはありません。") }
                    Doux { font.pixelSize: 13; text: f.t("Always removed: your user name, your computer's name, IP and MAC addresses, serial numbers, identifiers, Wi-Fi network names and personal folders. Read it before you share it.", "Toujours retiré : ton nom d'utilisateur, le nom de ta machine, les adresses IP et MAC, les numéros de série, les identifiants, les noms de réseaux Wi-Fi et tes dossiers personnels. Relis-le avant de le partager.", "常に削除されるもの: ユーザー名、コンピューター名、IPアドレスとMACアドレス、シリアル番号、識別子、Wi-Fiネットワーク名、個人用フォルダー。共有する前に必ず読み返してください。") }
                    Bouton { pal: f.pal; principal: f.texteRapport === ""; enabled: !f.rapportEnCours && f.controles.length > 0; text: f.rapportEnCours ? f.t("Preparing…", "Préparation…", "準備中…") : f.texteRapport === "" ? f.t("Prepare the report", "Préparer le rapport", "レポートを作成") : f.t("Prepare it again", "Le refaire", "作り直す"); onClicked: f.preparer() }
                }
            }
            Carte { pal: f.pal; visible: f.onglet === 2 && f.texteRapport !== ""; Layout.fillWidth: true; implicitHeight: cTxt.implicitHeight + 36
                ColumnLayout { id: cTxt; anchors { fill: parent; margins: 18 } spacing: 10
                    Etiquette { text: f.t("This is exactly what will be copied", "Voici exactement ce qui sera copié", "コピーされる内容そのままです") }
                    TextArea { id: zoneRapport; Layout.fillWidth: true; text: f.texteRapport; readOnly: true; selectByMouse: true; wrapMode: TextEdit.Wrap; color: f.pal.texte; font.family: "monospace"; font.pixelSize: 12; padding: 12
                        background: Rectangle { radius: 12; color: Qt.alpha(f.pal.texte, .06); border { width: 1; color: Qt.alpha(f.pal.texte, .12) } } }
                    Flow { Layout.fillWidth: true; spacing: 10
                        Bouton { pal: f.pal; principal: true; text: f.t("Copy", "Copier", "コピー"); onClicked: f.copier() }
                        Bouton { pal: f.pal; text: f.t("Save to Documents", "Enregistrer dans Documents", "ドキュメントに保存"); onClicked: f.enregistrer() }
                    }
                    Text { visible: f.rapportMsg !== ""; Layout.fillWidth: true; wrapMode: Text.Wrap; font.weight: Font.DemiBold; color: f.rapportMsg === "erreur" ? f.pal.alerte : f.pal.ok
                        text: f.rapportMsg === "copie" ? f.t("Copied. You can paste it into a message.", "Copié. Tu peux le coller dans un message.", "コピーしました。メッセージに貼り付けられます。")
                            : f.rapportMsg === "enregistre" ? f.t("Saved in Documents as ", "Enregistré dans Documents sous le nom ", "ドキュメントに保存しました: ") + f.fichierRapport
                            : f.t("That didn't work. Try again.", "Ça n'a pas marché. Réessaie.", "うまくいきませんでした。もう一度お試しください。") }
                }
            }
            Text { visible: f.onglet === 2 && f.rapportMsg === "erreur" && f.texteRapport === ""; Layout.fillWidth: true; wrapMode: Text.Wrap; color: f.pal.alerte; font.weight: Font.DemiBold
                text: f.t("I couldn't prepare the report. Try again in a moment.", "Je n'ai pas pu préparer le rapport. Réessaie dans un instant.", "レポートを作成できませんでした。しばらくしてからもう一度お試しください。") }
            Item { Layout.preferredHeight: 18 }
        }
    }
}
