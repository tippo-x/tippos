/*
    LE MOUVEMENT DE TIPPOS : la règle unique pour tout ce qui apparaît et disparaît à l'écran.

    Ouverture : 200 ms, OutCubic, opacité et 8 px de glissement.   Fermeture : 120 ms, même chemin, à l'envers.
    Fenêtres, panneaux, menus, infobulles, notifications, volume : le même geste, par ce seul fichier. KWin déplace la fenêtre entière, donc le verre,
    l'ombre et le contenu ne se séparent jamais. Le contenu ne s'anime PAS à l'ouverture (ce serait une deuxième animation par-dessus celle-ci).
    Les effets de KWin qui faisaient la même chose autrement sont coupés dans /etc/xdg/kwinrc : scale, fadingpopups, slidingpopups, slidingnotifications, login, logout, maximize.
    Agrandir et reprendre sa taille : 200 ms ; l'ancien contenu s'efface en 120 ms, pour ne pas lire deux contenus l'un sur l'autre.
    À l'intérieur des panneaux et des applis, même règle : Kirigami.Units.longDuration (200 ms) pour ce qui arrive, shortDuration * 1.2 (120 ms) pour ce qui part.
    Tout suit la vitesse d'animation des réglages ; à zéro (« Réduire les animations »), rien ne bouge.

    D'après l'effet « scale » de KWin.
    SPDX-FileCopyrightText: 2018, 2021 Vlad Zahorodnii <vlad.zahorodnii@kde.org>
    SPDX-License-Identifier: GPL-2.0-or-later
*/

"use strict";

const OUVERTURE = 200, FERMETURE = 120, GLISSEMENT = 8;

class MouvementTippOS {
    constructor() {
        effect.configChanged.connect(this.regler.bind(this));
        effect.animationEnded.connect(this.liberer.bind(this));
        effects.windowAdded.connect(this.suivre.bind(this));
        effects.windowAdded.connect(this.ouvrir.bind(this));
        effects.windowClosed.connect(this.fermer.bind(this));
        effects.windowDataChanged.connect(this.ceder.bind(this));
        for (const w of effects.stackingOrder) {
            this.suivre(w);
        }
        this.regler();
    }

    regler() {
        this.ouverture = animationTime(OUVERTURE);
        this.fermeture = animationTime(FERMETURE);
    }

    // "glisse" : opacité et 8 px ; "fondu" : opacité seule (plein écran : un décalage montrerait le bord) ; null : pas d'animation
    static genre(w) {
        const classe = w.windowClass;
        if (classe == "ksplashqml ksplashqml" || w.lockScreen || classe.startsWith("kscreenlocker_greet") || w.desktopWindow || w.dock || w.dndIcon) {
            return null;            // l'écran d'attente et le verrouillage ont leur propre fondu
        }
        if (classe.startsWith("ksmserver-logout-greeter")) {
            return "fondu";
        }
        if (w.tag == "region-editor" || w.fullScreen) {
            return null;            // capture d'écran, jeu en plein écran : tout de suite
        }
        if (w.outline) {
            return "fondu";
        }
        if (w.popupWindow || w.appletPopup || w.notification || w.criticalNotification || w.onScreenDisplay) {
            return "glisse";
        }
        if (w.hasDecoration) {
            return "glisse";
        }
        if (classe == "plasmashell plasmashell" || classe == "plasmashell org.kde.plasmashell") {
            return null;
        }
        if (!w.managed) {
            return w.utility ? null : "glisse";
        }
        return w.normalWindow || w.dialog || w.splash ? "glisse" : null;
    }

    // D'où arrive la fenêtre : du Dock pour ce qui s'ouvre juste au-dessus de lui, d'en haut pour le reste.
    static depart(w) {
        const ecran = w.screen.geometry, g = w.geometry;
        const presDuDock = (w.popupWindow || w.appletPopup) && g.y + g.height > ecran.y + ecran.height - 140 && g.y > ecran.y + 60;
        return { value1: 0, value2: presDuDock ? GLISSEMENT : -GLISSEMENT };
    }

