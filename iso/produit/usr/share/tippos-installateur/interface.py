"""Installateur TippOS : les écrans (GTK 4). Le travail est fait par moteur.py."""
import os, sys, threading
import gi
gi.require_version("Gtk", "4.0"); gi.require_version("Gdk", "4.0"); gi.require_version("Gsk", "4.0"); gi.require_version("Graphene", "1.0")
from gi.repository import Gdk, Gio, GLib, Graphene, Gsk, Gtk, Pango
import moteur
from textes import AUTRES, DISPOSITIONS, PRINCIPALES, texte
ICI = os.path.dirname(os.path.abspath(__file__)); CLASSIQUE = 10
JAMAIS = Gtk.PolicyType.NEVER

def boite(vertical=True, espace=0, *enfants, css=(), **k):
    b = Gtk.Box(orientation=Gtk.Orientation.VERTICAL if vertical else Gtk.Orientation.HORIZONTAL, spacing=espace, **k)
    for c in css: b.add_css_class(c)
    for e in enfants: b.append(e)
    return b

def etiquette(t="", *css, x=0.0, retour=True, **k):
    l = Gtk.Label(label=t, xalign=x, wrap=retour, wrap_mode=Pango.WrapMode.WORD_CHAR, justify=Gtk.Justification.CENTER if x == .5 else Gtk.Justification.LEFT, **k)
    for c in css: l.add_css_class(c)
    return l

def bouton(t, action, *css, **k):
    b = Gtk.Button(**({"label": t} if isinstance(t, str) else {"child": t}), **k); b.connect("clicked", lambda _: action())
    for c in css: b.add_css_class(c)
    return b

def defilant(enfant, **k): return Gtk.ScrolledWindow(child=enfant, vexpand=True, hscrollbar_policy=JAMAIS, **k)
def basculer(w, classe, oui): (w.add_css_class if oui else w.remove_css_class)(classe)
def vider(b):
    while (e := b.get_first_child()): b.remove(e)

def fond(travail, suite=lambda r: None):
    """Fait `travail` hors de l'interface, puis appelle `suite(résultat)` dans l'interface."""
    def faire():
        r = travail(); GLib.idle_add(lambda: (suite(r), False)[1])
    threading.Thread(target=faire, daemon=True).start()

class Verre(Gtk.Box):
    """Panneau de verre : le fond d'écran, déjà flouté, dessiné exactement à sa place derrière le panneau."""
    __gtype_name__ = "TipposVerre"; flou = None
    def __init__(s, rayon=30, teinte=.46, **k):
        super().__init__(orientation=Gtk.Orientation.VERTICAL, **k); s.rayon, s.teinte = rayon, teinte
    def do_snapshot(s, sn):
        r = Graphene.Rect().init(0, 0, s.get_width(), s.get_height()); rr = Gsk.RoundedRect(); rr.init_from_rect(r, s.rayon)
        racine = s.get_root(); ok, p = s.compute_point(racine, Graphene.Point().init(0, 0)) if racine else (False, None)
        if ok and Verre.flou:
            L, H = racine.get_width(), racine.get_height(); l, h = Verre.flou.get_width(), Verre.flou.get_height(); e = max(L / l, H / h)
            sn.push_rounded_clip(rr)
            sn.append_scaled_texture(Verre.flou, Gsk.ScalingFilter.LINEAR, Graphene.Rect().init((L - l * e) / 2 - p.x, (H - h * e) / 2 - p.y, l * e, h * e))
            c = Gdk.RGBA(); c.parse(f"rgba(14,17,32,{s.teinte})"); sn.append_color(c, r); sn.pop()
        b = Gdk.RGBA(); b.parse("rgba(255,255,255,0.20)"); sn.append_border(rr, [1.2] * 4, [b] * 4)
        e = s.get_first_child()
        while e: s.snapshot_child(e, sn); e = e.get_next_sibling()

