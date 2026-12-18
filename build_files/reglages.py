"""Réglages TippOS : l'appli Configuration du système de KDE (même programme), rangée et redessinée.
  reglages.py <sources de systemsettings> <sources de kcms/landingpage> <version>
Les écrans sont dans reglages/ : appli/ (barre latérale, habillage des pages), accueil/ (Réglages rapides), commun/.
Aucune page n'est retirée : les pages rares descendent dans « Avancé », et la recherche trouve aussi les noms d'origine.
Si KDE a modifié les passages visés, on s'arrête là et l'image garde l'appli d'origine."""
import glob, os, re, shutil, sys
S, A, V = sys.argv[1:4]; ICI = os.path.join(os.path.dirname(os.path.abspath(__file__)), "reglages")
def lire(f): return open(f, encoding="utf-8").read()
def ecrire(f, s): open(f, "w", encoding="utf-8", newline="\n").write(s)
def changer(f, *paires):
    s = lire(f)
    for a, b in paires:
        if s.count(a) != 1: sys.exit(f"{f} a changé : {a[:70]!r} trouvé {s.count(a)} fois")
        s = s.replace(a, b)
    ecrire(f, s)
def exiger(f, *noms):                                # ce que nos dessins attendent du programme d'origine
    s = lire(f)
    for n in noms:
        if not re.search(rf"\b{n}\b", s): sys.exit(f"{f} a changé : {n!r} introuvable")

exiger(f"{S}/app/SidebarMode.h", *"""categoryModel searchModel subCategoryModel activeCategoryRow activeSearchRow activeSubCategoryRow actionMenuVisible defaultsIndicatorsVisible
  giveFocus actionIconName showActionMenu loadModule focusNext focusPrevious""".split())
exiger(f"{S}/app/MenuModel.cpp", *"depth isCategory isKCM showDefaultIndicator iconName auxiliaryAction".split())
exiger(f"{A}/landingpage.h", "globalsSettings", "openKCM")
exiger(f"{A}/landingpage_kdeglobalssettings.kcfg", "singleClick", "automaticLookAndFeel", "lookAndFeelPackage", "defaultLightLookAndFeel", "defaultDarkLookAndFeel", "animationDurationFactor")
exiger(f"{A}/ui/LookAndFeelBox.qml", "LookAndFeelModel", "LookAndFeelMetaData", "packageId", "variant", "preview")