    animer(w, entre, depart, duree) {
        const cache = { value1: depart.value1, value2: depart.value2 }, pose = { value1: 0, value2: 0 };
        const etapes = [{ type: Effect.Opacity, from: entre ? 0 : 1, to: entre ? 1 : 0 }];
        if (depart.value1 || depart.value2) {
            etapes.push({ type: Effect.Translation, from: entre ? cache : pose, to: entre ? pose : cache });
            w.setData(Effect.WindowForceBlurRole, true);       // sinon le verre attend la fin du glissement pour apparaître
            w.setData(Effect.WindowForceBackgroundContrastRole, true);
        }
        return animate({ window: w, curve: QEasingCurve.OutCubic, duration: duree, animations: etapes });
    }

    // Reprend une animation en cours là où elle en est : ouvrir puis fermer aussitôt ne fait pas de saut.
    reprendre(anims, opacite, place, duree) {
        return anims && anims.length && retarget(anims[0], opacite, duree) && (anims.length < 2 || retarget(anims[1], place, duree));
    }

    ouvrir(w) {
        if (this.ouverture < 1 || effects.hasActiveFullScreenEffect || !w.visible) {
            return;
        }
        const genre = MouvementTippOS.genre(w);
        if (!genre || !effect.grab(w, Effect.WindowAddedGrabRole)) {
            return;
        }
        w.tipposDepart = genre == "glisse" ? MouvementTippOS.depart(w) : { value1: 0, value2: 0 };
        w.tipposEntree = this.animer(w, true, w.tipposDepart, this.ouverture);
    }

    fermer(w) {
        if (this.fermeture < 1 || effects.hasActiveFullScreenEffect || !w.visible || w.skipsCloseAnimation) {
            return;
        }
        const genre = MouvementTippOS.genre(w);
        if (!genre || !effect.grab(w, Effect.WindowClosedGrabRole)) {
            return;
        }
        const depart = w.tipposDepart || (genre == "glisse" ? MouvementTippOS.depart(w) : { value1: 0, value2: 0 });
        if (!this.reprendre(w.tipposEntree, 0, depart, this.fermeture)) {
            w.tipposSortie = this.animer(w, false, depart, this.fermeture);
        }
    }

    liberer(w, animation) {
        if (animation !== undefined && w.tipposFondu && w.tipposFondu[0] == animation) {
            return;                                            // l'ancien contenu est parti, la fenêtre bouge encore : elle garde son verre
        }
        w.setData(Effect.WindowForceBlurRole, null);
        w.setData(Effect.WindowForceBackgroundContrastRole, null);
    }

    // Un autre effet a pris la fenêtre (réduction, écran qui change…) : une seule animation par objet, on lui laisse la place.
    ceder(w, role) {
        const nom = role == Effect.WindowAddedGrabRole ? "tipposEntree" : role == Effect.WindowClosedGrabRole ? "tipposSortie" : null;
        if (nom && w[nom] && effect.isGrabbed(w, role)) {
            w[nom].forEach(a => cancel(a));
            delete w[nom];
            this.liberer(w);
        }
    }

    // Barre ou Dock masqués automatiquement : ils sortent par leur bord, en entier.
    suivre(w) {
        if (!w.dock) {
            w.tipposPosee = Date.now();                        // une fenêtre qui vient de s'ouvrir choisit encore sa taille
            w.windowMaximizedStateAboutToChange.connect(this.avantTaille.bind(this));
            w.windowMaximizedStateChanged.connect(this.apresTaille.bind(this));
            w.windowFrameGeometryChanged.connect(this.deplacer.bind(this));
            return;
        }
        w.windowHiddenChanged.connect(d => {
            const duree = d.visible ? this.ouverture : this.fermeture;
            if (duree < 1 || effects.hasActiveFullScreenEffect) {
                return;
            }
            const e = d.screen.geometry, g = d.geometry, couche = g.width >= g.height;
            const bord = couche ? (g.y + g.height / 2 < e.y + e.height / 2 ? -(g.y + g.height - e.y) : e.y + e.height - g.y)
                                : (g.x + g.width / 2 < e.x + e.width / 2 ? -(g.x + g.width - e.x) : e.x + e.width - g.x);
            const dehors = { value1: couche ? 0 : bord, value2: couche ? bord : 0 }, pose = { value1: 0, value2: 0 };
            if (!this.reprendre(d.tipposDock, d.visible ? 1 : 0, d.visible ? pose : dehors, duree)) {
                d.tipposDock = this.animer(d, d.visible, dehors, duree);
            }
        });
    }

