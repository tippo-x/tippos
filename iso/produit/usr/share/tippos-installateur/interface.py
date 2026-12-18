"""Installateur TippOS : les écrans (GTK 4). Le travail est fait par moteur.py."""
import os, re, sys, threading
import gi
gi.require_version("Gtk", "4.0"); gi.require_version("Gdk", "4.0"); gi.require_version("Gsk", "4.0"); gi.require_version("Graphene", "1.0")
from gi.repository import Gdk, Gio, GLib, Graphene, Gsk, Gtk, Pango, PangoCairo
import moteur
from textes import AUTRES, DISPOSITIONS, PRINCIPALES, texte
ICI = os.path.dirname(os.path.abspath(__file__)); CLASSIQUE = 10
JAMAIS = Gtk.PolicyType.NEVER; CENTRE = Gtk.Align.CENTER; DEBUT = Gtk.Align.START; FIN = Gtk.Align.END
ICONES = dict(          # traits de 1,9 dans un carré de 24, comme partout dans TippOS
    clavier="M6 6h12a3.5 3.5 0 0 1 3.5 3.5v5.5a3.5 3.5 0 0 1 -3.5 3.5h-12a3.5 3.5 0 0 1 -3.5 -3.5v-5.5a3.5 3.5 0 0 1 3.5 -3.5zM6.5 10h.1M10.2 10h.1M13.9 10h.1M17.5 10h.1M8 14.5h8",
    wifi="M3 9.5a13 13 0 0 1 18 0M6.2 13a8.5 8.5 0 0 1 11.6 0M9.3 16.4a4 4 0 0 1 5.4 0M12 19.6h.1",
    disque="M6.5 6h11a3.5 3.5 0 0 1 3.5 3.5v5a3.5 3.5 0 0 1 -3.5 3.5h-11a3.5 3.5 0 0 1 -3.5 -3.5v-5a3.5 3.5 0 0 1 3.5 -3.5zM7 14.5h5M16.8 14.5h.1",
    usb="M9.5 9.5h5a3 3 0 0 1 3 3v5.5a3 3 0 0 1 -3 3h-5a3 3 0 0 1 -3 -3v-5.5a3 3 0 0 1 3 -3zM9 9.5V4h6v5.5M11 6.7h.1M13 6.7h.1",
    compte="M8 8.2a4 4 0 1 1 8 0a4 4 0 1 1 -8 0zM4.5 20a7.5 7.5 0 0 1 15 0",
    resume="M9.5 6.5H20M9.5 12H20M9.5 17.5H20M4.5 6.5h.1M4.5 12h.1M4.5 17.5h.1",
    telecharger="M12 4v11M7.2 10.7 12 15.5l4.8-4.8M5 20h14",
    alerte="M10.3 4.5 2.9 17.3a2 2 0 0 0 1.7 3h14.8a2 2 0 0 0 1.7-3L13.7 4.5a2 2 0 0 0-3.4 0zM12 9.5v4.2M12 17h.1",
    cable="M8 4h8a4 4 0 0 1 4 4v8a4 4 0 0 1-4 4H8a4 4 0 0 1-4-4V8a4 4 0 0 1 4-4zM8.8 20v-4.2h6.4V20M9 8.2v2.6M12 8.2v2.6M15 8.2v2.6",
    cadenas="M8 10.5h8a3 3 0 0 1 3 3v4a3 3 0 0 1 -3 3h-8a3 3 0 0 1 -3 -3v-4a3 3 0 0 1 3 -3zM8 10.5V7.5a4 4 0 0 1 8 0v3",
    coche="m5 12.5 4.5 4.5L19 7.5",
    bouclier="M12 3.2 4.8 6v5.5c0 4.4 3 7.7 7.2 9.3 4.2-1.6 7.2-4.9 7.2-9.3V6zM9 12l2.2 2.2 4-4.2",
    ampoule="M9.5 18.5h5M10.5 21.3h3M12 2.8a6.3 6.3 0 0 0-3.9 11.2c.6.5 1 1.2 1 1.8h5.8c0-.6.4-1.3 1-1.8A6.3 6.3 0 0 0 12 2.8z",
    loupe="M4.5 10.8a6.3 6.3 0 1 1 12.6 0a6.3 6.3 0 1 1 -12.6 0zM15.5 15.5l5 5",
    oeil="M2.5 12S6 5.5 12 5.5 21.5 12 21.5 12 18 18.5 12 18.5 2.5 12 2.5 12zM9 12a3 3 0 1 1 6 0a3 3 0 1 1 -6 0z",
    signal2="M6.2 13a8.5 8.5 0 0 1 11.6 0M9.3 16.4a4 4 0 0 1 5.4 0M12 19.6h.1", signal1="M9.3 16.4a4 4 0 0 1 5.4 0M12 19.6h.1")
ETAPES = ("r_langue", "n_clavier", "n_internet", "r_disque", "n_compte", "n_installation"); RANG = {"secure": 1, "clavier": 1, "internet": 2, "disque": 3, "compte": 4, "resume": 5, "cours": 5, "erreur": 5, "fini": 6}
ECHELLE = 1.0

def px(n): return round(n * ECHELLE)
def marges(k): return {c: px(v) if c.startswith("margin") else v for c, v in k.items()}
def echelle(largeur, hauteur):
    """Les mesures sont faites pour un écran de 1080 lignes : on agrandit tout sur les écrans plus fins, jamais l'inverse."""
    return max(1, int(min(largeur / 1920, hauteur / 1080) * 4) / 4)