# ---- Rangement : page | groupe | place | icône (vide = celle de KDE ; toutes dessinées par TippOS) | anglais | français | japonais ----
PAGES = """
kcm_landingpage|rootcategory|1|preferences-system|Quick settings|Réglages rapides|クイック設定
kcm_mouse|pointing-devices|10||Mouse|Souris|マウス
kcm_touchpad|pointing-devices|20||Touchpad|Pavé tactile|タッチパッド
kcm_keyboard|keyboard|10||Keyboard|Clavier|キーボード
kcm_keys|keyboard|20||Shortcuts|Raccourcis|ショートカット
kcm_plasmakeyboard|keyboard|30|input-keyboard-virtual|On-screen keyboard|Clavier à l’écran|スクリーンキーボード
kcm_virtualkeyboard|keyboard|40|preferences-desktop-keyboard|Input method|Méthode de saisie|入力方式
kcm_pulseaudio|input-devices|30||Sound|Son|サウンド
kcm_kscreen|display|10|preferences-desktop-display|Displays|Écrans|ディスプレイ
kcm_nightlight|display|20||Night light|Éclairage nocturne|夜間モード
kcm_nighttime|display|30||Day and night|Jour et nuit|昼と夜
kcm_bluetooth|input-devices|50||Bluetooth|Bluetooth|Bluetooth
kcm_printer_manager|input-devices|60||Printers|Imprimantes|プリンター
kcm_gamecontroller|input-devices|70||Game controllers|Manettes|ゲームコントローラー
kcm_tablet|input-devices|80||Drawing tablet|Tablette graphique|ペンタブレット
kcm_touchscreen|hardware-input-touchscreen|10||Touchscreen|Écran tactile|タッチスクリーン
kcm_kwintouchscreen|hardware-input-touchscreen|20|preferences-desktop-touchscreen|Touch gestures|Gestes tactiles|タッチジェスチャー
kcm_bolt|input-devices|95||Thunderbolt|Thunderbolt|Thunderbolt
kcm_networkmanagement|network|10||Wi-Fi and Internet|Wi-Fi et Internet|Wi-Fi とネット
kcm_kaccounts|network|20||Online accounts|Comptes en ligne|オンラインアカウント
kcm_wallpaper|appearance|10||Wallpaper|Fond d’écran|壁紙
kcm_lookandfeel|themes|10||Themes|Thèmes|テーマ
kcm_colors|themes|20||Colors|Couleurs|色
kcm_icons|themes|30||Icons|Icônes|アイコン
kcm_cursortheme|themes|40||Pointer|Pointeur|ポインター
kcm_soundtheme|themes|50|preferences-desktop-sound|System sounds|Sons du système|システム音
kcm_style|themes|60||App style|Style des applis|アプリの外観
kcm_desktoptheme|themes|70||Bar and panels|Barre et panneaux|バーとパネル
kcm_kwindecoration|themes|80||Title bars|Barres de titre|タイトルバー
kcm_splashscreen|themes|90||Welcome screen|Écran d’ouverture|起動画面
kcm_fonts|font|10||Text and fonts|Texte et polices|文字とフォント
kcm_fontinst|font|20||Installed fonts|Polices installées|追加したフォント
kcm_animations|appearance|40||Animations|Animations|アニメーション
kcm_notifications|applications|10|preferences-desktop-notification-bell|Notifications|Notifications|通知
kcm_componentchooser|applications-defaults|10||Default apps|Applis par défaut|標準のアプリ
kcm_filetypes|applications-defaults|20||File types|Types de fichiers|ファイルの種類
kcm_kwinoptions|windowmanagement|10|preferences-system-windows-behavior|Behavior|Comportement|動作
kcm_kwintabbox|windowmanagement|20||Window switcher|Changer de fenêtre|ウィンドウの切り替え
kcm_kwin_virtualdesktops|windowmanagement|30||Virtual desktops|Bureaux virtuels|仮想デスクトップ
kcm_kwinscreenedges|windowmanagement|40|preferences-desktop-display-randr|Screen edges|Bords de l’écran|画面の端
kcm_kwin_effects|windowmanagement|50||Effects|Effets|効果
kcm_autostart|applications|40|preferences-system-session-services|Startup apps|Applis au démarrage|自動で開くアプリ
kcm_screenlocker|security-privacy|10|preferences-desktop-user-password|Lock screen|Verrouillage|画面ロック
kcm_plasmalogin|security-privacy|20||Login screen|Écran de connexion|ログイン画面
kcm_app-permissions|security-privacy|30||App permissions|Autorisations|アプリの権限
kcm_recentFiles|security-privacy|40|preferences-system-time|Recent files|Fichiers récents|最近のファイル
kcm_regionandlang|system-administration|10||Language and region|Langue et région|言語と地域
kcm_clock|system-administration|20||Date and time|Date et heure|日付と時刻
kcm_users|system-administration|30||Users|Utilisateurs|ユーザー
kcm_powerdevilprofilesconfig|system-administration|40||Power|Énergie|電源
kcm_access|system-administration|50||Accessibility|Accessibilité|アクセシビリティ
kcm_baloofile|search|10||File search|Dans les fichiers|ファイル検索
kcm_plasmasearch|search|20||Launcher search|Dans le menu|メニュー検索
kcm_about-distro|system-administration|80||About|À propos|このシステムについて
kcm_workspace|tippos-avance|10|preferences-desktop|General behavior|Comportement général|全般の動作
kcm_activities|tippos-avance|20||Activities|Activités|アクティビティ
kcm_kwinrules|tippos-avance|30|preferences-system-windows-actions|Window rules|Règles des fenêtres|ウィンドウのルール
kcm_kwin_scripts|tippos-avance|40|preferences-plugin|Window scripts|Scripts des fenêtres|ウィンドウのスクリプト
kcm_desktoppaths|tippos-avance|50||Personal folders|Dossiers personnels|個人フォルダー
kcm_smserver|tippos-avance|60|preferences-system-login|Session|Session|セッション
kcm_spellchecking|tippos-avance|70|preferences-desktop-font|Spelling|Orthographe|スペルチェック
kcm_colord|tippos-avance|80||Color profiles|Profils de couleurs|カラープロファイル
kcm_device_automounter|tippos-avance|90|preferences-system-disks|Automatic mounting|Montage automatique|自動マウント
kcm_solid_actions|tippos-avance|100|preferences-desktop-peripherals|Plugged-in devices|Appareils branchés|接続時の動作
kcm_kamera|tippos-avance|110||Cameras|Appareils photo|デジタルカメラ
kcm_audiocd|tippos-avance|120||Audio CDs|CD audio|オーディオ CD
kcm_cddb|tippos-avance|130||CD titles|Titres des CD|CD のタイトル
kcm_proxy|tippos-avance|140||Proxy|Proxy|プロキシ
kcm_push_notifications|tippos-avance|150||Push services|Services push|プッシュサービス
kcm_krdpserver|tippos-avance|160||Remote desktop|Bureau à distance|リモートデスクトップ
kcm_kwallet|tippos-avance|170||Keyring|Trousseau|キーリング
kcm_kwinxwayland|tippos-avance|180||Older apps (X11)|Anciennes applis|以前のアプリ (X11)
kcm_feedback|tippos-avance|190||Usage data|Données d’usage|利用状況データ
"""
# Groupes : fichier | parent | place | anglais | français | japonais. Un groupe vidé de ses pages ne s'affiche pas ; une page ajoutée par une autre appli le fait revenir.
GROUPES = """
hardware-input||10|Devices|Appareils|デバイス
hardware||11|Devices|Appareils|デバイス
network||30|Network|Réseau|ネットワーク
appearance||40|Appearance|Apparence|外観
personalization||41|Appearance|Apparence|外観
applications||50|Apps|Applications|アプリ
security-privacy||70|Privacy|Confidentialité|プライバシー
workspace||78|System|Système|システム
regionalsettings||79|System|Système|システム
system-administration||80|System|Système|システム
hardware-input-pointing-devices|input-devices|10|Mouse and touchpad|Souris et pavé tactile|マウスとタッチパッド
hardware-keyboard|input-devices|20|Keyboard|Clavier|キーボード
hardware-display|input-devices|40|Display|Écran|画面
hardware-input-touchscreen|input-devices|90|Touchscreen|Écran tactile|タッチスクリーン
hardware-multimedia|input-devices|31|Multimedia|Multimédia|マルチメディア
hardware-removable-storage|input-devices|96|Disks and cameras|Disques et photo|ディスクとカメラ
network-networksettings|network|15|Other networks|Autres réseaux|その他のネットワーク
appearance-themes|appearance|20|Colors and themes|Couleurs et thèmes|色とテーマ
appearance-font|appearance|30|Text and fonts|Texte et polices|文字とフォント
applications-defaults|applications|20|Default apps|Applis par défaut|標準のアプリ
workspace-windowmanagement|applications|30|Windows|Fenêtres|ウィンドウ
applications-permissions|security-privacy|35|Other permissions|Autres autorisations|その他の権限
workspace-search|system-administration|60|Search|Recherche|検索
workspace-session|system-administration|65|Session|Session|セッション
"""
def table(t, n):
    for l in t.strip().splitlines():
        c = l.split("|")
        if len(c) != n: sys.exit(f"ligne mal remplie : {l}")
        yield c