    // ─── Agrandir, reprendre sa taille (d'après l'effet « maximize » de KWin) ───
    avantTaille(w) {
        w.tipposMaxi = true;
        if (!w.visible || this.ouverture < 1) {
            return;
        }
        w.tipposAvant = Object.assign({}, w.geometry);
        this.arreterTaille(w);
        w.tipposFondu = animate({ window: w, duration: this.fermeture, animations: [{ type: Effect.CrossFadePrevious, from: 0, to: 1, curve: QEasingCurve.OutCubic }] });
    }

    apresTaille(w) {
        w.tipposMaxi = false;
        if (!w.visible || !w.tipposAvant || this.ouverture < 1) {
            return;
        }
        this.glisserTaille(w, w.tipposAvant);
    }

    glisserTaille(w, a) {
        const b = w.geometry;
        w.setData(Effect.WindowForceBlurRole, true);
        w.tipposTaille = animate({
            window: w, duration: this.ouverture, curve: QEasingCurve.OutCubic,
            animations: [
                { type: Effect.Size, from: { value1: a.width, value2: a.height }, to: { value1: b.width, value2: b.height } },
                { type: Effect.Translation, from: { value1: a.x - b.x - (b.width - a.width) / 2, value2: a.y - b.y - (b.height - a.height) / 2 }, to: { value1: 0, value2: 0 } }
            ]
        });
    }

    // Rangée d'un coup à une autre place (moitié d'écran, « Ranger les fenêtres ») : même geste que pour agrandir. Le programme de rangement pose la place
    // finale en une fois : demander à l'appli douze tailles intermédiaires la faisait trembler.
    deplacer(w, avant) {
        if (w.tipposMaxi) {
            return;                                            // c'est apresTaille qui anime
        }
        const b = w.geometry, e = w.screen.geometry;
        // Plein écran (F11) : la fenêtre grandit ou reprend sa taille avec la même règle que « agrandir », au lieu de sauter avec sa barre de titre
        const bascule = !!w.fullScreen !== !!w.tipposPlein;
        w.tipposPlein = !!w.fullScreen;
        if (bascule) {
            if (this.ouverture >= 1 && w.visible && (w.normalWindow || w.dialog) && !w.move && !w.resize && w.tipposPosee && Date.now() - w.tipposPosee >= 1000
                && Math.max(Math.abs(b.x - avant.x), Math.abs(b.y - avant.y), Math.abs(b.width - avant.width), Math.abs(b.height - avant.height)) >= 8) {
                this.arreterTaille(w);
                this.glisserTaille(w, avant);
            }
            return;
        }
        const plein = g => g.width >= e.width && g.height >= e.height;
        if (w.tipposTaille && (b.width != avant.width || b.height != avant.height)) {
            this.arreterTaille(w);                             // tirée à la souris pendant l'animation : elle suit la main tout de suite
        }
        if (this.ouverture < 1 || !w.visible || w.move || w.resize || w.fullScreen || effects.hasActiveFullScreenEffect || !(w.normalWindow || w.dialog)
            || w.popupWindow || !w.tipposPosee || Date.now() - w.tipposPosee < 1000 || plein(avant) || plein(b)
            || Math.max(Math.abs(b.x - avant.x), Math.abs(b.y - avant.y), Math.abs(b.width - avant.width), Math.abs(b.height - avant.height)) < 80) {
            return;
        }
        this.arreterTaille(w);
        this.glisserTaille(w, avant);
    }

    arreterTaille(w) {
        for (const nom of ["tipposTaille", "tipposFondu"]) {
            if (w[nom]) {
                w[nom].forEach(a => cancel(a));
                delete w[nom];
            }
        }
    }
}

new MouvementTippOS();
