import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import QtQuick.Controls as QQC2
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami
import org.kde.coreaddons as KCoreAddons
import org.kde.plasma.plasmoid
import "Textes.js" as Textes

FocusScope {
    id: page
    required property var racine
    readonly property real taille: Math.max(1, Math.min(1.5, Kirigami.Theme.defaultFont.pointSize / 10))      // texte agrandi dans « Confort »
    readonly property int cellule: Math.round(120 * taille)
    readonly property int colonnes: Math.max(3, Math.min(6, Math.floor((Screen.width - 80) / cellule)))
    readonly property int cote: Math.round(56 * Math.min(1.25, taille))          // côté d'une icône
    readonly property int deuxLignes: Math.round(36 * taille)
    readonly property int hautCellule: 14 + cote + 8 + deuxLignes + 8
    function tr(cle) { return Textes.t(cle, Qt.locale().name); }

    // Le panneau flotte à 12 px du Dock ; le verre du thème a déjà sa marge, on la complète à 20 px.
    readonly property var fenetre: Window.window
    readonly property int marge: Math.max(0, 20 - (fenetre && fenetre.leftPadding !== undefined ? fenetre.leftPadding : 0))
    onFenetreChanged: if (fenetre && fenetre.margin !== undefined) fenetre.margin = 12

    // Taille fixe : la recherche, les épingles ou une appli installée ne font jamais bouger le panneau.
    Layout.preferredWidth: colonnes * cellule + 2 * marge
    Layout.preferredHeight: Math.max(440, Math.min(Math.round(740 + (taille - 1) * 200), Screen.height - 190)) - 2 * (20 - marge)
    Layout.minimumWidth: Layout.preferredWidth; Layout.maximumWidth: Layout.preferredWidth
    Layout.minimumHeight: Layout.preferredHeight; Layout.maximumHeight: Layout.preferredHeight
    focus: true

    readonly property bool cherche: champ.text.length > 0
    // Saisie japonaise (Fcitx5) : tant qu une conversion est en cours, Entrée, flèches, Tab et Échap sont à la méthode de saisie
    readonly property bool compose: champ.inputMethodComposing || champ.preeditText.length > 0
    function fermer() { racine.expanded = false; }
    // Remis à neuf une fois fermé, pour que l'ouverture n'ait plus rien à préparer.
    function remettre() { raz.stop(); champ.text = ""; toutes.currentIndex = -1; epingles.currentIndex = -1; glisse.stop(); defile.contentY = 0; }
    Timer { id: raz; interval: 250; onTriggered: page.remettre() }
    Connections {
        target: page.racine
        function onExpandedChanged() {
            if (!page.racine.expanded) { raz.restart(); return; }
            if (raz.running) page.remettre();
            champ.forceActiveFocus();
        }
    }

    // Un seul menu contextuel pour toutes les tuiles
    function menuDe(tuile) { menu.tuile = tuile; menu.openRelative(); }
    PlasmaExtras.Menu {
        id: menu
        property var tuile: null
        readonly property string favId: tuile ? tuile.favId : ""
        readonly property bool estFavori: favId !== "" && page.racine.favoris.count >= 0 && page.racine.favoris.isFavorite(favId)
        visualParent: tuile
        placement: PlasmaExtras.Menu.BottomPosedLeftAlignedPopup
        PlasmaExtras.MenuItem {
            text: page.tr(menu.estFavori ? "detacher" : "epingler")
            icon: menu.estFavori ? "window-unpin-symbolic" : "window-pin-symbolic"
            visible: menu.favId !== ""
            onClicked: menu.estFavori ? page.racine.favoris.removeFavorite(menu.favId) : page.racine.favoris.addFavorite(menu.favId)
        }
    }

    component Filet: Rectangle { implicitHeight: 1; height: 1; color: Kirigami.Theme.textColor; opacity: .10 }
    component Titre: Texte { px: 17; font.weight: 700; leftPadding: Math.round((page.cellule - page.cote) / 2) + 2; height: Math.round(42 * page.taille); verticalAlignment: Text.AlignBottom; bottomPadding: 2 }      // plus près de ses icônes que de ce qui précède

    // Recherche
    Rectangle {
        id: recherche
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: page.marge }
        height: Math.round(50 * page.taille)
        radius: height / 2
        color: Kirigami.Theme.textColor.hslLightness > .5 ? Qt.alpha(Kirigami.Theme.textColor, .08) : Qt.alpha("white", .55)
        border { width: 1; color: Qt.alpha(Kirigami.Theme.textColor, champ.activeFocus ? .20 : .10) }
        Icone { id: loupe; anchors { left: parent.left; leftMargin: 18; verticalCenter: parent.verticalCenter } nom: "loupe"; taille: 20; opacity: .75 }
        QQC2.TextField {
            id: champ
            anchors { left: loupe.right; leftMargin: 12; right: parent.right; rightMargin: 18; top: parent.top; bottom: parent.bottom }
            padding: 0; leftPadding: 0; rightPadding: 0
            background: null
            color: Kirigami.Theme.textColor
            placeholderText: page.tr("rechercher")
            Accessible.name: page.tr("rechercher")
            placeholderTextColor: Qt.alpha(Kirigami.Theme.textColor, Kirigami.Theme.textColor.hslLightness > .5 ? .8 : .72)
            font { family: Kirigami.Theme.defaultFont.family; pixelSize: Math.round(16 * page.taille); weight: 500 }
            verticalAlignment: Text.AlignVCenter
            focus: true
            onTextChanged: resultats.texte = text
            Keys.onDownPressed: ev => page.compose ? ev.accepted = false : (page.cherche ? resultats.suivant() : page.entrer())
            Keys.onUpPressed: ev => page.compose ? ev.accepted = false : (page.cherche ? resultats.precedent() : 0)
            Keys.onTabPressed: ev => { if (page.compose) ev.accepted = false; else if (page.cherche) resultats.groupeSuivant(); else page.entrer(); }
            Keys.onBacktabPressed: ev => { if (page.compose || !page.cherche) ev.accepted = false; else resultats.groupePrecedent(); }
            Keys.onEscapePressed: ev => { if (page.compose) ev.accepted = false; else if (text.length > 0) text = ""; else page.fermer(); }
            Keys.onReturnPressed: ev => page.compose ? ev.accepted = false : page.valider()
            Keys.onEnterPressed: ev => page.compose ? ev.accepted = false : page.valider()
        }
    }
    function entrer() { const g = epingles.count > 0 ? epingles : toutes; g.currentIndex = 0; g.forceActiveFocus(); }

    Item {
        id: corps
        anchors { left: parent.left; right: parent.right; top: recherche.bottom; bottom: pied.top; leftMargin: page.marge; rightMargin: page.marge; topMargin: 8 }

        // Accueil : épinglées, puis les autres applis
        Flickable {
            id: defile
            anchors.fill: parent
            visible: !page.cherche
            clip: true
            contentWidth: width; contentHeight: colonne.height
            boundsBehavior: Flickable.StopAtBounds
            // Plus loin que cette hauteur, une icône n'est pas encore chargée (sa place, si)
            property real limite: 0
            function etendre() { limite = Math.max(limite, contentY + height * 1.6); }
            onContentYChanged: etendre()
            onHeightChanged: etendre()
            function montrer(y, haut) {
                const but = y < contentY ? (y < page.hautCellule ? 0 : y - 8) : y + haut > contentY + height ? Math.min(y + haut - height + 8, contentHeight - height) : contentY;
                if (but !== contentY) { glisse.to = but; glisse.restart(); }
            }
            NumberAnimation { id: glisse; target: defile; property: "contentY"; duration: Kirigami.Units.shortDuration; easing.type: Easing.OutCubic }
            Column {
                id: colonne
                width: defile.width
                bottomPadding: 8
                Titre { text: page.tr("epinglees"); visible: epingles.count > 0 }
                GridView {
                    id: epingles
                    width: page.colonnes * page.cellule; height: Math.ceil(count / page.colonnes) * cellHeight
                    interactive: false; keyNavigationEnabled: true; currentIndex: -1
                    cellWidth: page.cellule; cellHeight: page.hautCellule
                    highlightFollowsCurrentItem: false
                    model: page.racine.favoris
                    delegate: Tuile { hote: page; source: page.racine.favoris; proche: true }
                    onCurrentItemChanged: if (activeFocus && currentItem) defile.montrer(y + currentItem.y, cellHeight)
                    onActiveFocusChanged: if (activeFocus && currentItem) defile.montrer(y + currentItem.y, cellHeight)
                    Keys.onPressed: ev => page.clavierGrille(ev, epingles)
                    Keys.onTabPressed: { toutes.currentIndex = 0; toutes.forceActiveFocus(); }
                    Keys.onBacktabPressed: champ.forceActiveFocus()
                }
                Item { width: 1; height: 4; visible: epingles.count > 0 }
                Titre { text: page.tr("toutes") }
                GridView {
                    id: toutes
                    width: page.colonnes * page.cellule; height: Math.ceil(count / page.colonnes) * cellHeight
                    interactive: false; keyNavigationEnabled: true; currentIndex: -1
                    cellWidth: page.cellule; cellHeight: page.hautCellule
                    highlightFollowsCurrentItem: false
                    model: page.racine.reste
                    delegate: Tuile { hote: page; source: page.racine.reste; proche: toutes.y + y < defile.limite }
                    onCurrentItemChanged: if (activeFocus && currentItem) defile.montrer(y + currentItem.y, cellHeight)
                    onActiveFocusChanged: if (activeFocus && currentItem) defile.montrer(y + currentItem.y, cellHeight)
                    Keys.onPressed: ev => page.clavierGrille(ev, toutes)
                    Keys.onTabPressed: compte.forceActiveFocus(Qt.TabFocusReason)
                    Keys.onBacktabPressed: champ.forceActiveFocus()
                }
            }
        }
        Defilement { vue: defile }
        // Résultats de recherche : applis, réponse, réglages, fichiers, actions, web
        Resultats {
            id: resultats
            anchors { fill: parent; topMargin: 8 }
            visible: page.cherche
            racine: page.racine
            onFermer: page.fermer()
        }
        Filet { anchors { left: parent.left; right: parent.right } opacity: !page.cherche && defile.contentY > 2 ? .10 : 0; Behavior on opacity { enabled: page.racine.expanded; NumberAnimation { duration: Kirigami.Units.shortDuration } } }
    }

    // Pied : le compte à gauche, les raccourcis et l'alimentation à droite
    Item {
        id: pied
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: page.marge; rightMargin: page.marge; bottomMargin: Math.max(0, page.marge - 4) }
        height: 64
        Filet { width: parent.width }
        KCoreAddons.KUser { id: utilisateur }
        Bouton {
            id: compte
            plein: false
            hauteur: 48
            implicitWidth: identite.implicitWidth + 24
            anchors { left: parent.left; leftMargin: -6; bottom: parent.bottom }
            Accessible.name: page.tr("compte")
            onClicked: { page.racine.systeme.lancer("systemsettings kcm_users"); page.fermer(); }
            contentItem: Row {
                id: identite
                leftPadding: 6; spacing: 12
                Rectangle {
                    width: 36; height: 36; radius: 18
                    anchors.verticalCenter: parent.verticalCenter
                    gradient: Gradient { GradientStop { position: 0; color: "#6a8dff" } GradientStop { position: 1; color: "#8a5bff" } }
                    Texte { anchors.centerIn: parent; color: "white"; px: 16; font.weight: 700; text: (utilisateur.fullName || utilisateur.loginName || "?").charAt(0).toUpperCase() }
                    Loader { anchors.fill: parent; active: String(utilisateur.faceIconUrl) !== ""; sourceComponent: Kirigami.ShadowedImage { radius: 18; color: "transparent"; source: utilisateur.faceIconUrl; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(96, 96); visible: status === Image.Ready } }
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    Texte { text: utilisateur.fullName || utilisateur.loginName; px: 15; font.weight: 650 }
                    Texte { text: page.tr("compte"); px: 12.5; second: true }
                }
            }
        }
        Row {
            anchors { right: parent.right; bottom: parent.bottom; bottomMargin: 4 }
            spacing: 8
            Bouton { nom: "dossier"; text: page.tr("fichiers"); onClicked: { page.racine.systeme.lancer("dolphin"); page.fermer(); } }
            Bouton { nom: "reglages"; text: page.tr("reglages"); onClicked: { page.racine.systeme.lancer("systemsettings"); page.fermer(); } }
            Bouton {
                id: marche
                nom: "marche"; bulle: page.tr("arreter")
                KeyNavigation.tab: champ
                onClicked: alimentation.openRelative()
                PlasmaExtras.Menu {
                    id: alimentation
                    visualParent: marche
                    placement: PlasmaExtras.Menu.TopPosedRightAlignedPopup
                    PlasmaExtras.MenuItem { text: page.tr("verrouiller"); icon: "system-lock-screen-symbolic"; onClicked: page.racine.session.lock() }
                    PlasmaExtras.MenuItem { text: page.tr("deconnexion"); icon: "system-log-out-symbolic"; onClicked: page.racine.session.requestLogout() }
                    PlasmaExtras.MenuItem { text: page.tr("veille"); icon: "system-suspend-symbolic"; onClicked: page.racine.session.suspend() }
                    PlasmaExtras.MenuItem { text: page.tr("redemarrer"); icon: "system-reboot-symbolic"; onClicked: page.racine.session.requestReboot() }
                    PlasmaExtras.MenuItem { text: page.tr("windows"); icon: "system-reboot-symbolic"; visible: page.racine.systeme.aWindows; onClicked: page.racine.systeme.versWindows() }
                    PlasmaExtras.MenuItem { text: page.tr("eteindre"); icon: "system-shutdown-symbolic"; onClicked: page.racine.session.requestShutdown() }
                }
            }
        }
    }
    function valider() { if (cherche) resultats.valider(); }
    function clavierGrille(ev, grille) {
        if (ev.key === Qt.Key_Escape) { champ.forceActiveFocus(); ev.accepted = true; }
        else if (ev.key === Qt.Key_Down && grille !== toutes && Math.floor(grille.currentIndex / colonnes) === Math.floor((grille.count - 1) / colonnes)) { toutes.currentIndex = Math.min(toutes.count - 1, grille.currentIndex % colonnes); toutes.forceActiveFocus(); ev.accepted = true; }
        else if (ev.key === Qt.Key_Up && grille.currentIndex < colonnes) { if (grille === toutes && epingles.count > 0) { epingles.currentIndex = Math.min(epingles.count - 1, Math.floor((epingles.count - 1) / colonnes) * colonnes + grille.currentIndex); epingles.forceActiveFocus(); } else champ.forceActiveFocus(); ev.accepted = true; }
        else if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) { if (grille.currentItem) grille.currentItem.lancer(); ev.accepted = true; }
        else if (ev.text.length === 1 && ev.text.charCodeAt(0) > 32) { champ.forceActiveFocus(); champ.text += ev.text; ev.accepted = true; }
    }
}