pages = list(table(PAGES, 7)); groupes = list(table(GROUPES, 6)); C = f"{S}/categories"
connus = {"rootcategory", "tippos-avance"}
for nom, parent, place, en, fr, ja in groupes:
    f = f"{C}/settings-{nom}.desktop"; s = lire(f)
    connus.add(re.search(r"^X-KDE-System-Settings-Category=(.*)$", s, re.M)[1])
    for cle, v in (("X-KDE-System-Settings-Parent-Category", parent), ("X-KDE-Weight", place), ("Name", en), ("Name[fr]", fr), ("Name[ja]", ja)):
        s, n = re.subn(rf"^{re.escape(cle)}=.*$", lambda _: f"{cle}={v}", s, flags=re.M)
        if n != 1: sys.exit(f"{f} a changé : {cle} trouvé {n} fois")
    ecrire(f, s)
for p in pages:
    if p[1] not in connus: sys.exit(f"groupe inconnu : {p[1]} ({p[0]})")
ecrire(f"{C}/settings-tippos-avance.desktop", """[Desktop Entry]
Icon=preferences-other
Type=Application
NoDisplay=true
X-KDE-System-Settings-Category=tippos-avance
X-KDE-System-Settings-Parent-Category=system-administration
X-KDE-Weight=90
Name=Advanced
Name[fr]=Avancé
Name[ja]=詳細設定
Name[de]=Erweitert
Name[es]=Avanzado
Name[ko]=고급
""")
changer(f"{C}/CMakeLists.txt", ("    settings-root-category.desktop\n", "    settings-root-category.desktop\n    settings-tippos-avance.desktop\n"))