def boite(vertical=True, espace=0, *enfants, css=(), **k):
    b = Gtk.Box(orientation=Gtk.Orientation.VERTICAL if vertical else Gtk.Orientation.HORIZONTAL, spacing=px(espace), **marges(k))
    for c in css: b.add_css_class(c)
    for e in enfants: b.append(e)
    return b

def etiquette(t="", *css, x=0.0, retour=True, **k):
    if "ellipsize" in k or (retour and not x): k = {"max_width_chars": 1, "hexpand": True, **k}          # un texte long passe à la ligne ou se coupe : il n'élargit jamais le panneau
    l = Gtk.Label(label=t, xalign=x, wrap=retour, wrap_mode=Pango.WrapMode.WORD_CHAR, justify=Gtk.Justification.CENTER if x == .5 else Gtk.Justification.LEFT, **marges(k))
    for c in css: l.add_css_class(c)
    return l

def bouton(t, action, *css, **k):
    b = Gtk.Button(**({"label": t} if isinstance(t, str) else {"child": t}), **marges(k)); b.connect("clicked", lambda _: action())
    for c in css: b.add_css_class(c)
    return b

def cadre(enfant, hauteur):
    """Carte aussi haute que son contenu ; au-delà de `hauteur`, elle défile et le panneau garde sa taille."""
    d = defilant(enfant, propagate_natural_height=True, max_content_height=px(hauteur), valign=DEBUT, overflow=Gtk.Overflow.HIDDEN); d.add_css_class("groupe"); return d
def defilant(enfant, **k): return Gtk.ScrolledWindow(child=enfant, vexpand=True, hscrollbar_policy=JAMAIS, **marges(k))
def basculer(w, classe, oui): (w.add_css_class if oui else w.remove_css_class)(classe)
def vider(b):
    while (e := b.get_first_child()): b.remove(e)

def fond(travail, suite=lambda r: None):
    """Fait `travail` hors de l'interface, puis appelle `suite(résultat)` dans l'interface."""
    def faire():
        r = travail(); GLib.idle_add(lambda: (suite(r), False)[1])
    threading.Thread(target=faire, daemon=True).start()

class Icone(Gtk.Widget):
    """Icône au trait, nette à toutes les tailles. Elle prend la couleur du texte ; `dessous` est dessiné derrière, en plus pâle."""
    __gtype_name__ = "TipposIcone"
    def __init__(s, nom, taille=22, trait=1.9, dessous=None, css=(), **k):
        super().__init__(**{"halign": CENTRE, "valign": CENTRE, "can_target": False, **marges(k)}); s.taille = px(taille); s.set_size_request(s.taille, s.taille)
        s.traces = [(Gsk.Path.parse(ICONES[n]), a) for n, a in ((dessous, .28), (nom, 1)) if n]; s.trait = Gsk.Stroke.new(trait); s.trait.set_line_cap(Gsk.LineCap.ROUND); s.trait.set_line_join(Gsk.LineJoin.ROUND)
        for c in css: s.add_css_class(c)
    def do_snapshot(s, sn):
        e = s.taille / 24; sn.translate(Graphene.Point().init((s.get_width() - s.taille) / 2, (s.get_height() - s.taille) / 2)); sn.scale(e, e)
        for p, a in s.traces: c = s.get_color().copy(); c.alpha *= a; sn.append_stroke(p, s.trait, c)

def au_centre(w, *css):
    b = Gtk.CenterBox(center_widget=w, halign=CENTRE, valign=CENTRE)
    for c in css: b.add_css_class(c)
    return b
def tuile(nom, couleur, grande=False): return au_centre(Icone(nom, 30 if grande else 22), "tuile", couleur, *(["grande"] if grande else []))
def filet(gauche=16, droite=16): return boite(css=("filet",), margin_start=gauche, margin_end=droite)
def secret(nom=""):
    """Champ de mot de passe avec notre œil : (le champ, ce qu'il faut poser dans la page)."""
    m = Gtk.PasswordEntry(hexpand=True); o = Gtk.Overlay(child=m, hexpand=True)
    def voir(): d = m.get_delegate(); d.set_visibility(not d.get_visibility())
    oeil = bouton(Icone("oeil", 19), voir, "oeil", halign=FIN, valign=CENTRE, margin_end=7)
    oeil.update_property([Gtk.AccessibleProperty.LABEL], [nom or "Show or hide the password"]); oeil.set_tooltip_text(nom or None); o.add_overlay(oeil); return m, o

class Verre(Gtk.Box):
    """Panneau de verre : le fond d'écran, déjà flouté, dessiné exactement à sa place derrière le panneau. L'ombre et l'arrondi viennent de style.css."""
    __gtype_name__ = "TipposVerre"; flous = {}
    def __init__(s, flou="fond-flou", teinte="rgba(22,22,40,0.80)", rayon=20, reflet=.14, css=(), **k):
        super().__init__(orientation=Gtk.Orientation.VERTICAL, overflow=Gtk.Overflow.HIDDEN, **k); s.rayon, s.reflet = px(rayon), reflet; s.teinte = Gdk.RGBA(); s.teinte.parse(teinte)
        if flou not in Verre.flous: Verre.flous[flou] = Gdk.Texture.new_from_filename(f"{ICI}/{flou}.jpg")
        s.flou = Verre.flous[flou]
        for c in ("verre", *css): s.add_css_class(c)
    def do_snapshot(s, sn):
        r = Graphene.Rect().init(0, 0, s.get_width(), s.get_height()); rr = Gsk.RoundedRect(); rr.init_from_rect(r, s.rayon)
        racine = s.get_root(); ok, p = s.compute_point(racine, Graphene.Point().init(0, 0)) if racine else (False, None)
        if ok:
            L, H = racine.get_width(), racine.get_height(); l, h = s.flou.get_width(), s.flou.get_height(); e = max(L / l, H / h)
            sn.append_scaled_texture(s.flou, Gsk.ScalingFilter.LINEAR, Graphene.Rect().init((L - l * e) / 2 - p.x, (H - h * e) / 2 - p.y, l * e, h * e))
        sn.append_color(s.teinte, r)
        for alpha, dy, large in ((s.reflet, ECHELLE, 0), (.22, 0, .5 * ECHELLE)): c = Gdk.RGBA(); c.parse(f"rgba(255,255,255,{alpha})"); sn.append_inset_shadow(rr, c, 0, dy, large, 0)
        e = s.get_first_child()
        while e: s.snapshot_child(e, sn); e = e.get_next_sibling()