class Installateur(Gtk.ApplicationWindow):
    def __init__(s, app):
        super().__init__(application=app, title="TippOS"); s.set_default_size(1280, 800); s.fullscreen()
        s.lg = "en"; s.nom_langue = ""; s.poids = 0; s.fuseau_vu = ""; s.travail = None; s.reseau = False; s.suite = None; s.ici = "langue"
        s.c = dict(locale="", disposition="", variante="", seconde="", fuseau="", disque=None, nom="", identifiant="", empreinte="", image=moteur.variante())
        p = Gtk.CssProvider(); p.load_from_path(f"{ICI}/style.css"); Gtk.StyleContext.add_provider_for_display(Gdk.Display.get_default(), p, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION + 10)
        Verre.flou = Gdk.Texture.new_from_filename(f"{ICI}/fond-flou.jpg"); s.logo = Gdk.Texture.new_from_filename(f"{ICI}/logo.png")
        o = Gtk.Overlay(child=Gtk.Picture(paintable=Gdk.Texture.new_from_filename(f"{ICI}/fond.jpg"), content_fit=Gtk.ContentFit.COVER, can_shrink=True)); s.set_child(o)
        s.grand = Gtk.Stack(transition_type=Gtk.StackTransitionType.CROSSFADE, transition_duration=320); o.add_overlay(s.grand)
        s.grand.add_named(s.page_langue(), "langue"); s.grand.add_named(s.page_autres(), "autres")
        s.pages = Gtk.Stack(transition_type=Gtk.StackTransitionType.SLIDE_LEFT_RIGHT, transition_duration=280, vexpand=True)
        s.points = boite(False, 8, valign=Gtk.Align.CENTER); s.gauche = boite(False, 10); s.droite = boite(False, 10)
        pied = Gtk.CenterBox(start_widget=s.gauche, center_widget=s.points, end_widget=s.droite, margin_top=20)
        v = Verre(halign=Gtk.Align.CENTER, valign=Gtk.Align.CENTER); m = Gdk.Display.get_default().get_monitors(); v.set_size_request(min(1244, max(940, (m[0].get_geometry().width if len(m) else 1920) - 100)), 640)          # même largeur dans toutes les langues
        v.append(boite(True, 0, s.pages, pied, vexpand=True, margin_top=40, margin_bottom=32, margin_start=48, margin_end=48)); s.grand.add_named(v, "etapes")
        t = Gtk.EventControllerKey(propagation_phase=Gtk.PropagationPhase.CAPTURE); t.connect("key-pressed", s.touche); s.add_controller(t)
        fond(moteur.fuseau, lambda z: setattr(s, "fuseau_vu", z)); s.mesurer()
    def t(s, cle, *a): return texte(cle, s.lg, *a)
    def mesurer(s): fond(lambda: moteur.poids(s.c["image"]), lambda n: setattr(s, "poids", n or s.poids))

    # ─── Langue ───
    def page_langue(s):
        logo = Gtk.Image(paintable=s.logo, pixel_size=124)
        s.mots = Gtk.Stack(transition_type=Gtk.StackTransitionType.CROSSFADE, transition_duration=700); s.tour = 0
        for p in PRINCIPALES: s.mots.add_named(etiquette(p[2], "bienvenue", x=.5, retour=False), p[0])
        s.tourner()
        g = Gtk.Grid(row_spacing=18, column_spacing=18, halign=Gtk.Align.CENTER, column_homogeneous=True, margin_top=46)
        for i, p in enumerate(PRINCIPALES):
            v = Verre(rayon=24, teinte=.34); v.set_size_request(244, 92)
            v.append(bouton(p[1], lambda p=p: s.choisir_langue(p[0], p[1], p[3], p[4], p[5], "", p[6]), "langue", hexpand=True, vexpand=True)); g.attach(v, i % 3, i // 3, 1, 1)
        a = bouton("Other languages", lambda: s.aller("autres"), "lien", halign=Gtk.Align.CENTER, margin_top=26)
        return boite(True, 0, logo, boite(True, 0, s.mots, margin_top=22), g, a, valign=Gtk.Align.CENTER, halign=Gtk.Align.CENTER)
    def tourner(s):
        def suivant():
            if s.ici != "langue": return False
            s.tour = (s.tour + 1) % len(PRINCIPALES); s.mots.set_visible_child_name(PRINCIPALES[s.tour][0]); return True
        GLib.timeout_add(2600, suivant)
    def page_autres(s):
        v = Verre(halign=Gtk.Align.CENTER, valign=Gtk.Align.CENTER); v.set_size_request(680, 640); s.recherche = Gtk.SearchEntry(placeholder_text="Search"); l = boite(True, 8, margin_end=12); bs = []
        for a in sorted(AUTRES, key=lambda a: a[1].casefold()):
            b = bouton(boite(False, 12, etiquette(a[1], "fort", retour=False, hexpand=True), etiquette(a[2], "petit", retour=False)), lambda a=a: s.choisir_langue(a[0], a[1], a[3], a[4], a[5], a[6], a[7]), "carte")
            bs.append((f"{a[1]} {a[2]} {a[3]}".casefold(), b)); l.append(b)
        s.recherche.connect("search-changed", lambda e: [b.set_visible(e.get_text().casefold() in n) for n, b in bs])
        v.append(boite(True, 18, s.recherche, defilant(l), bouton("Back", lambda: s.aller("langue"), halign=Gtk.Align.START), margin_top=32, margin_bottom=28, margin_start=34, margin_end=34, vexpand=True)); return v
    def choisir_langue(s, lg, nom, locale, disposition, variante, seconde, fuseau):
        s.lg, s.nom_langue = lg, nom; s.c.update(locale=f"{locale}.UTF-8", disposition=disposition, variante=variante, seconde=seconde, fuseau=s.fuseau_vu or fuseau)
        vider(s.pages)
        for n in ("secure", "clavier", "internet", "disque", "compte", "resume", "cours", "fini", "erreur"): s.pages.add_named(getattr(s, f"page_{n}")(), n)
        s.appliquer_clavier(); s.aller("secure" if moteur.secure_boot() else "clavier")

    # ─── Cadre commun ───
    def page(s, titre, sous, *corps):
        return boite(True, 0, etiquette(s.t(titre), "titre"), *([etiquette(s.t(sous), "sous", margin_top=8)] if sous else []), boite(True, 14, *corps, margin_top=24, vexpand=True))
    def aller(s, n):
        if n == "internet" and s.reseau: n = "disque"
        s.ici = n
        if n in ("langue", "autres"):
            s.grand.set_visible_child_name(n)
            if n == "langue": s.tourner()
            else: s.recherche.grab_focus()
            return
        getattr(s, f"entrer_{n}", lambda: None)(); s.pages.set_visible_child_name(n); s.grand.set_visible_child_name("etapes"); s.pied_de_page(n)
    def pied_de_page(s, n):
        for b in (s.gauche, s.droite, s.points): vider(b)
        avant = {"secure": "langue", "clavier": "langue", "internet": "clavier", "disque": "clavier", "compte": "disque", "resume": "compte"}; s.suite = None
        if n in avant:
            s.gauche.append(bouton(s.t("retour"), lambda: s.aller(avant[n])))
            for p in ("clavier", "disque", "compte", "resume") if n != "secure" else ():
                d = Gtk.Box(valign=Gtk.Align.CENTER); d.add_css_class("point"); basculer(d, "ici", p == ("disque" if n == "internet" else n)); s.points.append(d)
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
        l = [boite(False, 18, etiquette(str(i), "numero", x=.5, retour=False, valign=Gtk.Align.CENTER), etiquette(s.t(f"secure_{i}"), hexpand=True), css=("encart",)) for i in (1, 2, 3)]
        return s.page("secure", "secure_s", *l)
    def vers_bios(s): s.suite.set_sensitive(False); fond(moteur.ouvrir_reglages)

    # ─── Clavier ───
    def page_clavier(s):
        espace = Gtk.Box(width_request=190); espace.add_css_class("touche"); s.cible = etiquette("?", "touche", "cible", x=.5, retour=False, width_request=64)
        s.vu = etiquette(s.t("clavier_s"), hexpand=True, margin_start=14); s.encart_clavier = boite(False, 10, espace, s.cible, s.vu, css=("encart",))
        g = Gtk.Grid(row_spacing=10, column_spacing=10, column_homogeneous=True); s.puces = {}
        connues = [(d, v) for d, v, _ in DISPOSITIONS]; propre = [(s.c["disposition"], s.c["variante"], s.nom_langue)] if (s.c["disposition"], s.c["variante"]) not in connues else []
        for i, (d, v, n) in enumerate((propre + DISPOSITIONS)[:8]):
            s.puces[d, v] = bouton(n, lambda d=d, v=v: s.disposition(d, v), "puce", hexpand=True); g.attach(s.puces[d, v], i % 4, i // 4, 1, 1)
        s.marquer(); return s.page("clavier", None, s.encart_clavier, g, Gtk.Entry(placeholder_text=s.t("essai"), margin_top=6))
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
        s.etat_net = etiquette(s.t("internet_cable"), "fort"); s.liste_wifi = boite(True, 8, margin_end=12); return s.page("internet", "internet_s", s.etat_net, defilant(s.liste_wifi))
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
            for x in l:
                i = "network-wireless-signal-" + ("excellent" if x["signal"] > 75 else "good" if x["signal"] > 50 else "ok" if x["signal"] > 25 else "weak") + "-symbolic"
                s.liste_wifi.append(bouton(boite(False, 14, Gtk.Image(icon_name=i, pixel_size=20), etiquette(x["nom"], "fort", retour=False, hexpand=True), *([Gtk.Image(icon_name="network-wireless-encrypted-symbolic")] if x["protege"] else [])), lambda x=x: s.demander_wifi(x), "carte"))
            if not l: GLib.timeout_add_seconds(3, lambda: (s.ici == "internet" and s.lister_wifi(), False)[1])
        fond(lambda: (moteur.a_wifi(), moteur.wifis()), montrer)
    def demander_wifi(s, x):
        vider(s.liste_wifi); m = Gtk.PasswordEntry(show_peek_icon=True, placeholder_text=s.t("mdp_wifi"), hexpand=True); avis = etiquette("", "petit")
        def fini(ok):
            if ok: s.vu_reseau(True)
            else: avis.set_label(s.t("echec_wifi")); avis.add_css_class("alerte"); b.set_sensitive(True)
        def essayer(*_):
            avis.set_label(s.t("connexion")); avis.remove_css_class("alerte"); b.set_sensitive(False); mdp = m.get_text() if x["protege"] else ""; fond(lambda: moteur.connecter(x["nom"], mdp) and moteur.en_ligne(), fini)
        b = bouton(s.t("connecter"), essayer, "principal"); m.connect("activate", essayer)
        for w in (etiquette(x["nom"], "fort"), boite(False, 10, *([m] if x["protege"] else []), b, bouton(s.t("retour"), s.lister_wifi)), avis): s.liste_wifi.append(w)
        if x["protege"]: m.grab_focus()
        else: essayer()

    # ─── Disque ───
    def page_disque(s): s.liste_disques = boite(True, 10, margin_end=12); return s.page("disque", "disque_s", defilant(s.liste_disques))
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
            if not l: s.liste_disques.append(etiquette(s.t("aucun_disque"), "alerte"))
            for d in l:
                info = " · ".join([moteur.taille_lisible(d["taille"], s.lg), "USB" if d["usb"] else "SSD" if d["ssd"] else "HDD", *d["noms"]]) if d["assez"] else s.t("trop_petit")
                icone = Gtk.Image(icon_name="drive-removable-media-symbolic" if d["usb"] else "drive-harddisk-symbolic", pixel_size=34)
                b = bouton(boite(False, 18, icone, boite(True, 3, etiquette(d["nom"], "fort", retour=False), etiquette(info, "petit", retour=False), hexpand=True, valign=Gtk.Align.CENTER), etiquette(s.t(d["etat"]), "etiquette", d["etat"], retour=False, valign=Gtk.Align.CENTER)), lambda d=d: s.choisir_disque(d), "carte", sensitive=d["assez"])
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
        s.nom = Gtk.Entry(placeholder_text=s.t("nom"), max_length=60); s.ident = Gtk.Entry(placeholder_text=s.t("identifiant"), max_length=32); s.avis = etiquette(" ", "petit"); s.auto = True; s.id_auto = ""
        s.m1 = Gtk.PasswordEntry(show_peek_icon=True, placeholder_text=s.t("mdp")); s.m2 = Gtk.PasswordEntry(show_peek_icon=True, placeholder_text=s.t("mdp2"))
        def nom(*_):
            if s.auto: s.id_auto = moteur.identifiant(s.nom.get_text()); s.ident.set_text(s.id_auto)
            s.verifier()
        def ident(*_): s.auto = s.ident.get_text() == s.id_auto; s.verifier()
        s.nom.connect("changed", nom); s.ident.connect("changed", ident)
        for m in (s.m1, s.m2): m.connect("changed", lambda _: s.verifier()); m.connect("activate", lambda _: s.compte_bon() and s.valider_compte())
        return s.page("compte", "compte_s", s.nom, s.ident, boite(False, 14, s.m1, s.m2, homogeneous=True, margin_top=10), s.avis)
    def entrer_compte(s): GLib.idle_add(lambda: (s.nom.grab_focus(), False)[1])
    def compte_bon(s):
        i, a, b = s.ident.get_text(), s.m1.get_text(), s.m2.get_text()
        cle = "id_invalide" if i and not moteur.identifiant_valide(i) else "mdp_court" if a and len(a) < 6 else "mdp_diff" if b and a != b else "mdp_ok" if i and a and a == b else ""
        s.avis.set_label(s.t(cle) if cle else " "); basculer(s.avis, "alerte", cle not in ("", "mdp_ok")); basculer(s.avis, "bon", cle == "mdp_ok"); return cle == "mdp_ok"
    def valider_compte(s): s.c.update(nom=s.nom.get_text().strip() or s.ident.get_text(), identifiant=s.ident.get_text(), empreinte=moteur.empreinte(s.m1.get_text())); s.aller("resume")

    # ─── Résumé ───
    def page_resume(s):
        s.lignes = Gtk.Grid(row_spacing=12, column_spacing=26); s.texte_danger = etiquette("", "fort"); s.accord = Gtk.CheckButton(margin_top=12); s.accord.connect("toggled", lambda _: s.verifier())
        s.danger = boite(True, 0, s.texte_danger, s.accord, css=("encart",)); s.secteur = etiquette(s.t("batterie"), "alerte", visible=False); return s.page("resume", None, s.lignes, s.danger, s.secteur)
    def entrer_resume(s):
        d = s.c["disque"]; vider(s.lignes); s.secteur.set_visible(moteur.sur_batterie()); s.accord.set_active(False); f = "/usr/share/zoneinfo/zone1970.tab"
        zones = sorted({l.split("\t")[2].strip() for l in open(f) if l[0] != "#"} | {s.c["fuseau"]}) if os.path.exists(f) else [s.c["fuseau"]]
        z = Gtk.DropDown.new_from_strings(zones); z.set_expression(Gtk.PropertyExpression.new(Gtk.StringObject, None, "string")); z.set_enable_search(True); z.set_search_match_mode(Gtk.StringFilterMatchMode.SUBSTRING)
        z.set_selected(zones.index(s.c["fuseau"])); z.connect("notify::selected", lambda w, _: s.c.update(fuseau=zones[w.get_selected()]))
        clavier = next((n for a, b, n in DISPOSITIONS if (a, b) == (s.c["disposition"], s.c["variante"])), s.nom_langue)
        poids = f"{s.poids / 1e9:.1f} ".replace(".", "," if s.lg in ("fr", "es", "de") else ".") + ("Go" if s.lg == "fr" else "GB")
        for i, (c, v) in enumerate([("r_langue", s.nom_langue), ("clavier", clavier), ("r_fuseau", z), ("compte", f"{s.c['nom']} ({s.c['identifiant']})"), ("r_disque", s.nom_disque())] + ([("r_dl", poids)] if s.poids else [])):
            s.lignes.attach(etiquette(s.t(c), "petit", retour=False), 0, i, 1, 1); s.lignes.attach(etiquette(v, "fort") if isinstance(v, str) else v, 1, i, 1, 1)
        plein = d["etat"] != "vide"; s.texte_danger.set_label(s.t("efface" if plein else "efface_vide", s.nom_disque())); s.accord.set_label(s.t("compris_win" if d["etat"] == "windows" else "compris")); s.accord.set_visible(plein); basculer(s.danger, "danger", plein)

    # ─── Installation ───
    def page_cours(s):
        s.pourcent = etiquette("0 %", "pourcent", x=.5, retour=False); s.barre = Gtk.ProgressBar(); s.etape = etiquette(s.t("preparation"), "fort", x=.5); s.reste = etiquette(" ", "petit", x=.5)
        s.astuce = Gtk.Stack(transition_type=Gtk.StackTransitionType.CROSSFADE, transition_duration=600)
        for i in range(1, 6): s.astuce.add_named(etiquette(s.t(f"a{i}"), "sous", x=.5, hexpand=True), str(i))
        return boite(True, 14, etiquette(s.t("cours"), "titre", x=.5), boite(True, 14, s.pourcent, s.barre, s.etape, s.reste, vexpand=True, valign=Gtk.Align.CENTER, margin_start=60, margin_end=60), boite(True, 0, s.astuce, css=("encart",)))
    def installer(s):
        s.suite.set_sensitive(False); d = s.c["disque"]; meme = lambda x: all(x[k] == d[k] for k in ("peripherique", "serie", "taille", "etat"))
        def verifie(l):         # le disque est-il toujours là, et est-ce bien le même ?
            if not any(map(meme, l)): s.aller("disque"); return
            s.c["windows_a_cote"] = any(x["etat"] == "windows" and not meme(x) for x in l); s.travail = moteur.Installation(dict(s.c), s.poids); s.travail.lancer(); s.n = s.reprises = s.recu = s.muet = 0; s.aller("cours"); GLib.timeout_add_seconds(1, s.battre)
        fond(moteur.disques, verifie)
    def battre(s):
        t = s.travail; t.suivre(); s.n += 1
        if t.etape == "telechargement" and not t.erreur:          # connexion muette : le téléchargement ne dit rien et attendrait sans fin
            o = moteur.recu(); s.recu, s.muet = (o, 0) if o - s.recu > 200_000 else (s.recu, s.muet + 1)
            if s.muet > 150: t.erreur = "Aucune donnée reçue depuis 2 min 30"
        if t.erreur and t.etape in ("telechargement", "ecriture") and s.reprises < 5: s.reprises += 1; s.reprendre(); return False
        if t.erreur: s.journal.get_buffer().set_text(t.erreur); s.aller("erreur"); return False
        if t.fini: s.aller("fini"); return False
        s.barre.set_fraction(t.part); s.pourcent.set_label(f"{int(t.part * 100)} %"); s.etape.set_label(s.t("e_disque" if t.etape == "disque" else t.etape))
        if s.n % 5 == 0: r = t.restant(); s.reste.set_label(" " if r is None else s.t("reste1") if r < 90 else s.t("reste", round(r / 60)))
        if s.n % 12 == 0: s.astuce.set_visible_child_name(str(s.n // 12 % 5 + 1))
        return True
    def reprendre(s):
        """Coupure pendant le téléchargement : attendre la connexion (10 min au plus), puis recommencer sans rien demander."""
        s.journal.get_buffer().set_text(s.travail.erreur); s.etape.set_label(s.t("coupure")); s.reste.set_label(" "); s.attente = 0
        def relancer(_): s.travail = moteur.Installation(dict(s.c), s.poids); s.travail.lancer(); s.n = s.recu = s.muet = 0; GLib.timeout_add_seconds(1, s.battre)
        def essai():
            s.attente += 1; fond(moteur.en_ligne, lambda ok: fond(s.travail.nettoyer, relancer) if ok else s.aller("erreur") if s.attente > 120 else GLib.timeout_add_seconds(5, lambda: (essai(), False)[1]))
        essai()
    def page_fini(s):
        l = Gtk.Image(paintable=s.logo, pixel_size=112)
        return boite(True, 16, l, etiquette(s.t("fini"), "titre", x=.5), etiquette(s.t("fini_s"), "sous", x=.5), valign=Gtk.Align.CENTER)
    def redemarrer(s): s.suite.set_sensitive(False); s.travail.redemarrer()
    def page_erreur(s):
        s.journal = Gtk.TextView(editable=False, cursor_visible=False, wrap_mode=Gtk.WrapMode.WORD_CHAR); return s.page("erreur", "erreur_s", Gtk.Expander(label=s.t("details"), child=defilant(s.journal, min_content_height=260)))
    def reessayer(s): s.suite.set_sensitive(False); fond(s.travail.nettoyer, lambda _: s.aller("disque"))

class Application(Gtk.Application):
    def __init__(s): super().__init__(application_id="org.tippos.installateur", flags=Gio.ApplicationFlags.NON_UNIQUE); s.code = 0
    def do_activate(s): s.f = Installateur(s); s.f.present()
    def finir(s, code): s.code = code; s.quit()

if __name__ == "__main__":
    a = Application(); a.run(None); sys.exit(a.code)
