"""Réglages TippOS : ouverture rapide. Appelé par reglages.sh après reglages.py :  vite.py <sources de systemsettings>
Trois coûts du lancement d'origine, tous invisibles à l'écran :
 1. chaque page qui déclare « X-KDE-System-Settings-Uses-ModuleData » est chargée (dlopen du module et de toutes ses bibliothèques : libwacom, Bluetooth, KWin…)
    avant que la fenêtre existe, seulement pour savoir si la page est pertinente. Ici : après l'ouverture, une page par tour de boucle, puis la liste se met à jour ;
 2. l'arbre des catégories relit tous les fichiers .desktop à chaque niveau (plus de 700 lectures pour une trentaine de fichiers). Ici : une lecture chacun ;
 3. l'aperçu du thème sombre est une miniature faite à l'avance (voir reglages.sh).
Tout ou rien : si KDE a changé un passage visé, rien n'est écrit, on le dit (avertissement de fabrication) et Réglages reste celui de TippOS, sans l'accélération."""
import os, sys
S = sys.argv[1]
FICHIERS = {}
def lire(f):
    if f not in FICHIERS: FICHIERS[f] = open(f, encoding="utf-8").read()
    return FICHIERS[f]
def changer(f, a, b):
    s = lire(f)
    if s.count(a) != 1: raise ValueError(f"{os.path.basename(f)} a changé : {a[:70]!r} trouvé {s.count(a)} fois")
    FICHIERS[f] = s.replace(a, b)
try:
    A = f"{S}/app"
    # 1. modules chargés après l'ouverture
    changer(f"{A}/MenuItem.cpp", "    std::unique_ptr<KCModuleData> moduleData;\n};", "    std::unique_ptr<KCModuleData> moduleData;\n    bool usesModuleData = false;\n};")
    changer(f"{A}/MenuItem.cpp", "    if (data.value(QStringLiteral(\"X-KDE-System-Settings-Uses-ModuleData\"), false)) {\n        d->moduleData.reset(loadModuleData(data));\n    }\n",
            "    d->usesModuleData = data.value(QStringLiteral(\"X-KDE-System-Settings-Uses-ModuleData\"), false); // TippOS : chargé plus tard par MenuModel\n")
    changer(f"{A}/MenuItem.cpp", "KCModuleData *MenuItem::moduleData() const\n{",
            "bool MenuItem::moduleDataPending() const\n{\n    return d->usesModuleData && !d->moduleData;\n}\n\n"
            "bool MenuItem::ensureModuleData()\n{\n    if (d->usesModuleData && !d->moduleData) {\n        d->moduleData.reset(loadModuleData(d->metaData));\n    }\n    return d->moduleData != nullptr;\n}\n\n"
            "KCModuleData *MenuItem::moduleData() const\n{")
    changer(f"{A}/MenuItem.h", "    KCModuleData *moduleData() const;\n", "    KCModuleData *moduleData() const;\n    bool moduleDataPending() const;\n    bool ensureModuleData();\n")
    M = f"{A}/MenuModel.cpp"
    changer(M, "#include <QIcon>\n", "#include <QIcon>\n#include <QTimer>\n")
    changer(M, "    void connectSignals(MenuItem *item);\n", "    void connectSignals(MenuItem *item);\n    void connectItem(MenuItem *item);\n    void collect(MenuItem *item);\n    void step();\n    QList<MenuItem *> pending;\n")
    changer(M, "    } else {\n        if (auto *moduleData = item->moduleData()) {", "    } else {\n        connectItem(item);\n    }\n}\n\nvoid MenuModel::Private::connectItem(MenuItem *item)\n{\n    {\n        if (auto *moduleData = item->moduleData()) {")
    changer(M, "MenuModel::MenuModel(MenuItem *menuRoot, QObject *parent)",
            '''void MenuModel::Private::collect(MenuItem *item)
{
    if (item->menu()) {
        const auto children = item->children();
        for (auto *child : children) {
            collect(child);
        }
    } else if (item->moduleDataPending()) {
        pending.append(item);
    }
}

// Une page par tour : la fenêtre ne se fige jamais ; la pertinence d'une page (Bluetooth sans adaptateur…) se met à jour dès qu'elle est connue
void MenuModel::Private::step()
{
    while (!pending.isEmpty()) {
        MenuItem *item = pending.takeFirst();
        if (!item->ensureModuleData()) {
            continue;
        }
        connectItem(item);
        if (QModelIndex index = q->indexForItem(item); index.isValid()) {
            Q_EMIT q->dataChanged(index, index, {MenuModel::IsRelevantRole, MenuModel::AuxiliaryActionRole});
            if (const QModelIndex parentIndex = index.parent(); parentIndex.isValid()) {
                Q_EMIT q->dataChanged(parentIndex, parentIndex, {MenuModel::IsRelevantRole});
            }
        }
        break;
    }
    if (!pending.isEmpty()) {
        QTimer::singleShot(30, q, [this] {
            step();
        });
    }
}

MenuModel::MenuModel(MenuItem *menuRoot, QObject *parent)''')
    changer(M, "    d->connectSignals(menuRoot);\n}", "    d->connectSignals(menuRoot);\n    d->collect(menuRoot);\n    QTimer::singleShot(3500, this, [this] {\n        d->step();\n    });\n}")
    # 2. fichiers de catégories lus une fois
    B = f"{A}/SettingsBase.cpp"
    changer(B, '#include "tippos.h"\n', '#include "tippos.h"\n#include <QHash>\n#include <memory>\n')
    changer(B, "        const KDesktopFile file(category);\n        const KConfigGroup entry = file.desktopGroup();\n",
            "        static QHash<QString, std::shared_ptr<const KDesktopFile>> lus; // TippOS : une lecture par fichier, pas une par niveau\n        auto &lu = lus[category];\n        if (!lu) {\n            lu = std::make_shared<const KDesktopFile>(category);\n        }\n        const KDesktopFile &file = *lu;\n        const KConfigGroup entry = file.desktopGroup();\n")
except (ValueError, OSError) as e:
    print(f"::warning::Réglages : ouverture rapide non appliquée (Réglages reste celui de TippOS, plus lent au lancement) : {e}")
    sys.exit(0)
for f, s in FICHIERS.items(): open(f, "w", encoding="utf-8", newline="\n").write(s)
print("Réglages TippOS : ouverture rapide appliquée")