class Installateur(Gtk.ApplicationWindow):
    def __init__(s, app):
        super().__init__(application=app, title="TippOS"); s.set_default_size(1280, 800); s.fullscreen()
        s.lg = "en"; s.nom_langue = ""; s.poids = 0; s.fuseau_vu = ""; s.travail = None; s.reseau = False; s.suite = None; s.ici = "langue"
        s.c = dict(locale="", disposition="", variante="", seconde="", fuseau="", disque=None, nom="", identifiant="", empreinte="", image=moteur.variante()); s.c["local"] = moteur.dans_la_cle(s.c["image"])          # clé complète : aucune étape n'attend Internet
        m = Gdk.Display.get_default().get_monitors(); z = m[0].get_geometry() if len(m) else None; L, H = (z.width, z.height) if z else (1920, 1080)
        global ECHELLE; ECHELLE = echelle(L, H); large = min(1244, max(940, L / ECHELLE - 100))          # même largeur dans toutes les langues
        # Nos textes japonais et coréens en vraie graisse : la police CJK de l'ISO n'a que le maigre. Un signe absent retombe sur elle.
        for n in ("ja", "ko"):
            try: PangoCairo.FontMap.get_default().add_font_file(f"{ICI}/textes-{n}.ttf")
            except (AttributeError, GLib.Error): pass
        g = Gtk.Settings.get_default()          # lettres dessinées à leur vraie place, sans arrondi au pixel ni frange de couleur
        for n, v in (("gtk-font-rendering", getattr(Gtk, "FontRendering", None) and Gtk.FontRendering.MANUAL), ("gtk-xft-antialias", 1), ("gtk-xft-hinting", 0), ("gtk-xft-hintstyle", "hintnone"), ("gtk-xft-rgba", "none"), ("gtk-hint-font-metrics", False)):
            if v is not None and g.find_property(n): g.set_property(n, v)
        p = Gtk.CssProvider(); p.load_from_string(re.sub(r"(\d*\.?\d+)px", lambda n: f"{float(n[1]) * ECHELLE:g}px", open(f"{ICI}/style.css", encoding="utf-8").read())); Gtk.StyleContext.add_provider_for_display(Gdk.Display.get_default(), p, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION + 10)
        s.logo = Gdk.Texture.new_from_filename(f"{ICI}/logo.png"); image = lambda n: Gtk.Picture(paintable=Gdk.Texture.new_from_filename(f"{ICI}/{n}.jpg"), content_fit=Gtk.ContentFit.COVER, can_shrink=True)
        s.voile = Gtk.Revealer(child=image("fond-voile"), transition_type=Gtk.RevealerTransitionType.CROSSFADE, transition_duration=420, can_target=False)          # fond doux de l'accueil, comme l'écran de connexion
        o = Gtk.Overlay(child=image("fond")); o.add_overlay(s.voile); s.set_child(o)
        s.grand = Gtk.Stack(transition_type=Gtk.StackTransitionType.CROSSFADE, transition_duration=220); o.add_overlay(s.grand)
        s.grand.add_named(s.page_langue(), "langue"); s.grand.add_named(s.page_autres(), "autres"); GLib.idle_add(lambda: (s.voile.set_reveal_child(s.ici == "langue"), False)[1])
        s.pages = Gtk.Stack(transition_type=Gtk.StackTransitionType.SLIDE_LEFT_RIGHT, transition_duration=220, vexpand=True)
        s.gauche = boite(False, 10, hexpand=True); s.droite = boite(False, 10); s.pied = boite(False, 10, s.gauche, s.droite, margin_top=20)
        marque = boite(False, 12, Gtk.Image(paintable=s.logo, pixel_size=px(36)), etiquette("TippOS", "marque", retour=False), margin_start=30, margin_top=36); marque.set_size_request(-1, px(56))
        s.etapes = boite(True, 4, margin_start=20, margin_end=19); s.cote = boite(True, 24, marque, s.etapes, css=("cote",), visible=large >= 1100); s.cote.set_size_request(px(270), -1)
        v = Verre(halign=CENTRE, valign=CENTRE); v.set_size_request(px(large), px(640))
        v.append(boite(False, 0, s.cote, boite(True, 0, s.pages, s.pied, hexpand=True, margin_top=36, margin_bottom=32, margin_start=36, margin_end=36), vexpand=True)); s.grand.add_named(v, "etapes")
        t = Gtk.EventControllerKey(propagation_phase=Gtk.PropagationPhase.CAPTURE); t.connect("key-pressed", s.touche); s.add_controller(t)
        fond(moteur.fuseau, lambda z: setattr(s, "fuseau_vu", z)); s.mesurer()
    def t(s, cle, *a): return texte(cle, s.lg, *a)
    def mesurer(s): fond(lambda: s.c["local"] or moteur.poids(s.c["image"]), lambda n: setattr(s, "poids", n or s.poids))

    # ─── Langue ───
    def page_langue(s):
        logo = Gtk.Image(paintable=s.logo, pixel_size=px(104), halign=CENTRE); logo.add_css_class("logo")
        s.mots = Gtk.Stack(transition_type=Gtk.StackTransitionType.CROSSFADE, transition_duration=700); s.tour = 0
        for p in PRINCIPALES: s.mots.add_named(boite(True, 4, etiquette(p[2], "bienvenue", x=.5, retour=False), etiquette(texte("choisir", p[0]), "accueil", x=.5, retour=False)), p[0])
        s.tourner()
        g = Gtk.Grid(row_spacing=px(16), column_spacing=px(16), halign=CENTRE, column_homogeneous=True, margin_top=px(44))
        for i, p in enumerate(PRINCIPALES):
            v = Verre("fond-voile-flou", "rgba(28,28,48,0.46)", reflet=.16, css=("langue",)); v.set_size_request(px(240), px(72))
            v.append(bouton(p[1], lambda p=p: s.choisir_langue(p[0], p[1], p[3], p[4], p[5], "", p[6]), "langue", hexpand=True, vexpand=True)); g.attach(v, i % 3, i // 3, 1, 1)
        a = bouton("Other languages", lambda: s.aller("autres"), "lien", halign=CENTRE, margin_top=24)
        return boite(True, 0, logo, boite(True, 0, s.mots, margin_top=24), g, a, valign=CENTRE, halign=CENTRE)
    def tourner(s):
        def suivant():
            if s.ici != "langue": return False
            s.tour = (s.tour + 1) % len(PRINCIPALES); s.mots.set_visible_child_name(PRINCIPALES[s.tour][0]); return True
        GLib.timeout_add(2600, suivant)
    def page_autres(s):
        v = Verre(halign=CENTRE, valign=CENTRE); v.set_size_request(px(680), px(640)); l = boite(); bs = []
        s.recherche = Gtk.Entry(placeholder_text="Search"); s.recherche.add_css_class("loupe"); o = Gtk.Overlay(child=s.recherche); o.add_overlay(Icone("loupe", 19, halign=DEBUT, margin_start=16, css=("faible",)))
        for i, a in enumerate(sorted(AUTRES, key=lambda a: a[1].casefold())):
            b = bouton(boite(False, 12, etiquette(a[1], "fort", retour=False, hexpand=True), etiquette(a[2], "petit", retour=False)), lambda a=a: s.choisir_langue(a[0], a[1], a[3], a[4], a[5], a[6], a[7]), "carte"); b.set_size_request(-1, px(51 if i else 52))
            e = boite(True, 0, *([filet()] if i else []), b); bs.append((f"{a[1]} {a[2]} {a[3]}".casefold(), e)); l.append(e)
        s.recherche.connect("changed", lambda e: [b.set_visible(e.get_text().casefold() in n) for n, b in bs])
        d = defilant(l, overflow=Gtk.Overflow.HIDDEN); d.add_css_class("groupe")
        v.append(boite(True, 18, o, d, bouton("Back", lambda: s.aller("langue"), halign=DEBUT), margin_top=28, margin_bottom=28, margin_start=28, margin_end=28, vexpand=True)); return v
    def choisir_langue(s, lg, nom, locale, disposition, variante, seconde, fuseau):
        s.lg, s.nom_langue = lg, nom; s.c.update(locale=f"{locale}.UTF-8", disposition=disposition, variante=variante, seconde=seconde, fuseau=s.fuseau_vu or fuseau)
        vider(s.pages)
        for n in ("secure", "clavier", "internet", "disque", "compte", "resume", "cours", "fini", "erreur"): s.pages.add_named(getattr(s, f"page_{n}")(), n)
        s.appliquer_clavier(); s.aller("secure" if moteur.bloque_par_secure_boot(s.c["image"]) else "clavier")

    # ─── Cadre commun ───
    def page(s, titre, sous, icone, couleur, *corps, espace=14, attention=False):
        mots = boite(True, 3, etiquette(s.t(titre), "titre"), etiquette(s.t(sous), "sous", *(["attention"] if attention else [])), valign=CENTRE, hexpand=True); tete = boite(False, 16, tuile(icone, couleur, True), mots); tete.set_size_request(-1, px(56))
        return boite(True, 24, tete, boite(True, espace, *corps, vexpand=True))
    def aller(s, n):
        if n == "internet" and (s.reseau or s.c["local"]): n = "disque"
        s.ici = n; s.voile.set_reveal_child(n == "langue")
        if n in ("langue", "autres"):
            s.grand.set_visible_child_name(n)
            if n == "langue": s.tourner()
            else: s.recherche.grab_focus()
            return
        getattr(s, f"entrer_{n}", lambda: None)(); s.pages.set_visible_child_name(n); s.grand.set_visible_child_name("etapes"); s.pied_de_page(n)
    def pied_de_page(s, n):
        for b in (s.gauche, s.droite, s.etapes): vider(b)
        s.pied.set_visible(n != "cours")
        l = [(k, c) for k, c in enumerate(ETAPES) if c != "n_internet" or not s.c["local"]]
        for i, (k, cle) in enumerate(l):
            fait = k < RANG[n]; ici = k == RANG[n] and n != "secure"; rond = au_centre(Icone("coche", 14, 2.8) if fait else etiquette(str(i + 1), x=.5, retour=False), "rond")
            s.etapes.append(boite(False, 12, rond, etiquette(s.t(cle), retour=False), css=("etape", *(["fait"] if fait else ["ici"] if ici else []))))
        avant = {"secure": "langue", "clavier": "langue", "internet": "clavier", "disque": "clavier", "compte": "disque", "resume": "compte"}; s.suite = None
        if n in avant:
            s.gauche.append(bouton(s.t("retour"), lambda: s.aller(avant[n])))
        if n == "disque": s.gauche.append(bouton(s.t("avance"), lambda: s.get_application().finir(CLASSIQUE), "lien"))
        if n == "erreur": s.gauche.append(bouton(s.t("eteindre"), lambda: moteur.sortie("systemctl", "--no-wall", "poweroff")))
        f = {"secure": ("ouvrir_bios", s.vers_bios), "clavier": ("continuer", lambda: s.aller("internet")), "internet": ("continuer", lambda: s.aller("disque")), "disque": ("continuer", lambda: s.aller("compte")), "compte": ("continuer", s.valider_compte),
             "resume": ("installer", s.installer), "fini": ("redemarrer", s.redemarrer), "erreur": ("reessayer", s.reessayer)}.get(n)
        if f: s.suite = bouton(s.t(f[0]), f[1], "principal"); s.droite.append(s.suite); s.verifier()
    def verifier(s):
        """Le bouton principal n'est actif que si la page est complète."""
        if s.suite: s.suite.set_sensitive({"internet": lambda: s.reseau, "disque": lambda: bool(s.c["disque"]), "compte": s.compte_bon, "resume": lambda: s.accord.get_active() or not s.accord.get_visible()}.get(s.ici, lambda: True)())

    # ─── Secure Boot ───
    def page_secure(s):
        g = boite(css=("groupe",), valign=DEBUT)
        for i in (1, 2, 3):
            if i > 1: g.append(filet(64))
            b = boite(False, 14, au_centre(etiquette(str(i), x=.5, retour=False), "numero"), etiquette(s.t(f"secure_{i}"), "consigne", hexpand=True), margin_start=16, margin_end=16); b.set_size_request(-1, px(76 if i == 1 else 75)); g.append(b)
        return s.page("secure", "secure_s", "bouclier", "orange", g)
    def vers_bios(s): s.suite.set_sensitive(False); fond(moteur.ouvrir_reglages)

    # ─── Clavier ───
    def page_clavier(s):
        t = lambda n, l: etiquette(n, "touche", x=.5, retour=False, width_request=px(l)); s.cible = t("?", 64); s.cible.add_css_class("cible")
        rangee = boite(False, 8, t("Ctrl", 64), t("Win", 56), t("Alt", 56), t("", 300), s.cible, t("", 56), t("", 56), t("", 64), halign=CENTRE, margin_top=24)
        s.vu = etiquette(s.t("clavier_auto"), "vu", x=.5, margin_bottom=20); s.encart_clavier = boite(True, 16, rangee, s.vu, css=("encart",))
        g = Gtk.Grid(row_spacing=px(10), column_spacing=px(10), column_homogeneous=True, row_homogeneous=True); s.puces = {}
        connues = [(d, v) for d, v, _ in DISPOSITIONS]; propre = [(s.c["disposition"], s.c["variante"], s.nom_langue)] if (s.c["disposition"], s.c["variante"]) not in connues else []
        for i, (d, v, n) in enumerate((propre + DISPOSITIONS)[:8]):
            s.puces[d, v] = bouton(n, lambda d=d, v=v: s.disposition(d, v), "puce", hexpand=True); g.attach(s.puces[d, v], i % 4, i // 4, 1, 1)
        s.marquer(); return s.page("clavier", "clavier_s", "clavier", "bleu", s.encart_clavier, boite(True, 9, etiquette(s.t("clavier_liste"), "intitule", margin_start=4), g, margin_top=24, margin_bottom=20), Gtk.Entry(placeholder_text=s.t("essai")), espace=0)
    def entrer_clavier(s): fond(moteur.en_ligne, lambda r: setattr(s, "reseau", r))
    def marquer(s):
        for k, b in s.puces.items(): basculer(b, "choisie", k == (s.c["disposition"], s.c["variante"]))
    def disposition(s, d, v): s.c.update(disposition=d, variante=v); s.marquer(); s.appliquer_clavier()
    def appliquer_clavier(s):
        d, v = s.c["disposition"], s.c["variante"]; fond(lambda: moteur.sortie("localectl", "--no-convert", "set-x11-keymap", d, "jp106" if d == "jp" else "pc105", v))
    def touche(s, _, val, code, etat):
        if s.ici != "clavier": return False
        if code in (100, 101, 102): s.reconnu("変換", "clavier_jp"); s.disposition("jp", ""); return True              # 変換, かな, 無変換 : n'existent que sur un clavier japonais
        if code in (105, 108, 134, 135):                                                                                  # Ctrl, Alt, Win ou Menu à droite
            s.reconnu("Alt", "clavier_autre")
            if s.c["disposition"] == "jp": s.disposition("us", "")
            return True
        return False
    def reconnu(s, t, cle): s.cible.set_label(t); s.cible.add_css_class("vue"); s.encart_clavier.add_css_class("reussi"); s.vu.set_label(s.t(cle))

    # ─── Internet ───
    def page_internet(s):
        s.etat_net = etiquette(s.t("internet_cable"), "intitule", margin_start=4); s.liste_wifi = boite(); s.cadre_wifi = cadre(s.liste_wifi, 400); return s.page("internet", "internet_s", "wifi", "lagon", s.etat_net, s.cadre_wifi, espace=9)
    def entrer_internet(s):
        def guetter():          # câble branché ou connexion réussie : on avance tout seul
            if s.ici != "internet": return False
            fond(moteur.en_ligne, s.vu_reseau); return True
        s.lister_wifi(); GLib.timeout_add_seconds(4, guetter)
    def vu_reseau(s, r):
        s.reseau = r
        if not r or s.ici != "internet": s.verifier(); return
        if not s.poids: s.mesurer()
        if not s.fuseau_vu: fond(moteur.fuseau, lambda z: z and (setattr(s, "fuseau_vu", z), s.c.update(fuseau=z)))
        s.aller("disque")
    def lister_wifi(s):
        def montrer(r):
            present, l = r; vider(s.liste_wifi); s.etat_net.set_label(s.t("internet_cable" if present else "sans_wifi"))
            s.cadre_wifi.set_visible(bool(l) or not present); s.etat_net.set_visible(bool(l) or present)
            if not present and not l: s.liste_wifi.append(boite(False, 14, tuile("cable", "gris"), etiquette(s.t("sans_wifi"), "consigne"), margin_start=16, margin_end=16, margin_top=14, margin_bottom=14))
            for n, x in enumerate(l):
                i = Icone("wifi" if x["signal"] > 62 else "signal2" if x["signal"] > 35 else "signal1", dessous="wifi")
                b = bouton(boite(False, 14, i, etiquette(x["nom"], "fort", retour=False, hexpand=True, ellipsize=Pango.EllipsizeMode.END), *([Icone("cadenas", 18, css=("faible",))] if x["protege"] else [])), lambda x=x: s.demander_wifi(x), "carte"); b.set_size_request(-1, px(59 if n else 60))
                if n: s.liste_wifi.append(filet(52))
                s.liste_wifi.append(b)
            if not l: GLib.timeout_add_seconds(3, lambda: (s.ici == "internet" and s.lister_wifi(), False)[1])
        fond(lambda: (moteur.a_wifi(), moteur.wifis()), montrer)
    def demander_wifi(s, x):
        vider(s.liste_wifi); m, champ = secret(s.t("voir_mdp")); m.set_property("placeholder-text", s.t("mdp_wifi")); avis = etiquette(" ", "note", margin_start=20)
        def fini(ok):
            if ok: s.vu_reseau(True)
            else: avis.set_label(s.t("echec_wifi")); avis.add_css_class("alerte"); b.set_sensitive(True)
        def essayer(*_):
            avis.set_label(s.t("connexion")); avis.remove_css_class("alerte"); b.set_sensitive(False); mdp = m.get_text() if x["protege"] else ""; fond(lambda: moteur.connecter(x["nom"], mdp) and moteur.en_ligne(), fini)
        b = bouton(s.t("connecter"), essayer, "principal", "haut"); m.connect("activate", essayer)
        s.liste_wifi.append(boite(True, 16, boite(False, 14, Icone("wifi"), etiquette(x["nom"], "fort", ellipsize=Pango.EllipsizeMode.END, retour=False)), boite(False, 10, *([champ] if x["protege"] else []), b, bouton(s.t("retour"), s.lister_wifi, "haut")), avis, margin_top=20, margin_bottom=14, margin_start=20, margin_end=20))
        if x["protege"]: m.grab_focus()
        else: essayer()

    # ─── Disque ───
    def page_disque(s): s.liste_disques = boite(); return s.page("disque", "disque_s", "disque", "orange", cadre(s.liste_disques, 428), attention=True)
    def entrer_disque(s):
        def relire():           # un disque branché ou retiré apparaît tout seul
            if s.ici != "disque": return False
            s.relire_disques(); return True
        s.vus = None; s.relire_disques(); GLib.timeout_add_seconds(3, relire)
    def relire_disques(s):
        def montrer(l):
            if l == s.vus: return
            s.vus = l; vider(s.liste_disques); s.cartes = []
            if s.c["disque"] not in l: s.c["disque"] = None
            if not l: s.liste_disques.append(etiquette(s.t("aucun_disque"), "consigne", "alerte", margin_start=20, margin_end=20, margin_top=20, margin_bottom=20))
            for d in l:
                info = " · ".join([moteur.taille_lisible(d["taille"], s.lg), "USB" if d["usb"] else "SSD" if d["ssd"] else "HDD", *d["noms"]]) if d["assez"] else s.t("trop_petit")
                icone = tuile("usb" if d["usb"] else "disque", {"vide": "vert", "windows": "orange", "linux": "violet"}.get(d["etat"], "gris"))
                b = bouton(boite(False, 14, icone, boite(True, 1, etiquette(d["nom"], "fort", retour=False, ellipsize=Pango.EllipsizeMode.END), etiquette(info, "petit", retour=False, ellipsize=Pango.EllipsizeMode.END), hexpand=True, valign=CENTRE), boite(False, 16, etiquette(s.t(d["etat"]), "etiquette", d["etat"], retour=False, valign=CENTRE), au_centre(Icone("coche", 14, 2.8), "radio"))), lambda d=d: s.choisir_disque(d), "carte", sensitive=d["assez"])
                b.set_size_request(-1, px(67 if s.cartes else 68))
                if s.cartes: s.liste_disques.append(filet(70))
                s.cartes.append((d, b)); basculer(b, "choisie", d == s.c["disque"]); s.liste_disques.append(b)
            s.verifier()
        fond(moteur.disques, montrer)
    def choisir_disque(s, d):
        s.c["disque"] = d
        for x, b in s.cartes: basculer(b, "choisie", x is d)
        s.verifier()
    def nom_disque(s): d = s.c["disque"]; return f"{d['nom']} ({moteur.taille_lisible(d['taille'], s.lg)})"

    # ─── Compte ───
    def page_compte(s):
        note = lambda t=" ": etiquette(t, "note", margin_start=20); s.nom = Gtk.Entry(max_length=60); s.ident = Gtk.Entry(max_length=32); s.avis = note(); s.aide_id = note(s.t("identifiant_s")); s.auto = True; s.id_auto = ""
        s.m1, c1 = secret(s.t("voir_mdp")); s.m2, c2 = secret(s.t("voir_mdp")); g = Gtk.Grid(row_spacing=px(35), column_spacing=px(16), column_homogeneous=True)
        for i, (cle, champ, dessous) in enumerate((("nom", s.nom, note()), ("identifiant", s.ident, s.aide_id), ("mdp", c1, s.avis), ("mdp2", c2, note()))): g.attach(boite(True, 8, etiquette(s.t(cle), "intitule", "champ", margin_start=20, retour=False), champ, dessous, hexpand=True), i % 2, i // 2, 1, 1)
        def nom(*_):
            if s.auto: s.id_auto = moteur.identifiant(s.nom.get_text()); s.ident.set_text(s.id_auto)
            s.verifier()
        def ident(*_): s.auto = s.ident.get_text() == s.id_auto; s.verifier()
        s.nom.connect("changed", nom); s.ident.connect("changed", ident)
        for m in (s.m1, s.m2): m.connect("changed", lambda _: s.verifier()); m.connect("activate", lambda _: s.compte_bon() and s.valider_compte())
        return s.page("compte", "compte_s", "compte", "violet", g)
    def entrer_compte(s): GLib.idle_add(lambda: (s.nom.grab_focus(), False)[1])
    def compte_bon(s):
        i, a, b = s.ident.get_text(), s.m1.get_text(), s.m2.get_text()
        cle = "id_invalide" if i and not moteur.identifiant_valide(i) else "mdp_court" if a and len(a) < 6 else "mdp_diff" if b and a != b else "mdp_ok" if i and a and a == b else ""
        s.aide_id.set_label(s.t("id_invalide" if cle == "id_invalide" else "identifiant_s")); basculer(s.aide_id, "alerte", cle == "id_invalide")          # chaque remarque sous son champ
        s.avis.set_label(s.t(cle) if cle not in ("", "id_invalide") else " "); basculer(s.avis, "alerte", cle not in ("", "mdp_ok")); basculer(s.avis, "bon", cle == "mdp_ok"); return cle == "mdp_ok"
    def valider_compte(s): s.c.update(nom=s.nom.get_text().strip() or s.ident.get_text(), identifiant=s.ident.get_text(), empreinte=moteur.empreinte(s.m1.get_text())); s.aller("resume")

    # ─── Résumé ───
    def page_resume(s):
        s.lignes = Gtk.Grid(column_homogeneous=True, vexpand=False); s.lignes.add_css_class("groupe"); s.texte_danger = etiquette("", "avertissement", valign=CENTRE); s.accord = Gtk.CheckButton(margin_top=px(12)); s.accord.connect("toggled", lambda _: s.verifier())
        s.signe = boite(valign=DEBUT); s.danger = boite(False, 16, s.signe, boite(True, 0, s.texte_danger, s.accord, hexpand=True, valign=CENTRE), css=("encart", "pose")); s.note_sb = etiquette(s.t("secure_note"), "consigne", visible=s.c["image"] == "tippos-amd-secureboot"); s.secteur = etiquette(s.t("batterie"), "consigne", "alerte", visible=False, margin_start=20)
        return s.page("resume", "resume_s", "resume", "bleu", s.lignes, s.danger, s.note_sb, s.secteur, espace=20)
    def entrer_resume(s):
        d = s.c["disque"]; vider(s.lignes); s.secteur.set_visible(moteur.sur_batterie()); s.accord.set_active(False); f = "/usr/share/zoneinfo/zone1970.tab"
        zones = sorted({l.split("\t")[2].strip() for l in open(f) if l[0] != "#"} | {s.c["fuseau"]}) if os.path.exists(f) else [s.c["fuseau"]]
        z = Gtk.DropDown.new_from_strings(zones); z.set_expression(Gtk.PropertyExpression.new(Gtk.StringObject, None, "string")); z.set_enable_search(True); z.set_search_match_mode(Gtk.StringFilterMatchMode.SUBSTRING)
        z.set_selected(zones.index(s.c["fuseau"])); z.connect("notify::selected", lambda w, _: s.c.update(fuseau=zones[w.get_selected()]))
        clavier = next((n for a, b, n in DISPOSITIONS if (a, b) == (s.c["disposition"], s.c["variante"])), s.nom_langue)
        poids = f"{s.poids / 1e9:.1f} ".replace(".", "," if s.lg in ("fr", "es", "de") else ".") + ("Go" if s.lg == "fr" else "GB")
        z.set_halign(DEBUT); w = [z]
        while w:                # le champ de recherche de GTK est en anglais
            e = w.pop(); isinstance(e, Gtk.SearchEntry) and e.set_property("placeholder-text", s.t("chercher")); e = e.get_first_child()
            while e: w.append(e); e = e.get_next_sibling()
        for i, (c, v) in enumerate([("r_langue", s.nom_langue), ("n_clavier", clavier), ("n_compte", f"{s.c['nom']} ({s.c['identifiant']})"), ("r_fuseau", z), ("r_disque", s.nom_disque())] + ([("r_dl", poids)] if s.poids and not s.c["local"] else [])):
            b = boite(True, 2, etiquette(s.t(c), "note", retour=False), etiquette(v, "fort", "valeur", retour=False, ellipsize=Pango.EllipsizeMode.END) if isinstance(v, str) else v, valign=CENTRE, vexpand=True, margin_start=20, margin_end=20)
            e = boite(True, 0, b); e.set_size_request(-1, px(65 if i > 1 else 66)); s.lignes.attach(e, i % 2, i // 2 * 2, 1, 1)
            if i > 1 and i % 2 == 0: s.lignes.attach(filet(20, 20), 0, i - 1, 2, 1)
        plein = d["etat"] != "vide"; s.texte_danger.set_label(s.t("efface" if plein else "efface_vide", s.nom_disque())); s.accord.set_label(s.t("compris_win" if d["etat"] == "windows" else "compris")); s.accord.set_visible(plein); basculer(s.danger, "danger", plein)
        vider(s.signe); s.signe.append(tuile("alerte" if plein else "disque", "rouge" if plein else "vert", True))

    # ─── Installation ───
    def page_cours(s):
        s.pourcent = etiquette("0 %", "pourcent", retour=False, hexpand=True); s.barre = Gtk.ProgressBar(); s.etape = etiquette(s.t("preparation"), "fort"); s.reste = etiquette(" ", "reste", retour=False, valign=FIN, margin_bottom=14)
        s.astuce = Gtk.Stack(transition_type=Gtk.StackTransitionType.CROSSFADE, transition_duration=600)
        for i in range(1, 6): s.astuce.add_named(etiquette(s.t(f"a{i}"), "astuce", hexpand=True), str(i))
        conseil = boite(False, 14, tuile("ampoule", "violet"), s.astuce, margin_start=16, margin_end=16); conseil.set_size_request(-1, px(68))
        return s.page("cours", "cours_s", "telecharger", "bleu", boite(True, 0, boite(False, 20, s.pourcent, s.reste), boite(True, 16, s.barre, s.etape, margin_top=14), vexpand=True, valign=CENTRE), boite(True, 0, conseil, css=("encart",)), espace=0)
    def installer(s):
        s.suite.set_sensitive(False); d = s.c["disque"]; meme = lambda x: all(x[k] == d[k] for k in ("peripherique", "serie", "taille", "etat"))
        def verifie(l):         # le disque est-il toujours là, et est-ce bien le même ?
            if not any(map(meme, l)): s.aller("disque"); return
            s.c["windows_a_cote"] = any(x["etat"] == "windows" and not meme(x) for x in l); s.travail = moteur.Installation(dict(s.c), s.c["local"] or s.poids); s.travail.lancer(); s.n = 0; s.aller("cours"); GLib.timeout_add_seconds(1, s.battre)
        fond(moteur.disques, verifie)
    def battre(s):
        t = s.travail; t.suivre(); s.n += 1
        if os.path.exists(f"{moteur.TRAVAIL}/coupure") and not t.erreur: s.etape.set_label(s.t("coupure")); s.reste.set_label(" "); return True      # le relais attend la connexion, puis continue
        if t.erreur: s.journal.get_buffer().set_text(t.erreur); s.aller("erreur"); return False
        if t.fini: s.aller("fini"); return False
        s.barre.set_fraction(t.part); s.pourcent.set_label(f"{int(t.part * 100)} %"); s.etape.set_label(s.t("e_disque" if t.etape == "disque" else t.etape))
        if s.n % 5 == 0: r = t.restant(); s.reste.set_label(" " if r is None else s.t("reste1") if r < 90 else s.t("reste", round(r / 60)))
        if s.n % 12 == 0: s.astuce.set_visible_child_name(str(s.n // 12 % 5 + 1))
        return True
    def page_fini(s):
        l = Gtk.Image(paintable=s.logo, pixel_size=px(112)); l.add_css_class("logo")
        return boite(True, 0, l, etiquette(s.t("fini"), "grand", x=.5, margin_top=24), etiquette(s.t("fini_s"), "suite", x=.5, margin_top=8), valign=CENTRE, margin_top=64)
    def redemarrer(s): s.suite.set_sensitive(False); s.travail.redemarrer()
    def page_erreur(s):
        s.journal = Gtk.TextView(editable=False, cursor_visible=False, wrap_mode=Gtk.WrapMode.WORD_CHAR); d = Gtk.Expander(label=s.t("details"), child=defilant(s.journal, min_content_height=px(240), margin_bottom=16), margin_start=px(16), margin_end=px(16))
        return s.page("erreur", "erreur_cle" if s.c["local"] else "erreur_s", "alerte", "rouge", boite(True, 0, d, css=("encart",)))
    def reessayer(s): s.suite.set_sensitive(False); moteur.sortie("systemctl", "--no-wall", "reboot")      # relancer Anaconda sans redémarrer se fige : on repart de la clé, proprement

class Application(Gtk.Application):
    def __init__(s): super().__init__(application_id="org.tippos.installateur", flags=Gio.ApplicationFlags.NON_UNIQUE); s.code = 0
    def do_activate(s): s.f = Installateur(s); s.f.present()
    def finir(s, code): s.code = code; s.quit()

if __name__ == "__main__":
    a = Application(); a.run(None); sys.exit(a.code)
