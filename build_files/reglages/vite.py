"""Réglages TippOS : ouverture rapide. Appelé par reglages.sh après reglages.py :  vite.py <sources de systemsettings>
Trois coûts du lancement d'origine, tous invisibles à l'écran :
 1. chaque page qui déclare « X-KDE-System-Settings-Uses-ModuleData » est chargée (dlopen du module et de toutes ses bibliothèques : libwacom, Bluetooth, KWin…)
    avant que la fenêtre existe, seulement pour savoir si la page est pertinente et si elle a une action auxiliaire (interrupteur). Ici : la liste s'affiche dès
    l'ouverture AVEC la pertinence du dernier lancement (~/.cache/systemsettings/pertinence.txt) ; les pages qui avaient une action auxiliaire VISIBLE (le Bluetooth quand
    un adaptateur existe) sont chargées tout de suite (leur interrupteur est dans la ligne) ; les autres sont vérifiées 3,5 s plus tard, une par tour, et la liste ne bouge que si le matériel a changé depuis. Premier lancement,
    sans cache : rien n'est masqué ni ajouté cette fois-là (le cache s'écrit pour le suivant), aucun saut ;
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

ITEM_CPP = r'''bool MenuItem::moduleDataPending() const
{
    return d->usesModuleData && !d->moduleData;
}

bool MenuItem::ensureModuleData()
{
    if (d->usesModuleData && !d->moduleData) {
        d->moduleData.reset(loadModuleData(d->metaData));
    }
    return d->moduleData != nullptr;
}

// Tant que la page n'est pas vérifiée, on montre la valeur du dernier lancement
bool MenuItem::pertinent()
{
    if (d->gele) {
        return d->montre;
    }
    return !d->moduleData || d->moduleData->isRelevant();
}

void MenuItem::figerPertinence(bool montre)
{
    d->gele = true;
    d->montre = montre;
}

void MenuItem::degeler()
{
    d->gele = false;
}

KCModuleData *MenuItem::moduleData() const
{'''
MODEL_CPP = r'''QString MenuModel::Private::fichierCache() const
{
    return QStandardPaths::writableLocation(QStandardPaths::GenericCacheLocation) + u"/systemsettings/pertinence.txt"_s;
}

void MenuModel::Private::lireCache()
{
    QFile f(fichierCache());
    if (!f.open(QIODevice::ReadOnly)) {
        return;
    }
    while (!f.atEnd()) {
        const QList<QByteArray> c = f.readLine().trimmed().split(' ');
        if (c.size() == 3) {
            cache.insert(QString::fromUtf8(c.at(0)), {c.at(1) == "1", c.at(2) == "1"});
        }
    }
}

void MenuModel::Private::ecrireCache()
{
    QHash<QString, QPair<bool, bool>> tout = cache;
    for (auto it = actuel.cbegin(); it != actuel.cend(); ++it) {
        tout.insert(it.key(), it.value());
    }
    QDir().mkpath(QFileInfo(fichierCache()).absolutePath());
    QSaveFile f(fichierCache());
    if (!f.open(QIODevice::WriteOnly)) {
        return;
    }
    for (auto it = tout.cbegin(); it != tout.cend(); ++it) {
        f.write(it.key().toUtf8() + (it.value().first ? " 1" : " 0") + (it.value().second ? " 1\n" : " 0\n"));
    }
    f.commit();
}

void MenuModel::Private::collect(MenuItem *item)
{
    if (item->menu()) {
        const auto children = item->children();
        for (auto *child : children) {
            collect(child);
        }
    } else if (item->moduleDataPending()) {
        const auto connu = cache.constFind(item->metaData().pluginId());
        if (connu != cache.constEnd() && connu->second) {
            item->ensureModuleData(); // une action auxiliaire (interrupteur) s'affiche dans la ligne : elle doit exister dès l'ouverture
        }
        if (item->moduleDataPending()) {
            item->figerPertinence(connu == cache.constEnd() || connu->first);
            pending.append(item);
        }
    }
}

// Une page par tour : la fenêtre ne se fige jamais. La liste ne change que si la réponse diffère de celle du dernier lancement (matériel changé)
void MenuModel::Private::step()
{
    while (!pending.isEmpty()) {
        MenuItem *item = pending.takeFirst();
        if (!item->ensureModuleData()) {
            continue;
        }
        const QString id = item->metaData().pluginId();
        const bool pertinent = item->moduleData()->isRelevant();
        const QAction *action = item->moduleData()->auxiliaryAction();
        const bool auxiliaire = action && action->isVisible(); // seule une action visible (interrupteur dans la ligne) justifie un chargement avant l'ouverture
        actuel.insert(id, {pertinent, auxiliaire});
        const auto connu = cache.constFind(id);
        const bool change = connu != cache.constEnd() && (connu->first != pertinent || (auxiliaire && !connu->second));
        connectItem(item);
        if (change) {
            item->degeler();
            if (QModelIndex index = q->indexForItem(item); index.isValid()) {
                Q_EMIT q->dataChanged(index, index, {MenuModel::IsRelevantRole, MenuModel::AuxiliaryActionRole});
                if (const QModelIndex parentIndex = index.parent(); parentIndex.isValid()) {
                    Q_EMIT q->dataChanged(parentIndex, parentIndex, {MenuModel::IsRelevantRole});
                }
            }
        }
        break;
    }
    if (!pending.isEmpty()) {
        QTimer::singleShot(30, q, [this] {
            step();
        });
    } else {
        ecrireCache();
    }
}

MenuModel::MenuModel(MenuItem *menuRoot, QObject *parent)'''
try:
    A = f"{S}/app"
    I = f"{A}/MenuItem.cpp"
    changer(I, "    std::unique_ptr<KCModuleData> moduleData;\n};", "    std::unique_ptr<KCModuleData> moduleData;\n    bool usesModuleData = false;\n    bool gele = false;\n    bool montre = true;\n};")
    changer(I, '    if (data.value(QStringLiteral("X-KDE-System-Settings-Uses-ModuleData"), false)) {\n        d->moduleData.reset(loadModuleData(data));\n    }\n',
            '    d->usesModuleData = data.value(QStringLiteral("X-KDE-System-Settings-Uses-ModuleData"), false); // TippOS : chargé par MenuModel\n')
    changer(I, "KCModuleData *MenuItem::moduleData() const\n{", ITEM_CPP)
    changer(f"{A}/MenuItem.h", "    KCModuleData *moduleData() const;\n", "    KCModuleData *moduleData() const;\n    bool moduleDataPending() const;\n    bool ensureModuleData();\n    bool pertinent();\n    void figerPertinence(bool montre);\n    void degeler();\n")
    M = f"{A}/MenuModel.cpp"
    changer(M, "#include <QIcon>\n", "#include <KPluginMetaData>\n#include <QDir>\n#include <QFile>\n#include <QFileInfo>\n#include <QHash>\n#include <QIcon>\n#include <QPair>\n#include <QSaveFile>\n#include <QStandardPaths>\n#include <QTimer>\n")
    changer(M, "    void connectSignals(MenuItem *item);\n", "    void connectSignals(MenuItem *item);\n    void connectItem(MenuItem *item);\n    void collect(MenuItem *item);\n    void step();\n    QString fichierCache() const;\n    void lireCache();\n    void ecrireCache();\n    QList<MenuItem *> pending;\n    QHash<QString, QPair<bool, bool>> cache; // pertinente, action auxiliaire (dernier lancement)\n    QHash<QString, QPair<bool, bool>> actuel;\n")
    changer(M, "    } else {\n        if (auto *moduleData = item->moduleData()) {", "    } else {\n        connectItem(item);\n    }\n}\n\nvoid MenuModel::Private::connectItem(MenuItem *item)\n{\n    {\n        if (auto *moduleData = item->moduleData()) {")
    changer(M, "                    Q_EMIT q->dataChanged(index, index, {MenuModel::IsRelevantRole});\n", "                    item->degeler();\n                    Q_EMIT q->dataChanged(index, index, {MenuModel::IsRelevantRole});\n")
    changer(M, "theData.setValue(!mi->moduleData() || mi->moduleData()->isRelevant());", "theData.setValue(mi->pertinent());")
    changer(M, "MenuModel::MenuModel(MenuItem *menuRoot, QObject *parent)", MODEL_CPP)
    changer(M, "    d->connectSignals(menuRoot);\n}", "    d->lireCache();\n    d->collect(menuRoot);\n    d->connectSignals(menuRoot);\n    QTimer::singleShot(3500, this, [this] {\n        d->step();\n    });\n}")
    B = f"{A}/SettingsBase.cpp"
    changer(B, '#include "tippos.h"\n', '#include "tippos.h"\n#include <QHash>\n#include <memory>\n')
    changer(B, "        const KDesktopFile file(category);\n        const KConfigGroup entry = file.desktopGroup();\n",
            "        static QHash<QString, std::shared_ptr<const KDesktopFile>> lus; // TippOS : une lecture par fichier, pas une par niveau\n        auto &lu = lus[category];\n        if (!lu) {\n            lu = std::make_shared<const KDesktopFile>(category);\n        }\n        const KDesktopFile &file = *lu;\n        const KConfigGroup entry = file.desktopGroup();\n")
except (ValueError, OSError) as e:
    print(f"::warning::Réglages : ouverture rapide non appliquée (Réglages reste celui de TippOS, plus lent au lancement) : {e}")
    sys.exit(0)
for f, s in FICHIERS.items(): open(f, "w", encoding="utf-8", newline="\n").write(s)
print("Réglages TippOS : ouverture rapide appliquée")
