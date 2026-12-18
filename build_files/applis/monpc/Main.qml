import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import QtQuick.Controls.impl

ApplicationWindow {
    id: f
    visible: true
    width: 760; height: 800; minimumWidth: 620; minimumHeight: 560
    title: t("My PC", "Mon PC", "このPC")
    SystemPalette { id: systeme }
    readonly property bool sombre: systeme.window.hslLightness < .5
    readonly property var pal: ({ texte: systeme.windowText, accent: "#4f7cff", fond: systeme.window, ok: sombre ? "#3ddc97" : "#0b7a4b", alerte: sombre ? "#ff7b7b" : "#c22f2f", attention: sombre ? "#ffb454" : "#a85d00" })
    color: "transparent"; background: Rectangle { color: Qt.alpha(systeme.window, .80) }      // jamais dans color : Qt y oublie de doser la teinte, et la page devenait plus claire que la barre de titre
    font.family: Qt.application.font.family; font.weight: Font.Medium; font.pixelSize: 14

    readonly property int l: Qt.locale().name.startsWith("fr") ? 1 : Qt.locale().name.startsWith("ja") ? 2 : 0
    function t(en, fr, ja) { return l === 1 ? fr : l === 2 ? ja : en; }
    function arg(n) { const i = Qt.application.arguments.indexOf(n); return i > 0 ? Qt.application.arguments[i + 1] : ""; }
    readonly property string demo: arg("--demo")
    readonly property string outil: "/usr/libexec/tippos/monpc"

    property int onglet: 0                       // 0 : ma machine, 1 : essayer, 2 : rapport
    property var resume: null
    property var controles: []
    property var scanners: []                    // scanners vus par `scanimage -L` (aucune pilote à installer)
    property bool skanpage: false
    property string scanEtat: ""                 // "", "cherche", "installe", "erreur"
    property string telMsg: ""                   // "", "ouvert", "absent"
    property bool charge: false                  // contrôles en cours
    // essayer
    property bool joue: false
    property string cote: ""
    property string jeuMsg: ""                   // "", "ok" (version jeu prête au redémarrage), "erreur"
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
        scanEtat = "cherche"; Systeme.executer("scanner", [outil, "scanner"]);
    }

    Component.onCompleted: {
        Systeme.verre(f);
        if (demo) { cas(demo); if (arg("--capture")) minuteur.start(); if (demo.startsWith("scanner")) bas.start(); } else lire();
    }
    Timer { id: bas; interval: 600; onTriggered: page.contentY = Math.max(0, page.contentHeight - page.height) }
    Timer { id: minuteur; interval: 1500; onTriggered: { Systeme.capturer(f, f.arg("--capture")); Qt.quit(); } }

    // ---------- fausses données pour --demo ----------
    function cas(c) {
        const tout = [ct("gpu", "ok", "bon", "nvidia"), ct("3d", "ok", "bonne", "NVIDIA"), ct("son", "ok", "bon", 1), ct("micro", "ok", "bon", 1), ct("webcam", "ok", "bonne", 1, "essayer:webcam"),
            ct("wifi", "ok", "connecte"), ct("bluetooth", "ok", "allume"), ct("espace", "ok", "bon", { libre_go: 612, total_go: 930, pct: 66 }), ct("disques", "ok", "bon", 2),
            ct("temperatures", "ok", "bon", { max: { cpu: 52, gpu: 47, disque: 41 }, chaud: null }), ct("batterie", "absent", "aucune"), ct("maj", "ok", "rien"), ct("secureboot", "ok", "actif"), ct("manette", "ok", "presente")];
        resume = { cpu: { nom: "AMD Ryzen 7 5800X", coeurs: 8, threads: 16, virtuel: false }, memoire_go: 32,
            gpus: [{ nom: "NVIDIA GeForce RTX 4070", pilote: "nvidia", virtuel: false }], disques: [{ nom: "Disque NVMe 1 To", go: 1000, genre: "nvme" }, { nom: "Disque dur 2 To", go: 2000, genre: "hdd" }],
            espace: { libre_go: 612, total_go: 930 }, ecrans: [{ resolution: "2560×1440", hz: 165 }], tippos: "1.5.0", noyau: "6.17.7", virtuel: false, portable: false };
        controles = tout; charge = false; onglet = 0; scanners = []; skanpage = false; scanEtat = "";
        if (c === "scanner") scanners = ["Epson XP-5100"];
        else if (c === "scanner2") { scanners = ["Epson XP-5100", "HP Envy 6000"]; skanpage = true; }
        if (c === "alerte") {
            controles = [ct("gpu", "regarder", "libre", "nouveau", "versions"), ct("3d", "regarder", "logiciel"), ct("son", "regarder", "coupe", null, "corriger:son"), ct("micro", "absent", "aucun"), ct("webcam", "absent", "aucune"),
                ct("wifi", "regarder", "coupe", null, "corriger:wifi"), ct("bluetooth", "inconnu", "service"), ct("espace", "probleme", "plein", { libre_go: 1.4, total_go: 250, pct: 1 }, "liberer"),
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
        "gpu.virtuel": ["This is a virtual machine: the graphics card is simulated.", "C’est une machine virtuelle : la carte graphique est simulée.", "仮想マシンなので、グラフィックカードはエミュレートされています。"],
        "gpu.libre": ["Your graphics card uses the free driver (%1), which is slower in games. Check that the NVIDIA version of TippOS is installed.", "Ta carte graphique utilise le pilote libre (%1), plus lent dans les jeux. Vérifie que la version de TippOS pour NVIDIA est installée.", "グラフィックカードはフリーのドライバー (%1) を使っており、ゲームでは遅くなります。NVIDIA 版の TippOS が入っているか確認してください。"],
        "gpu.sans_pilote": ["No driver is loaded for your graphics card: the screen works, but slowly, and games will struggle.", "Aucun pilote n’est chargé pour ta carte graphique : l’écran marche, mais lentement, et les jeux auront du mal.", "グラフィックカードのドライバーが読み込まれていません。画面は表示されますが遅く、ゲームは苦戦します。"],
        "gpu.reserve": ["The graphics card is set aside for a virtual machine.", "La carte graphique est réservée à une machine virtuelle.", "グラフィックカードは仮想マシン用に確保されています。"],
        "gpu.autre": ["The driver in use (%1) is not one I know, so I can’t judge it.", "Le pilote utilisé (%1) ne m’est pas connu, je ne peux pas en juger.", "使用中のドライバー (%1) は不明なため、判断できません。"],
        "gpu.aucune_carte": ["I couldn’t find your graphics card.", "Je n’ai pas trouvé ta carte graphique.", "グラフィックカードが見つかりませんでした。"],
        "3d.bonne": ["3D runs on the graphics card (%1).", "La 3D tourne sur la carte graphique (%1).", "3Dはグラフィックカード (%1) で動いています。"],
        "3d.vm": ["In a virtual machine, 3D is simulated: that’s normal.", "Dans une machine virtuelle, la 3D est simulée : c’est normal.", "仮想マシンでは3Dはエミュレートされます。これは正常です。"],
        "3d.logiciel": ["3D only runs in software: games will be slow. An old card or a missing driver can cause this.", "La 3D ne tourne qu’avec le processeur : les jeux seront lents. Une carte ancienne ou un pilote absent peut en être la cause.", "3Dがプロセッサーだけで動いており、ゲームは遅くなります。古いカードやドライバーの不足が原因かもしれません。"],
        "3d.aucun_vulkan": ["No Vulkan graphics card found: games that use it won’t run well.", "Aucune carte compatible Vulkan trouvée : les jeux qui l’utilisent tourneront mal.", "Vulkan対応のグラフィックカードが見つかりません。Vulkanを使うゲームはうまく動きません。"],
        "3d.sans_outil": ["I can’t check Vulkan on this PC.", "Je ne peux pas vérifier Vulkan sur ce PC.", "このPCではVulkanを確認できません。"],
        "son.bon": ["A sound output is ready.", "Une sortie son est prête.", "音声出力の準備ができています。"],
        "son.aucune": ["No sound output found. If your PC has speakers or a headphone jack, look in the sound settings.", "Aucune sortie son trouvée. Si ton PC a des haut-parleurs ou une prise casque, regarde dans les réglages du son.", "音声出力が見つかりません。スピーカーやヘッドホン端子があるなら、サウンド設定を確認してください。"],
        "son.coupe": ["The sound is muted.", "Le son est coupé.", "音がミュートになっています。"],
        "son.service": ["I can’t reach the sound system right now.", "Je n’arrive pas à joindre le système de son pour l’instant.", "今はサウンドシステムに接続できません。"],
        "micro.bon": ["A microphone is ready.", "Un micro est prêt.", "マイクの準備ができています。"],
        "micro.aucun": ["No microphone found. Not a problem if you don’t need one.", "Aucun micro trouvé. Pas un problème si tu n’en as pas besoin.", "マイクが見つかりません。必要なければ問題ありません。"],
        "micro.coupe": ["The microphone is muted.", "Le micro est coupé.", "マイクがミュートになっています。"],
        "micro.service": ["I can’t reach the sound system right now.", "Je n’arrive pas à joindre le système de son pour l’instant.", "今はサウンドシステムに接続できません。"],
        "webcam.bonne": ["A webcam is ready.", "Une webcam est prête.", "Webカメラの準備ができています。"],
        "webcam.aucune": ["No webcam found. Not a problem if you don’t need one.", "Aucune webcam trouvée. Pas un problème si tu n’en as pas besoin.", "Webカメラが見つかりません。必要なければ問題ありません。"],
        "webcam.acces": ["A webcam is there, but your account isn’t allowed to use it.", "Une webcam est là, mais ton compte n’a pas le droit de s’en servir.", "Webカメラはありますが、このアカウントでは使えません。"],
        "wifi.connecte": ["Connected to Wi-Fi.", "Connecté en Wi-Fi.", "Wi-Fiに接続しています。"],
        "wifi.aucun": ["No Wi-Fi card on this PC. Not a problem: a network cable works.", "Pas de carte Wi-Fi sur ce PC. Pas un problème : un câble réseau fonctionne.", "このPCにはWi-Fiカードがありません。LANケーブルを使えば問題ありません。"],
        "wifi.coupe": ["Wi-Fi is turned off.", "Le Wi-Fi est coupé.", "Wi-Fiがオフになっています。"],
        "wifi.indisponible": ["Wi-Fi isn’t available. A switch or key on your PC may have turned it off.", "Le Wi-Fi n’est pas disponible. Un interrupteur ou une touche de ton PC l’a peut-être coupé.", "Wi-Fiが利用できません。PCのスイッチやキーでオフになっているかもしれません。"],
        "wifi.libre": ["Wi-Fi isn’t used right now: you’re on a cable.", "Le Wi-Fi n’est pas utilisé en ce moment : tu es sur câble.", "今はWi-Fiを使っていません。有線で接続しています。"],
        "wifi.deconnecte": ["Wi-Fi isn’t connected to a network.", "Le Wi-Fi n’est connecté à aucun réseau.", "Wi-Fiはどのネットワークにも接続されていません。"],
        "wifi.service": ["I can’t check the network right now.", "Je ne peux pas vérifier le réseau pour l’instant.", "今はネットワークを確認できません。"],
        "bluetooth.allume": ["Bluetooth is on.", "Le Bluetooth est activé.", "Bluetoothはオンです。"],
        "bluetooth.aucun": ["No Bluetooth on this PC. Not a problem.", "Pas de Bluetooth sur ce PC. Pas un problème.", "このPCにはBluetoothがありません。問題ありません。"],
        "bluetooth.eteint": ["Bluetooth is off.", "Le Bluetooth est éteint.", "Bluetoothはオフです。"],
        "bluetooth.service": ["I can’t check Bluetooth right now.", "Je ne peux pas vérifier le Bluetooth pour l’instant.", "今はBluetoothを確認できません。"],
        "espace.bon": ["%1 GB free out of %2 GB.", "%1 Go libres sur %2 Go.", "%2 GB 中 %1 GB が空いています。"],
        "espace.plein": ["Only %1 GB free out of %2 GB. Free some space soon.", "Plus que %1 Go libres sur %2 Go. Fais de la place bientôt.", "%2 GB 中、空きは %1 GB だけです。早めに空きを作りましょう。"],
        "espace.sans_mesure": ["I can’t measure the free space.", "Je ne peux pas mesurer la place libre.", "空き容量を測定できません。"],
        "disques.bon": ["The disks report no problem.", "Les disques ne signalent aucun problème.", "ディスクに問題は報告されていません。"],
        "disques.echec": ["A disk says it is failing (%1). Back up your files now.", "Un disque annonce qu’il va lâcher (%1). Sauvegarde tes fichiers maintenant.", "ディスク (%1) が故障しかけていると報告しています。今すぐファイルをバックアップしてください。"],
        "disques.secteurs": ["A disk has damaged areas (%1). Back up your files and keep an eye on it.", "Un disque a des zones abîmées (%1). Sauvegarde tes fichiers et surveille-le.", "ディスク (%1) に損傷した領域があります。ファイルをバックアップして様子を見てください。"],
        "disques.alerte": ["A disk reports a warning (%1). Back up your files.", "Un disque signale une alerte (%1). Sauvegarde tes fichiers.", "ディスク (%1) が警告を出しています。ファイルをバックアップしてください。"],
        "disques.reserve": ["A disk (%1) is almost out of spare cells. Back up your files.", "Un disque (%1) n’a presque plus de réserve. Sauvegarde tes fichiers.", "ディスク (%1) の予備領域がほとんどありません。ファイルをバックアップしてください。"],
        "disques.usure": ["A disk (%1) has reached its planned lifetime. It may still work for a while: back up your files.", "Un disque (%1) a atteint sa durée de vie prévue. Il peut encore tenir un moment : sauvegarde tes fichiers.", "ディスク (%1) は想定寿命に達しました。まだ動く可能性はありますが、バックアップしてください。"],
        "disques.temperature": ["A disk is running hot (%1).", "Un disque chauffe (%1).", "ディスク (%1) が高温になっています。"],
        "disques.jamais_lu": ["I can’t read the disks' health without an administrator, so I don’t know.", "Je ne peux pas lire la santé des disques sans administrateur, donc je ne sais pas.", "管理者権限なしではディスクの状態を読めないため、わかりません。"],
        "disques.desactive": ["The disk doesn’t report its health, so I don’t know.", "Le disque ne donne pas sa santé, donc je ne sais pas.", "ディスクが状態を報告しないため、わかりません。"],
        "disques.non_supporte": ["The disk doesn’t report its health, so I don’t know.", "Le disque ne donne pas sa santé, donc je ne sais pas.", "ディスクが状態を報告しないため、わかりません。"],
        "disques.indisponible": ["I can’t reach the disk service right now, so I don’t know.", "Je n’arrive pas à joindre le service des disques, donc je ne sais pas.", "ディスクのサービスに接続できないため、わかりません。"],
        "disques.aucun": ["No disk reports its health here. That’s normal for a virtual machine or a USB drive.", "Aucun disque ne donne sa santé ici. C’est normal pour une machine virtuelle ou une clé USB.", "ここではディスクの状態を報告するものがありません。仮想マシンやUSBメモリでは普通のことです。"],
        "temperatures.bon": ["Everything is cool (%1).", "Tout est au frais (%1).", "温度は問題ありません (%1)。"],
        "temperatures.chaud": ["Something is hot right now (%1). Check that the vents are clear.", "Quelque chose chauffe en ce moment (%1). Vérifie que les aérations sont dégagées.", "今、高温になっている部分があります (%1)。通気口がふさがれていないか確認してください。"],
        "temperatures.aucun_capteur": ["I can’t read temperatures on this PC.", "Je ne peux pas lire les températures sur ce PC.", "このPCでは温度を読み取れません。"],
        "batterie.bonne": ["The battery is in good shape (%1% worn).", "La batterie est en bon état (usée à %1 %).", "バッテリーは良好です (劣化 %1%)。"],
        "batterie.usee": ["The battery has lost %1% of its capacity.", "La batterie a perdu %1 % de sa capacité.", "バッテリーの容量が %1% 減っています。"],
        "batterie.invisible": ["This looks like a laptop, but I can’t see a battery, so I don’t know.", "On dirait un portable, mais je ne vois pas de batterie, donc je ne sais pas.", "ノートPCのようですがバッテリーが見えないため、わかりません。"],
        "batterie.aucune": ["No battery: normal for a desktop PC.", "Pas de batterie : normal pour un PC de bureau.", "バッテリーなし。デスクトップPCでは普通のことです。"],
        "batterie.sans_mesure": ["The battery doesn’t report its wear, so I don’t know.", "La batterie ne donne pas son usure, donc je ne sais pas.", "バッテリーが劣化度を報告しないため、わかりません。"],
        "maj.rien": ["Nothing is waiting.", "Rien n’est en attente.", "待機中のアップデートはありません。"],
        "maj.attente": ["An update is ready. It will apply when you restart.", "Une mise à jour est prête. Elle s’appliquera au redémarrage.", "アップデートの準備ができています。再起動すると適用されます。"],
        "maj.illisible": ["I can’t tell if an update is waiting.", "Je ne peux pas savoir si une mise à jour attend.", "アップデートがあるかどうか判断できません。"],
        "secureboot.actif": ["Secure Boot is on.", "Secure Boot est activé.", "セキュアブートはオンです。"],
        "secureboot.inactif-jeu": ["Secure Boot is off, so the full gaming version of TippOS can run (Xbox wireless dongle, racing wheels, handheld consoles). Switch to it: it starts at the next restart, and the current version stays as a fallback.", "Secure Boot est désactivé : la version jeu complète de TippOS peut démarrer (dongle Xbox sans fil, volants, consoles portables). Passe dessus : elle démarre au prochain redémarrage, et la version actuelle reste en secours.", "Secure Boot がオフなので、ゲーム向けの完全版 TippOS（Xbox ワイヤレスアダプター、レーシングホイール、携帯ゲーム機）が使えます。切り替えると次回の再起動から始まり、今の版は予備として残ります。"],
        "secureboot.inactif": ["Secure Boot is off. Nothing wrong with that.", "Secure Boot est désactivé. Il n’y a rien d’anormal.", "セキュアブートはオフです。問題ありません。"],
        "secureboot.bios": ["This PC starts in classic BIOS mode: Secure Boot doesn’t exist there.", "Ce PC démarre en mode BIOS classique : Secure Boot n’existe pas.", "このPCは従来のBIOSモードで起動します。セキュアブートはありません。"],
        "secureboot.illisible": ["I can’t read the Secure Boot state.", "Je n’arrive pas à lire l’état de Secure Boot.", "セキュアブートの状態を読み取れません。"],
        "manette.presente": ["A controller is connected.", "Une manette est branchée.", "コントローラーが接続されています。"],
        "manette.aucune": ["No controller. Not a problem: plug one in when you want to play.", "Pas de manette. Pas un problème : branches-en une quand tu veux jouer.", "コントローラーはありません。遊ぶときに接続すれば問題ありません。"] })

    // En une ligne dans la liste, quand il n'y a rien à faire ; la phrase entière est au survol et dans le rapport
    readonly property var courts: ({
        "gpu.bon": ["Right for your card (%1)", "Adapté à ta carte (%1)", "カードに適しています (%1)"], "gpu.virtuel": ["Simulated by the virtual machine", "Simulé par la machine virtuelle", "仮想マシンによるエミュレート"],
        "gpu.reserve": ["Set aside for a virtual machine", "Carte réservée à une machine virtuelle", "仮想マシン用に確保"], "gpu.autre": ["Unknown driver (%1)", "Pilote inconnu (%1)", "不明なドライバー (%1)"], "gpu.aucune_carte": ["Graphics card not found", "Carte graphique introuvable", "グラフィックカードが見つかりません"],
        "3d.bonne": ["Active on the graphics card", "Active sur la carte graphique", "グラフィックカードで動作中"], "3d.vm": ["Simulated by the virtual machine", "Simulée par la machine virtuelle", "仮想マシンによるエミュレート"], "3d.sans_outil": ["Can’t be checked here", "Vérification impossible ici", "確認できません"],
        "son.bon": ["Ready", "Prêt", "準備完了"], "son.service": ["Doesn’t answer right now", "Ne répond pas pour l’instant", "現在応答がありません"],
        "micro.bon": ["Ready", "Prêt", "準備完了"], "micro.aucun": ["None on this PC", "Aucun sur ce PC", "このPCにはありません"], "micro.service": ["Doesn’t answer right now", "Ne répond pas pour l’instant", "現在応答がありません"],
        "webcam.bonne": ["Ready", "Prête", "準備完了"], "webcam.aucune": ["None on this PC", "Aucune sur ce PC", "このPCにはありません"],
        "wifi.connecte": ["Connected", "Connecté", "接続済み"], "wifi.aucun": ["No Wi-Fi card, a cable works", "Pas de carte Wi-Fi, le câble suffit", "Wi-Fiカードなし（有線は使えます）"], "wifi.libre": ["Unused, you’re on a cable", "Inutilisé, tu es sur câble", "未使用（有線で接続中）"], "wifi.service": ["Can’t be checked right now", "Vérification impossible pour l’instant", "現在確認できません"],
        "bluetooth.allume": ["On", "Activé", "オン"], "bluetooth.aucun": ["None on this PC", "Absent de ce PC", "このPCにはありません"], "bluetooth.service": ["Can’t be checked right now", "Vérification impossible pour l’instant", "現在確認できません"],
        "espace.bon": ["%1 GB free out of %2 GB", "%1 Go libres sur %2 Go", "空き %1 GB / %2 GB"], "espace.sans_mesure": ["Can’t be measured", "Mesure impossible", "測定できません"],
        "disques.bon": ["No problem reported", "Aucun problème signalé", "問題なし"], "disques.jamais_lu": ["Can’t be read without an administrator", "Illisible sans administrateur", "管理者権限が必要です"], "disques.desactive": ["Not reported by the disk", "Le disque ne la donne pas", "ディスクが報告していません"],
        "disques.non_supporte": ["Not reported by the disk", "Le disque ne la donne pas", "ディスクが報告していません"], "disques.indisponible": ["Can’t be checked right now", "Vérification impossible pour l’instant", "現在確認できません"], "disques.aucun": ["Not reported, that’s normal here", "Non communiquée, c’est normal ici", "報告なし（ここでは正常）"],
        "temperatures.bon": ["Normal", "Normales", "正常"], "temperatures.aucun_capteur": ["Can’t be read on this PC", "Illisibles sur ce PC", "このPCでは読み取れません"],
        "batterie.bonne": ["In good shape, %1% worn", "En bon état, usée à %1 %", "良好（劣化 %1%）"], "batterie.invisible": ["Not found", "Introuvable", "見つかりません"], "batterie.aucune": ["None, normal for a desktop PC", "Aucune, normal pour un PC de bureau", "なし（デスクトップPCでは正常）"], "batterie.sans_mesure": ["Doesn’t report its wear", "Ne donne pas son usure", "劣化度の報告なし"],
        "maj.rien": ["Nothing is waiting", "Rien en attente", "待機中の更新なし"], "maj.illisible": ["Can’t be checked right now", "Vérification impossible pour l’instant", "現在確認できません"],
        "secureboot.actif": ["On", "Activé", "オン"], "secureboot.inactif-jeu": ["Off: gaming version available", "Désactivé : version jeu disponible", "オフ：ゲーム向け版に切り替え可"], "secureboot.inactif": ["Off, nothing wrong with that", "Désactivé, rien d’anormal", "オフ（問題ありません）"], "secureboot.bios": ["Not available in classic BIOS mode", "N’existe pas en mode BIOS classique", "従来のBIOSモードでは利用不可"], "secureboot.illisible": ["Can’t be read", "Illisible", "読み取れません"],
        "manette.presente": ["Connected", "Branchée", "接続済み"], "manette.aucune": ["None connected", "Aucune branchée", "接続なし"] })
    readonly property var dessins: ({ gpu: ["carte", "violet"], "3d": ["cube", "violet"], son: ["son", "rose"], micro: ["micro", "rose"], webcam: ["camera", "rose"], wifi: ["wifi", "bleu"], bluetooth: ["bluetooth", "bleu"], espace: ["disque", "orange"], disques: ["coeur", "orange"],
        temperatures: ["temperature", "lagon"], batterie: ["batterie", "lagon"], maj: ["telecharger", "bleu"], secureboot: ["cadenas", "nuit"], manette: ["manette", "gris"] })

    function tempsTexte(v) {
        if (!v || !v.max) return "";
        const n = { cpu: t("processor", "processeur", "プロセッサー"), gpu: t("graphics card", "carte graphique", "グラフィックカード"), disque: t("disk", "disque", "ディスク") }; const r = [];
        for (const k of ["cpu", "gpu", "disque"]) if (v.max[k] !== undefined) r.push(n[k] + " " + v.max[k] + "°");
        return r.join(", ");
    }
    function phrase(c) {
        return remplir(phrases[c.id + "." + c.code], c);
    }
    function court(c) { return remplir(courts[c.id + "." + c.code] || phrases[c.id + "." + c.code], c); }
    function remplir(p, c) {
        if (!p) return t("I can’t tell.", "Je ne sais pas.", "判断できません。");
        const v = c.valeur; let a = "", b = "";
        if (c.id === "espace" && v) { a = String(v.libre_go).replace(".", t(".", ",", ".")); b = String(v.total_go); }
        else if (c.id === "batterie" && v) a = String(v.usure);
        else if (c.id === "temperatures") a = tempsTexte(v);
        else if (v !== null && typeof v !== "object") a = String(v);
        return t(p[0], p[1], p[2]).replace("%1", a).replace("%2", b);
    }
    function titreDe(id) { const x = titres[id]; return x ? t(x[0], x[1], x[2]) : id; }
    function motEtat(e) { return e === "ok" ? t("OK", "OK", "OK") : e === "regarder" ? t("CHECK", "À REGARDER", "要確認") : e === "probleme" ? t("PROBLEM", "PROBLÈME", "問題") : e === "inconnu" ? t("UNKNOWN", "JE NE SAIS PAS", "不明") : t("NOT PRESENT (normal)", "ABSENT (normal)", "なし (問題なし)"); }
    function libelleAction(a) {
        if (a === "corriger:wifi") return t("Turn Wi-Fi on", "Activer le Wi-Fi", "Wi-Fiをオンにする");
        if (a === "corriger:bluetooth") return t("Turn Bluetooth on", "Activer le Bluetooth", "Bluetoothをオンにする");
        if (a === "corriger:son" || a === "corriger:micro") return t("Unmute", "Réactiver", "ミュート解除");
        if (a === "ouvrir:wifi") return t("Network settings", "Réglages du réseau", "ネットワーク設定");
        if (a === "son") return t("Sound settings", "Réglages du son", "サウンド設定");
        if (a === "essayer:webcam") return t("Try it", "Essayer", "試す");
        if (a === "passer-jeu") return jeuMsg === "ok" ? t("Ready: restart to switch", "Prêt : redémarre pour passer dessus", "準備完了：再起動で切り替わります") : jeuMsg === "erreur" ? t("Couldn’t switch, try again", "Impossible pour l’instant, réessaie", "切り替えられませんでした。もう一度お試しください") : t("Switch to the gaming version", "Passer à la version jeu", "ゲーム向け版に切り替える");
        if (a === "liberer") return t("Free up space", "Libérer de la place", "空き容量を増やす");
        if (a === "versions") return t("Open Versions", "Ouvrir Versions", "バージョンを開く");
        if (a === "sauvegarde") return t("Open Backup", "Ouvrir Sauvegarde", "バックアップを開く");
        return t("Open my files", "Ouvrir mes fichiers", "ファイルを開く");
    }
    function telephone() { telMsg = ""; if (demo) { telMsg = "ouvert"; return; } Systeme.executer("telephone", [outil, "telephone"]); }
    function numeriser() {
        if (skanpage) { if (!demo) Systeme.detacher([outil, "skanpage", "ouvrir"]); return; }
        scanEtat = "installe"; if (!demo) Systeme.executer("skanpage", [outil, "skanpage", "installer"]);
    }
    function agir(c) {
        const a = c.action || "";
        if (demo) { if (a === "essayer:webcam") onglet = 1; return; }
        if (a.startsWith("corriger:")) { Systeme.executer("corriger", [outil, "corriger", a.slice(9)]); }
        else if (a === "essayer:webcam") onglet = 1;
        else if (a === "passer-jeu") { Systeme.executer("jeu", ["pkexec", "/usr/libexec/tippos/versions", "jeu"]); }
        else if (a === "ouvrir:wifi") Systeme.detacher([outil, "ouvrir", "wifi"]);
        else if (a === "son") Systeme.detacher([outil, "ouvrir", "son"]);
        else if (a === "liberer") { Systeme.executer("liberer-u", ["/usr/libexec/tippos/reparer", "place"]); }
        else if (a === "versions") Systeme.detacher([outil, "ouvrir", "versions"]);
        else if (a === "sauvegarde") Systeme.detacher([outil, "ouvrir", "sauvegarde"]);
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

    readonly property var aRegarder: triees.filter(c => c.etat === "probleme" || c.etat === "regarder")
    // Pendant la première lecture, la liste a déjà sa forme : rien ne saute à l'arrivée des réponses
    readonly property var autres: controles.length > 0 ? triees.filter(c => c.etat !== "probleme" && c.etat !== "regarder") : charge ? Object.keys(titres).map(id => ct(id, "", "")) : []
    readonly property string bilan: verdict === "attente" ? (charge ? t("Taking a look…", "Je regarde…", "確認しています…") : t("I couldn’t check this PC.", "Je n’ai pas pu vérifier ce PC.", "このPCを確認できませんでした。"))
        : verdict === "ok" ? (nInconnu ? t(nInconnu > 1 ? "Everything looks fine. %1 things can’t be checked." : "Everything looks fine. %1 thing can’t be checked.", nInconnu > 1 ? "Tout va bien. %1 points impossibles à vérifier." : "Tout va bien. %1 point impossible à vérifier.", "すべて順調です（確認できない項目 %1 件）。").arg(nInconnu) : t("Everything looks fine.", "Tout va bien.", "すべて順調です。"))
        : verdict === "regarder" ? t("Mostly fine, %1 to look at.", "Presque tout va bien, %1 à regarder.", "ほぼ順調です（要確認 %1 件）。").arg(nRegarder)
        : [t(nProbleme > 1 ? "%1 things to fix" : "%1 thing to fix", nProbleme > 1 ? "%1 points à régler" : "%1 point à régler", "問題 %1 件").arg(nProbleme), nRegarder ? t("%1 to look at", "%1 à regarder", "要確認 %1 件").arg(nRegarder) : ""].filter(x => x).join(t(", ", ", ", "、")) + t(".", ".", "")
    function taille(go) { return go >= 1000 ? (go / 1000).toFixed(go % 1000 ? 1 : 0).replace(".", t(".", ",", ".")) + t(" TB", " To", " TB") : go + t(" GB", " Go", " GB"); }
    readonly property var machine: {          // les lignes de « ta machine » : dessin, teinte, titre, détail, valeur
        const r = resume, L = [];
        if (!r) return charge ? [["puce", "nuit", t("Processor", "Processeur", "プロセッサー")], ["memoire", "gris", t("Memory", "Mémoire", "メモリ")], ["carte", "violet", t("Graphics card", "Carte graphique", "グラフィックカード")], ["ecran", "bleu", t("Screen", "Écran", "画面")], ["disque", "orange", t("Disk", "Disque", "ディスク")], ["", "bleu", "TippOS"]].map(x => x.concat(["…", ""])) : [];
        L.push(["puce", "nuit", t("Processor", "Processeur", "プロセッサー"), t("%1 cores, %2 threads", "%1 cœurs, %2 threads", "%1 コア、%2 スレッド").replace("%1", r.cpu.coeurs).replace("%2", r.cpu.threads), r.cpu.nom]);
        L.push(["memoire", "gris", t("Memory", "Mémoire", "メモリ"), t("For the apps you open", "Pour les applis ouvertes", "開いているアプリ用"), taille(r.memoire_go)]);
        for (const g of r.gpus) L.push(["carte", "violet", t("Graphics card", "Carte graphique", "グラフィックカード"), g.pilote ? t("Driver: ", "Pilote : ", "ドライバー: ") + g.pilote : t("No driver", "Aucun pilote", "ドライバーなし"), g.nom || "?"]);
        if (r.ecrans.length) for (const e of r.ecrans) L.push(["ecran", "bleu", t("Screen", "Écran", "画面"), e.hz + " Hz", e.resolution]);
        else L.push(["ecran", "bleu", t("Screen", "Écran", "画面"), t("Not detected", "Non détecté", "検出できません"), ""]);
        for (const d of r.disques) L.push(["disque", "orange", t("Disk", "Disque", "ディスク"), d.nom, taille(d.go)]);
        L.push(["", "bleu", "TippOS", t("Linux kernel ", "Noyau Linux ", "Linux カーネル ") + r.noyau + (r.virtuel ? t(", virtual machine", ", machine virtuelle", "、仮想マシン") : ""), r.tippos]);
        return L;
    }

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
        ScriptAction { script: f.cote = "g" } PauseAnimation { duration: 500 } ScriptAction { script: f.cote = "" } PauseAnimation { duration: Systeme.entree }
        ScriptAction { script: f.cote = "d" } PauseAnimation { duration: 500 } ScriptAction { script: { f.cote = ""; f.joue = false; } } }
    Timer { interval: 60; repeat: true; running: f.ecoute && !f.microOccupe && !f.demo; onTriggered: { f.microOccupe = true; Systeme.executer("micro", [f.outil, "micro"]); } }

    Connections {
        target: Systeme
        function onFini(id, code, sortie) {
            if (id === "resume") { try { f.resume = JSON.parse(sortie); } catch (x) {} }
            else if (id === "controles") { try { f.controles = JSON.parse(sortie); } catch (x) {} f.charge = false; }
            else if (id === "corriger") f.lire();
<<<<<<< HEAD
            else if (id === "scanner") { try { const r = JSON.parse(sortie); f.scanners = r.scanners; f.skanpage = r.skanpage; f.scanEtat = ""; } catch (x) { f.scanEtat = ""; } }
            else if (id === "skanpage") { f.scanEtat = code === 0 ? "" : "erreur"; f.skanpage = code === 0 || f.skanpage; }
            else if (id === "telephone") f.telMsg = code === 0 ? "ouvert" : "absent";
=======
            else if (id === "liberer-u") Systeme.executer("liberer", ["pkexec", "/usr/libexec/tippos/versions", "espace"]);
            else if (id === "liberer") f.lire();
>>>>>>> origin/reparation
            else if (id === "jeu") f.jeuMsg = code === 0 ? "ok" : "erreur";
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

    onOngletChanged: { vues.choix = onglet; page.contentY = 0; }

    // Un contrôle : son dessin, une phrase, ce qu'on peut faire, et son état toujours dans la même colonne
    component Controle: Ligne {
        id: co
        property var c
        readonly property bool alerte: c.etat === "probleme" || c.etat === "regarder"
        readonly property bool essai: c.action === "essayer:webcam"
        pal: f.pal; glyphe: (f.dessins[c.id] || ["info"])[0]; teinte: (f.dessins[c.id] || ["", "gris"])[1]
        titre: f.titreDe(c.id); detail: c.etat === "" ? "…" : alerte ? f.phrase(c) : f.court(c); info: alerte || c.etat === "" || f.court(c) === f.phrase(c) ? "" : f.phrase(c)
        cliquable: essai; valeur: essai ? f.libelleAction(c.action) : ""; onClic: f.agir(c)
        Bouton { pal: f.pal; visible: !!co.c.action && !co.essai; principal: co.c.etat === "probleme"; text: f.libelleAction(co.c.action || ""); Accessible.name: text + ", " + co.titre; onClicked: f.agir(co.c) }
        Signe { pal: f.pal; etat: co.c.etat; mot: co.c.etat === "" ? "" : f.motEtat(co.c.etat); anchors.verticalCenter: parent.verticalCenter }
    }
    component Message: Text { width: parent.width; height: visible ? implicitHeight : 0; wrapMode: Text.Wrap; color: f.pal.alerte; font { pixelSize: 13; weight: Font.DemiBold; hintingPreference: Font.PreferNoHinting } }
    component Cote: Rectangle {          // gauche ou droite : s'allume avec le son
        property string lettre
        property bool allume: false
        width: 34; height: 34; radius: 17; color: allume ? "#5f80ff" : Qt.alpha(f.pal.texte, .07); border { width: 1; color: Qt.alpha(f.pal.texte, .10) }
        Behavior on color { ColorAnimation { duration: Systeme.sortie } }
        Text { anchors.centerIn: parent; text: parent.lettre; color: parent.allume ? "white" : Qt.alpha(f.pal.texte, .7); font { pixelSize: 13; weight: Font.Bold; hintingPreference: Font.PreferNoHinting } }
    }
    component Page: Column { width: parent.width; spacing: 10 }

    Defilement {
        id: page
        anchors.fill: parent; pal: f.pal
        EnTete { width: parent.width; pal: f.pal; icone: "tippos-monpc"; titre: f.title; phrase: f.bilan
            Bouton { pal: f.pal; visible: f.onglet === 0; enabled: !f.charge; text: f.t("Check again", "Revérifier", "再チェック"); onClicked: f.lire() } }
        Item { width: parent.width; height: 58
            Segments { id: vues; y: 12; pal: f.pal; modele: [f.t("Overview", "Aperçu", "概要"), f.t("Try", "Essayer", "試す"), f.t("Get help", "Demander de l’aide", "ヘルプを依頼")]; onChoisi: i => f.onglet = i } }

        // ===== Aperçu =====
        Page { visible: f.onglet === 0
            Groupe { pal: f.pal; width: parent.width; visible: f.aRegarder.length > 0
                Repeater { model: f.aRegarder; Controle { c: modelData } } }
            Intertitre { pal: f.pal; visible: f.aRegarder.length > 0 && f.machine.length > 0; text: f.t("Your machine", "Ta machine", "あなたのPC") }
            Groupe { pal: f.pal; width: parent.width; visible: f.machine.length > 0
                Repeater { model: f.machine
                    Ligne { pal: f.pal; icone: modelData[0] ? "" : "tippos"; glyphe: modelData[0]; teinte: modelData[1]; titre: modelData[2]; detail: modelData[3]; valeur: modelData[4]; info: modelData[4].length > 30 ? modelData[4] : "" } } }
            Intertitre { pal: f.pal; visible: f.autres.length > 0; text: f.t("Checks", "Vérifications", "チェック") }
            Groupe { pal: f.pal; width: parent.width; visible: f.autres.length > 0
                Repeater { model: f.autres; Controle { c: modelData } } }
            Intertitre { pal: f.pal; text: f.t("Phone and scanner", "Téléphone et scanner", "スマートフォンとスキャナー") }
            Groupe { pal: f.pal; width: parent.width
                Ligne { id: lt; pal: f.pal; glyphe: "telephone"; teinte: "lagon"; titre: f.t("Phone", "Téléphone", "スマートフォン")
                    detail: f.telMsg === "ouvert" ? f.t("Open the app on your phone and pick this computer.", "Ouvre l’appli sur ton téléphone et choisis cet ordinateur.", "スマートフォンのアプリを開いて、このPCを選んでください。")
                          : f.telMsg === "absent" ? f.t("KDE Connect is not installed on this computer.", "KDE Connect n’est pas installé sur cet ordinateur.", "このPCにはKDE Connectがありません。")
                          : f.t("Share files, notifications and the clipboard with your phone.", "Partage fichiers, notifications et presse-papiers avec ton téléphone.", "ファイル、通知、クリップボードをスマートフォンと共有します。")
                    couleurDetail: f.telMsg === "absent" ? f.pal.alerte : Qt.alpha(f.pal.texte, f.pal.texte.hslLightness > .5 ? .58 : .78)
                    info: f.t("KDE Connect starts only when you click, and it needs the app on your phone. Nothing runs in the background before.", "KDE Connect ne démarre que quand tu cliques, et il faut l’appli sur ton téléphone. Rien ne tourne en arrière-plan avant.", "KDE Connectはクリックしたときだけ起動します。スマートフォン側にもアプリが必要です。それまでバックグラウンドでは何も動きません。")
                    Bouton { pal: f.pal; principal: f.telMsg === ""; text: f.t("Link a phone", "Associer un téléphone", "スマートフォンを接続"); onClicked: f.telephone() } }
                Ligne { id: ls; visible: f.scanners.length > 0; pal: f.pal; glyphe: "scanner"; teinte: "orange"; titre: f.t("Scanner", "Scanner", "スキャナー")
                    detail: f.scanEtat === "erreur" ? f.t("Skanpage could not be installed. Check your connection and try again.", "Skanpage n’a pas pu être installé. Vérifie ta connexion et réessaie.", "Skanpageをインストールできませんでした。接続を確認してもう一度お試しください。")
                          : f.scanners[0] + (f.scanners.length > 1 ? f.t(" and ", " et ", "、ほか") + (f.scanners.length - 1) + f.t(" more", " autre" + (f.scanners.length > 2 ? "s" : ""), "台") : "")
                    couleurDetail: f.scanEtat === "erreur" ? f.pal.alerte : Qt.alpha(f.pal.texte, f.pal.texte.hslLightness > .5 ? .58 : .78)
                    info: f.skanpage ? "" : f.t("Skanpage is a free app to scan. It is downloaded once, and your scanner needs no driver.", "Skanpage est une appli libre pour numériser. Elle se télécharge une fois, et ton scanner n’a besoin d’aucun pilote.", "Skanpageはスキャン用の無料アプリです。一度だけダウンロードされ、スキャナー用のドライバーは不要です。")
                    Bouton { pal: f.pal; principal: true; enabled: f.scanEtat !== "installe"
                        text: f.scanEtat === "installe" ? f.t("Installing…", "Installation…", "インストール中…") : f.skanpage ? f.t("Scan", "Numériser", "スキャン") : f.t("Get Skanpage", "Installer Skanpage", "Skanpageを入手")
                        Accessible.name: text + ", " + ls.titre; onClicked: f.numeriser() } }
            }
        }

        // ===== Essayer =====
        Page { visible: f.onglet === 1
            Groupe { pal: f.pal; width: parent.width
                Ligne { pal: f.pal; glyphe: "son"; teinte: "rose"; titre: f.t("Sound", "Son", "サウンド")
                    detail: f.t("A short sound on the left, then one on the right.", "Un petit son à gauche, puis un autre à droite.", "左で短い音、続いて右で別の音が鳴ります。")
                    dessous: Column { width: parent.width; height: visible ? implicitHeight : 0; visible: f.sonMsg !== ""; spacing: 8
                        Message { color: f.sonMsg === "ok" ? Qt.alpha(f.pal.texte, .8) : f.pal.alerte
                            text: f.sonMsg === "ok" ? f.t("Heard nothing? Turn up the volume or check the settings.", "Rien entendu ? Monte le volume ou regarde les réglages.", "聞こえない場合は、音量を上げるか設定を確認してください。") : f.t("I couldn’t play the sound. Check the settings.", "Je n’ai pas pu jouer le son. Regarde les réglages.", "音を再生できませんでした。設定を確認してください。") }
                        Bouton { pal: f.pal; text: f.t("Sound settings", "Réglages du son", "サウンド設定"); onClicked: f.agir({ action: "son" }) } }
                    Cote { lettre: f.t("L", "G", "左"); allume: f.cote === "g" }
                    Bouton { pal: f.pal; principal: true; enabled: !f.joue; width: Math.max(implicitWidth, 96); text: f.joue ? f.t("Playing…", "Lecture…", "再生中…") : f.t("Play", "Jouer", "鳴らす"); Accessible.name: f.t("Play a sound", "Jouer un son", "音を鳴らす"); onClicked: f.jouer() }
                    Cote { lettre: f.t("R", "D", "右"); allume: f.cote === "d" }
                }
                Ligne { pal: f.pal; glyphe: "micro"; teinte: "rose"; titre: f.t("Microphone", "Micro", "マイク"); detail: f.t("Say a few words: the bar should move.", "Dis quelques mots : la barre doit bouger.", "何か話すと、バーが動きます。")
                    info: f.t("What you say is not recorded.", "Ce que tu dis n’est pas enregistré.", "話した内容は録音されません。")
                    dessous: Column { width: parent.width; spacing: 8
                        Avancement { pal: f.pal; width: parent.width; valeur: f.niveau / 100; couleur: f.niveau > 85 ? f.pal.attention : f.pal.ok }
                        Message { visible: f.microMsg === "erreur"; text: f.t("I couldn’t listen to the microphone. It may be muted or missing.", "Je n’ai pas pu écouter le micro. Il est peut-être coupé ou absent.", "マイクを聞き取れませんでした。ミュートか、接続されていない可能性があります。") } }
                    Bouton { pal: f.pal; principal: !f.ecoute; text: f.ecoute ? f.t("Stop", "Arrêter", "止める") : f.t("Listen", "Écouter", "聞き取る"); Accessible.name: f.ecoute ? f.t("Stop listening", "Arrêter d’écouter", "聞き取りを止める") : text; onClicked: f.basculerEcoute() }
                }
                Ligne { pal: f.pal; glyphe: "camera"; teinte: "rose"; titre: f.t("Webcam", "Webcam", "Webカメラ"); detail: f.t("A live preview, only on your screen.", "Un aperçu en direct, seulement sur ton écran.", "この画面だけのライブプレビューです。")
                    info: f.t("Nothing is recorded.", "Rien n’est enregistré.", "録画はしません。")
                    dessous: Message { visible: f.webcamMsg !== ""
                        text: f.webcamMsg === "aucune_appli" ? f.t("I couldn’t show it here and no camera app is installed.", "Je n’ai pas pu l’afficher ici et aucune appli de caméra n’est installée.", "ここで表示できず、カメラアプリも入っていません。") : f.t("The webcam doesn’t answer. Is it plugged in, or blocked by a switch on your PC?", "La webcam ne répond pas. Est-elle branchée, ou bloquée par un interrupteur de ton PC ?", "Webカメラが応答しません。接続されているか、PCのスイッチでブロックされていないか確認してください。") }
                    Bouton { pal: f.pal; principal: f.apercu === null; text: f.apercu ? f.t("Stop", "Arrêter", "止める") : f.t("Show", "Voir", "表示"); Accessible.name: f.apercu ? f.t("Stop the preview", "Arrêter l’aperçu", "プレビューを止める") : f.t("Show the preview", "Voir l’aperçu", "プレビューを表示"); onClicked: f.basculerApercu() }
                }
                Item { width: parent.width; height: 236; visible: f.apercu !== null || f.demo && f.onglet === 1
                    Rectangle { anchors { fill: parent; leftMargin: 16; rightMargin: 16; bottomMargin: 16 } radius: 11; color: Qt.alpha(f.pal.texte, .08); clip: true
                        Item { id: zoneVideo; anchors.fill: parent }
                        IconImage { visible: f.apercu === null; anchors.centerIn: parent; width: 36; height: 36; source: "glyphes/camera.svg"; sourceSize: Qt.size(72, 72); color: f.pal.texte; opacity: .3 } } }
            }
            Groupe { pal: f.pal; width: parent.width
                Ligne { pal: f.pal; glyphe: "clavier"; teinte: "nuit"; titre: f.t("Keyboard", "Clavier", "キーボード"); detail: f.t("Each key you press should show up.", "Chaque touche pressée doit s’afficher.", "押したキーが表示されるはずです。")
                    info: f.t("A key that doesn’t appear is not working.", "Une touche qui n’apparaît pas ne marche pas.", "表示されないキーは動いていません。")
                    Bouton { opacity: f.touches.length > 0 ? 1 : 0; enabled: f.touches.length > 0; pal: f.pal; text: f.t("Clear", "Effacer", "クリア"); onClicked: { f.touches = []; f.tenues = ({}); zoneClavier.forceActiveFocus(); } } }
                Item { width: parent.width; height: 126
                    Rectangle { id: zoneClavier; anchors { fill: parent; leftMargin: 16; rightMargin: 16; bottomMargin: 16 } radius: 11; color: Qt.alpha(f.pal.texte, .05); border { width: activeFocus ? 2 : 1; color: activeFocus ? f.pal.accent : Qt.alpha(f.pal.texte, .10) }
                        activeFocusOnTab: true
                        Accessible.role: Accessible.EditableText; Accessible.name: f.t("Keyboard test area", "Zone d’essai du clavier", "キーボードのテスト欄")
                        Keys.onPressed: (e) => { f.touchePressee(e); e.accepted = true; }
                        Keys.onReleased: (e) => { f.toucheRelachee(e); e.accepted = true; }
                        MouseArea { anchors.fill: parent; onClicked: zoneClavier.forceActiveFocus() }
                        Text { visible: f.touches.length === 0; anchors.centerIn: parent; width: parent.width - 24; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; color: Qt.alpha(f.pal.texte, f.pal.texte.hslLightness > .5 ? .64 : .78); font { pixelSize: 14; weight: Font.Medium; hintingPreference: Font.PreferNoHinting }
                            text: zoneClavier.activeFocus ? f.t("Press any key…", "Appuie sur une touche…", "キーを押してください…") : f.t("Click here first", "Clique ici d’abord", "最初にここをクリック") }
                        Flow { anchors { fill: parent; margins: 14 } spacing: 8
                            Repeater { model: f.touches
                                Rectangle { readonly property bool tenue: !!f.tenues[modelData]; height: 36; width: Math.max(36, lab.implicitWidth + 22); radius: 9; color: tenue ? "#5f80ff" : Qt.alpha(f.pal.texte, .11); border { width: 1; color: Qt.alpha(tenue ? "white" : f.pal.texte, .16) }
                                    Text { id: lab; anchors.centerIn: parent; text: modelData; color: parent.tenue ? "white" : f.pal.texte; font { pixelSize: 14; weight: Font.DemiBold; hintingPreference: Font.PreferNoHinting } } } }
                        }
                    } }
            }
        }

        // ===== Demander de l'aide =====
        Page { visible: f.onglet === 2
            Groupe { pal: f.pal; width: parent.width
                Ligne { pal: f.pal; glyphe: "document"; teinte: "bleu"; titre: f.t("A report for whoever helps you", "Un rapport pour la personne qui t’aide", "助けてくれる人に渡すレポート")
                    couleurDetail: f.rapportMsg === "erreur" && f.texteRapport === "" ? f.pal.alerte : Qt.alpha(f.pal.texte, f.pal.texte.hslLightness > .5 ? .58 : .78)
                    detail: f.rapportMsg === "erreur" && f.texteRapport === "" ? f.t("I couldn’t prepare the report. Try again in a moment.", "Je n’ai pas pu préparer le rapport. Réessaie dans un instant.", "レポートを作成できませんでした。しばらくしてからもう一度お試しください。") : f.t("It describes your PC and what works. TippOS sends nothing.", "Il décrit ton PC et ce qui marche. TippOS n’envoie rien.", "PCの構成と動作状況をまとめます。自動で送信はしません。")
                    Bouton { pal: f.pal; principal: f.texteRapport === ""; enabled: !f.rapportEnCours && f.controles.length > 0; text: f.rapportEnCours ? f.t("Preparing…", "Préparation…", "準備中…") : f.texteRapport === "" ? f.t("Prepare", "Préparer", "作成") : f.t("Redo", "Refaire", "作り直す"); Accessible.name: f.texteRapport === "" ? f.t("Prepare the report", "Préparer le rapport", "レポートを作成") : f.t("Prepare it again", "Refaire le rapport", "レポートを作り直す"); onClicked: f.preparer() }
                }
                Ligne { pal: f.pal; glyphe: "cadenas"; teinte: "nuit"; titre: f.t("Nothing personal in it", "Rien de personnel dedans", "個人情報は含みません")
                    detail: f.t("Names, addresses, serial numbers and personal folders are removed. Read it before you share it.", "Noms, adresses, numéros de série et dossiers personnels sont retirés. Relis-le avant de le partager.", "名前、アドレス、シリアル番号、個人用フォルダーは削除されます。共有する前に読み返してください。")
                    info: f.t("Always removed: your user name, your computer’s name, IP and MAC addresses, serial numbers, identifiers, Wi-Fi network names and personal folders.", "Toujours retiré : ton nom d’utilisateur, le nom de ta machine, les adresses IP et MAC, les numéros de série, les identifiants, les noms de réseaux Wi-Fi et tes dossiers personnels.", "常に削除されるもの: ユーザー名、コンピューター名、IPアドレスとMACアドレス、シリアル番号、識別子、Wi-Fiネットワーク名、個人用フォルダー。") }
            }
            Intertitre { pal: f.pal; visible: f.texteRapport !== ""; text: f.t("Your report", "Ton rapport", "レポート") }
            Groupe { pal: f.pal; width: parent.width; visible: f.texteRapport !== ""
                Ligne { pal: f.pal; titre: f.rapportMsg === "copie" ? f.t("Copied", "Copié", "コピーしました") : f.rapportMsg === "enregistre" ? f.t("Saved in Documents", "Enregistré dans Documents", "ドキュメントに保存しました") : f.rapportMsg === "erreur" ? f.t("That didn’t work", "Ça n’a pas marché", "うまくいきませんでした") : f.t("Ready to share", "Prêt à partager", "共有できます")
                    couleurDetail: f.rapportMsg === "erreur" ? f.pal.alerte : f.rapportMsg !== "" ? f.pal.ok : Qt.alpha(f.pal.texte, f.pal.texte.hslLightness > .5 ? .58 : .78)
                    detail: f.rapportMsg === "copie" ? f.t("You can paste it into a message.", "Tu peux le coller dans un message.", "メッセージに貼り付けられます。") : f.rapportMsg === "enregistre" ? f.fichierRapport : f.rapportMsg === "erreur" ? f.t("Try again.", "Réessaie.", "もう一度お試しください。") : f.t("This is exactly what will be copied.", "Voici exactement ce qui sera copié.", "この内容がそのままコピーされます。")
                    Bouton { pal: f.pal; text: f.t("Save", "Enregistrer", "保存"); Accessible.name: f.t("Save to Documents", "Enregistrer dans Documents", "ドキュメントに保存"); onClicked: f.enregistrer() }
                    Bouton { pal: f.pal; principal: true; text: f.t("Copy", "Copier", "コピー"); onClicked: f.copier() }
                }
                Item { width: parent.width; height: zoneRapport.implicitHeight + 16
                    TextArea { id: zoneRapport; x: 16; width: parent.width - 32; text: f.texteRapport; readOnly: true; selectByMouse: true; wrapMode: TextEdit.Wrap; color: Qt.alpha(f.pal.texte, .85); font.family: "monospace"; font.pixelSize: 12; padding: 14
                        Accessible.name: f.t("Your report", "Ton rapport", "レポート")
                        background: Rectangle { radius: 11; color: Qt.alpha(f.pal.texte, .05); border { width: 1; color: Qt.alpha(f.pal.texte, .08) } } } }
            }
        }
    }
}