ecrire(f"{S}/app/tippos.h", r'''// TippOS : noms et rangement des pages (fichier écrit par reglages.py)
#pragma once
#include <KJsonUtils>
#include <KLocalizedString>
#include <KPluginMetaData>
#include <QHash>
#include <QJsonObject>

namespace tippos
{
// Nos trois langues ; ailleurs, la traduction de KDE
inline QString texte(const QString &en, const QString &fr, const QString &ja, const QString &kde)
{
    const QStringList langues = KLocalizedString::languages();
    const QString l = langues.isEmpty() ? QStringLiteral("en") : langues.first().left(2);
    return l == QLatin1String("fr") ? fr : l == QLatin1String("ja") ? ja : (l == QLatin1String("en") || l == QLatin1String("C")) ? en : kde;
}

struct Page {
    QString groupe;
    int place;
    QString icone, en, fr, ja;
};

inline void ranger(QList<KPluginMetaData> &modules)
{
    static const QHash<QString, Page> pages{
''' + "".join('        {QStringLiteral("%s"), {QStringLiteral("%s"), %s, QStringLiteral("%s"), QStringLiteral("%s"), QStringLiteral("%s"), QStringLiteral("%s")}},\n' % tuple(p) for p in pages) + r'''    };
    for (KPluginMetaData &module : modules) {
        const auto page = pages.constFind(module.pluginId());
        if (page == pages.constEnd()) {
            continue;
        }
        QJsonObject json = module.rawData();
        QJsonObject plugin = json.value(QStringLiteral("KPlugin")).toObject();
        const QString motsCles = QStringLiteral("X-KDE-Keywords");
        // La recherche trouve toujours les noms et les mots d'origine
        QStringList mots{json.value(motsCles).toString(),
                         KJsonUtils::readTranslatedString(json, motsCles),
                         plugin.value(QStringLiteral("Name")).toString(),
                         module.name(),
                         page->en};
        mots.removeAll(QString());
        mots.removeDuplicates();
        const QString nom = texte(page->en, page->fr, page->ja, module.name());
        auto sansTraduction = [](QJsonObject &objet, const QString &cle) {
            const QStringList cles = objet.keys();
            for (const QString &c : cles) {
                if (c.startsWith(cle) && c.size() > cle.size() && c.at(cle.size()) == QLatin1Char('[')) {
                    objet.remove(c);
                }
            }
        };
        sansTraduction(json, motsCles);
        sansTraduction(plugin, QStringLiteral("Name"));
        json.insert(motsCles, mots.join(QLatin1Char(',')));
        json.insert(QStringLiteral("X-KDE-System-Settings-Parent-Category"), page->groupe);
        json.remove(QStringLiteral("X-KDE-System-Settings-Parent-Category-V2"));
        json.insert(QStringLiteral("X-KDE-Weight"), page->place);
        plugin.insert(QStringLiteral("Name"), nom);
        if (!page->icone.isEmpty()) {
            plugin.insert(QStringLiteral("Icon"), page->icone);
        }
        json.insert(QStringLiteral("KPlugin"), plugin);
        module = KPluginMetaData(json, module.fileName());
    }
}
}
''')
APPLI = 'tippos::texte(QStringLiteral("Settings"), QStringLiteral("Réglages"), QStringLiteral("設定"), i18n("System Settings"))'
changer(f"{S}/app/main.cpp", ('#include "kcmmetadatahelpers.h"\n', '#include "kcmmetadatahelpers.h"\n#include "tippos.h"\n'),
 ('i18n("System Settings"),', APPLI + ","))
changer(f"{S}/app/SettingsBase.cpp", ('#include "kcmmetadatahelpers.h"\n', '#include "kcmmetadatahelpers.h"\n#include "tippos.h"\n'),
 ("findKCMsMetaData(source) << findExternalKCMModules(source);\n", "findKCMsMetaData(source) << findExternalKCMModules(source);\n    if (m_mode == SidebarMode::SystemSettings) {\n        tippos::ranger(pluginModules);\n    }\n"),
 ("    setCaption(view->moduleView()->activeModuleName(), state);\n", "    Q_UNUSED(state)\n    setWindowTitle(QGuiApplication::applicationDisplayName()); // le nom de la page est déjà écrit en grand dessous\n"),
 ("QSize(qRound(93 * fontSize), qRound(65 * fontSize))", "QSize(qRound(100 * fontSize), qRound(66 * fontSize))"),
 ("    // enforce minimum window size\n    setMinimumSize(SettingsBase::sizeHint());", "    // enforce minimum window size\n    setMinimumSize(SettingsBase::sizeHint() * .8);"),
 ("void SettingsBase::slotGeometryChanged()\n{\n    setMinimumSize(SettingsBase::sizeHint());", "void SettingsBase::slotGeometryChanged()\n{\n    setMinimumSize(SettingsBase::sizeHint() * .8);"))
# Chercher le nom d'un groupe (« souris et pavé tactile », « avancé ») donne ses pages
changer(f"{S}/app/MenuItem.cpp", ("    listOfKeywords << d->name;\n", "    listOfKeywords << d->name;\n    if (!d->menu && d->parent && d->parent->parent() && d->parent->parent()->parent()) {\n        listOfKeywords << d->parent->name();\n    }\n"))

# ---- La fenêtre : un seul fond, la barre latérale à peine plus claire ----
changer(f"{S}/app/SidebarMode.cpp", ("    d->quickWidget->setResizeMode(QQuickWidget::SizeRootObjectToView);\n", "    d->quickWidget->setResizeMode(QQuickWidget::SizeRootObjectToView);\n    d->quickWidget->setAttribute(Qt::WA_AlwaysStackOnTop, true);\n    d->quickWidget->setClearColor(Qt::transparent);\n"))
changer(f"{S}/app/ModuleView.cpp",
 ("#include <QPushButton>\n", "#include <QPushButton>\n#include <QLabel>\n#include <QQmlComponent>\n#include <QQuickItem>\n#include <QQuickWidget>\n"),
 ("    explicit CustomTitle(QWidget *parent = nullptr);\n", '''    explicit CustomTitle(QWidget *parent = nullptr);
    void setText(const QString &texte) // même titre que les pages en QML : 27 px, gras, serré
    {
        KTitleWidget::setText(texte);
        const auto lignes = findChildren<QLabel *>();
        for (QLabel *l : lignes) {
            QFont f = font();
            f.setPointSizeF(f.pointSizeF() * 2.025);
            f.setWeight(QFont::Bold);
            f.setLetterSpacing(QFont::PercentageSpacing, 97.8);
            l->setStyleSheet(QString());
            l->setFont(f);
        }
    }
'''),
 ("    setContentsMargins(18,\n", "    setContentsMargins(28,\n"),
 ("    p.fillRect(event->rect(), window);\n    p.fillRect(QRect(QPoint(0, height() - 1), QSize(width(), 1)), separator);\n", "    Q_UNUSED(separator)\n"),
 ("        kcm->load();\n        connect(kcm, &KCModule::needsSaveChanged", '''        const auto vues = kcm->widget()->findChildren<QQuickWidget *>();
        for (QQuickWidget *vue : vues) { // titre, filets et barres de défilement de TippOS ; sans lui, la page reste celle de KDE
            QQmlComponent habit(d->engine.get(), QUrl(QStringLiteral("qrc:/qt/qml/org/kde/systemsettings/TipposPage.qml")));
            QObject *o = vue->rootObject() ? habit.createWithInitialProperties({{QStringLiteral("cible"), QVariant::fromValue(vue->rootObject())}}) : nullptr;
            if (o) {
                o->setParent(vue);
            } else {
                qWarning() << "TippOS :" << habit.errorString();
            }
        }
        kcm->load();
        connect(kcm, &KCModule::needsSaveChanged'''),
 ('''    d->mButtons->setContentsMargins(style()->pixelMetric(QStyle::PM_LayoutLeftMargin),
                                    style()->pixelMetric(QStyle::PM_LayoutTopMargin),
                                    style()->pixelMetric(QStyle::PM_LayoutRightMargin),
                                    style()->pixelMetric(QStyle::PM_LayoutBottomMargin));
    d->mButtons->setProperty("_breeze_force_frame", true);
''', "    d->mButtons->setContentsMargins(28, 10, 28, 16);\n"))

def poser(dossier, *cibles):                         # nos écrans remplacent ceux du même nom
    for f in glob.glob(f"{ICI}/{dossier}/*.qml"):
        for c in cibles: shutil.copyfile(f, f"{c}/{os.path.basename(f)}")
poser("commun", f"{S}/app/qml", f"{A}/ui"); poser("appli", f"{S}/app/qml"); poser("accueil", f"{A}/ui")
changer(f"{S}/app/CMakeLists.txt", ("    qml/SubCategoryPage.qml\n", "    qml/SubCategoryPage.qml\n    qml/Glyphe.qml\n    qml/Liste.qml\n    qml/Mot.qml\n    qml/TipposPage.qml\n"))
changer(f"{S}/CMakeLists.txt", ("    Runner\n", ""), ("add_subdirectory(runner)\n", ""), ("add_subdirectory(appiumtests)\n", ""),
 ("if(KF6DocTools_FOUND)", "if(FALSE)"), ("ki18n_install(po)", "if(EXISTS ${CMAKE_CURRENT_SOURCE_DIR}/po)\n  ki18n_install(po)\nendif()"))

# ---- Démarrage : un module de réglages n'est chargé (bibliothèque entière, et ses dépendances) qu'au premier besoin ----
# D'origine, chaque module qui déclare des « données de module » (une quinzaine : tablette, son, Bluetooth, disques…) est chargé dès le lancement.
changer(f"{S}/app/MenuItem.cpp",
 ("    std::unique_ptr<KCModuleData> moduleData;\n", "    std::unique_ptr<KCModuleData> moduleData;\n    bool usesModuleData = false;\n    bool moduleDataTried = false;\n"),
 ("""    if (data.value(QStringLiteral("X-KDE-System-Settings-Uses-ModuleData"), false)) {
        d->moduleData.reset(loadModuleData(data));
    }
""", """    d->usesModuleData = data.value(QStringLiteral("X-KDE-System-Settings-Uses-ModuleData"), false); // TippOS : chargé au premier besoin
"""),
 ("""KCModuleData *MenuItem::moduleData() const
{
    return d->moduleData.get();
}
""", """KCModuleData *MenuItem::moduleData() const
{
    if (!d->moduleData && d->usesModuleData && !d->moduleDataTried) {
        d->moduleDataTried = true;
        d->moduleData.reset(loadModuleData(d->metaData));
    }
    return d->moduleData.get();
}

KCModuleData *MenuItem::loadedModuleData() const
{
    return d->moduleData.get();
}
"""))
changer(f"{S}/app/MenuItem.h", ("    KCModuleData *moduleData() const;\n", "    KCModuleData *moduleData() const;\n    KCModuleData *loadedModuleData() const; // sans le charger\n"))
changer(f"{S}/app/MenuModel.cpp", ("        if (auto *moduleData = item->moduleData()) {", "        if (auto *moduleData = item->loadedModuleData()) {"))

# ---- Page d'accueil ----
changer(f"{A}/landingpage.cpp", ("    setButtons(Apply);\n", "    setButtons(NoAdditionalButton); // TippOS : chaque choix s'applique tout de suite\n"))
os.remove(f"{A}/ui/MostUsedIcon.qml")
ecrire(f"{A}/CMakeLists.txt", f'''cmake_minimum_required(VERSION 3.16)
project(tippos-accueil-reglages)
set(PROJECT_VERSION "{V}")
set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
find_package(ECM 6.30 REQUIRED NO_MODULE)
set(CMAKE_MODULE_PATH ${{ECM_MODULE_PATH}})
include(KDEInstallDirs)
include(KDECMakeSettings)
include(KDECompilerSettings NO_POLICY_SCOPE)
include(ECMQmlModule)
find_package(Qt6 6.11 CONFIG REQUIRED COMPONENTS Core Gui Quick Qml DBus Widgets ShaderTools)
find_package(Qt6GuiPrivate REQUIRED NO_MODULE)
find_package(KF6 6.30 REQUIRED COMPONENTS Config I18n KCMUtils CoreAddons Service Package)
find_package(PlasmaActivities REQUIRED)
find_package(PlasmaActivitiesStats REQUIRED)
find_package(LibKLookAndFeel CONFIG REQUIRED)
find_package(LibKWorkspace CONFIG REQUIRED)
remove_definitions(-DQT_NO_CAST_FROM_ASCII -DQT_STRICT_ITERATORS -DQT_NO_CAST_FROM_BYTEARRAY -DQT_NO_KEYWORDS)
''' + lire(f"{A}/CMakeLists.txt"))
print("Réglages TippOS : sources prêtes")
