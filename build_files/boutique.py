#!/usr/bin/python3
"""Boutique TippOS : habille Bazaar (GTK 4) aux couleurs du système, sans le recompiler.   boutique.py [dossier de boutique.css]
Les écrans et les textes sont tirés du programme de CETTE image, retouchés, puis posés à côté : G_RESOURCE_OVERLAYS dit à GLib de les lire à la place.
S'arrête en erreur si un texte attendu n'est plus là : une nouvelle version de Bazaar se regarde avant de partir chez les gens."""
import gettext, glob, os, re, struct, subprocess, sys
import gi
gi.require_version("Gio", "2.0")
from gi.repository import Gio, GLib
ICI = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "boutique")
R = "/io/github/kolunmi/Bazaar"; POSE = "/usr/share/tippos/boutique"; NOM = "io.github.kolunmi.Bazaar"
def stop(m): sys.exit(f"::error::Boutique : {m}")

# ---- 1. Les écrans d'origine, rangés dans une section du programme
def section(f, nom):
    d = open(f, "rb").read(); debut, = struct.unpack_from("<Q", d, 40); pas, nb, noms = struct.unpack_from("<HHH", d, 58)
    S = [struct.unpack_from("<IIQQQQIIQQ", d, debut + i * pas) for i in range(nb)]
    for e in S:
        if d[S[noms][4] + e[0]:].split(b"\0", 1)[0] == nom: return d[e[4]:e[4] + e[5]]
    stop(f"{f} n'a plus de section {nom.decode()}")
RES = Gio.Resource.new_from_data(GLib.Bytes.new(section("/usr/bin/bazaar", b".gresource.bz")))
def lire(n):
    try: return RES.lookup_data(f"{R}/{n}", 0).get_data().decode()
    except GLib.Error: stop(f"{n} n'existe plus dans Bazaar")
def ecrire(n, t):
    os.makedirs(POSE, exist_ok=True); open(f"{POSE}/{n}", "w", encoding="utf-8").write(t)
def retoucher(n, *paires):
    t = lire(n)
    for a, b in paires:
        if t.count(a) != 1: stop(f"{n} a changé ({t.count(a)} fois au lieu d'une) : {a[:110]}")
        t = t.replace(a, b)
    ecrire(n, t)
def entre(t, a, b, quoi):                                              # le morceau qui va de a (compris) à b (non compris)
    i = t.find(a); j = t.find(b, i + 1)
    if i < 0 or j < 0: stop(f"introuvable : {quoi}")
    return t[i:j]
prop = lambda n, v: f'<property name="{n}">{v}</property>'

# ---- 2. Fenêtre : barre latérale à gauche, titre au centre, « Découvrir » en premier
w = lire("bz-window.ui")
selection = entre(w, '<child><object class="AdwViewStackPage"><property name="name">browse', '<child><object class="AdwViewStackPage"><property name="name">flathub', "page Sélection")
decouvrir = entre(w, '<child><object class="AdwViewStackPage"><property name="name">flathub', '<child><object class="AdwViewStackPage"><property name="name">installed', "page Découvrir")
titres = entre(w, '<object class="AdwViewSwitcher">', '<object class="GtkLabel"><property name="label" translatable="yes">Bazaar', "sélecteur du haut")
libelle = entre(w, '<object class="GtkLabel"><property name="label" translatable="yes">Bazaar', '<style><class name="title"/>', "titre du haut")
LATERAL = ('<object class="GtkBox"><child><object class="GtkBox" id="tippos_lateral"><property name="orientation">1</property><property name="width-request">212</property><style><class name="tippos-lateral"/></style>'
    '<child><object class="AdwViewSwitcherSidebar"><property name="stack">main_view_stack</property><property name="vexpand">true</property></object></child></object></child><child>')
retoucher("bz-window.ui",
    (selection + decouvrir, decouvrir + selection),
    ('<property name="child"><object class="AdwToolbarView" id="toolbar_view">', f'<property name="child">{LATERAL}<object class="AdwToolbarView" id="toolbar_view">{prop("hexpand", "true")}'),
    ('</child></object></property></object></child></object></property></object></property><child><object class="AdwBreakpoint">', '</child></object></child></object></property></object></child></object></property></object></property><child><object class="AdwBreakpoint">'),
    (titres + libelle, '<object class="GtkLabel"><property name="label" translatable="yes">Software</property>'),
    ('<property name="tag">main</property><property name="title" translatable="yes">Bazaar</property>', '<property name="tag">main</property><property name="title" translatable="yes">Software</property>'),
    (prop("default-width", 1220), prop("default-width", 1180)), (prop("default-height", 900), prop("default-height", 800)),
    ('<setter object="toolbar_view" property="reveal-bottom-bars">true</setter>', '<setter object="toolbar_view" property="reveal-bottom-bars">true</setter><setter object="tippos_lateral" property="visible">false</setter>'),
    ('<binding name="revealed"><closure function="invert_boolean" type="gboolean"><lookup name="donation-prompt-dismissed" type="BzStateInfo"><lookup name="state" type="BzWindow">BzWindow</lookup></lookup></closure></binding>', prop("revealed", "false")))

# ---- 3. Page d'accueil : onglets à gauche et « Tout voir » à droite sur la même ligne ; rien pour les téléphones
f = lire("bz-flathub-page.ui")
onglets = entre(f, '<child><object class="GtkBox" id="section_toggles_box">', '<child><object class="AdwViewStack" id="sections_stack">', "onglets de l'accueil")
pages = entre(f, '<child><object class="AdwViewStack" id="sections_stack">', '<child><object class="BzFlathubCuratedSection" id="after_hero">', "pages de l'accueil")
portables = entre(f, '<child><object class="GtkBox" id="otg_box">', '<style>', "applis pour téléphones")
retoucher("bz-flathub-page.ui",
    (onglets + pages, f'<child><object class="GtkOverlay">{pages}{onglets.replace("<child>", "<child type=" + chr(34) + "overlay" + chr(34) + ">", 1)}</object></child>'),
    (prop("halign", 3) + prop("width-request", 800) + '<child><object class="AdwToggleGroup" id="section_toggles">' , prop("halign", 1) + prop("valign", 1) + '<child><object class="AdwToggleGroup" id="section_toggles">'),
    (portables, '<child><object class="GtkBox" id="otg_box">' + prop("visible", "false")),
    (prop("margin-start", 30) + prop("margin-end", 30) + prop("margin-top", 5) + prop("margin-bottom", 50) + prop("orientation", 1) + prop("spacing", 15), prop("margin-start", 28) + prop("margin-end", 28) + prop("margin-top", 0) + prop("margin-bottom", 32) + prop("orientation", 1) + prop("spacing", 12)),
    (prop("margin-top", 16) + prop("margin-bottom", 3) + prop("hexpand", "true"), prop("margin-top", 4) + prop("margin-bottom", 10) + prop("hexpand", "true")))
retoucher("bz-flathub-category-section.ui",
    ('<child><object class="GtkLabel" id="section_title"><style><class name="title-1"/></style>', '<child><object class="GtkBox"><style><class name="tippos-titre"/></style><child><object class="GtkLabel" id="section_title"><style><class name="title-1"/></style>'),
    (prop("margin-start", 3) + prop("margin-end", 3) + prop("margin-bottom", 5) + prop("ellipsize", 3) + "</object></child>", prop("ellipsize", 3) + "</object></child>@BOUTON@</object></child>"),
    (BOUTON := entre(lire("bz-flathub-category-section.ui"), '<child><object class="GtkButton" id="more_button">', "</template>", "bouton « Tout voir »"), ""),
    ("@BOUTON@", BOUTON.replace('"pill"', '"flat"/><class name="tippos-voir"').replace(prop("halign", 3), prop("halign", 2) + prop("hexpand", "true")).replace(prop("margin-top", 5), "")))

# ---- 4. Cartes : mêmes marges que les applis TippOS
retoucher("bz-app-tile.ui",
    ("".join(prop(f"margin-{c}", 12) for c in ("start", "end", "top", "bottom")) + prop("orientation", 0) + prop("spacing", 15), prop("margin-start", 16) + prop("margin-end", 16) + prop("margin-top", 14) + prop("margin-bottom", 14) + prop("orientation", 0) + prop("spacing", 14)),
    (prop("pixel-size", 64), prop("pixel-size", 52)))
retoucher("bz-category-tile.ui",
    ("".join(prop(f"margin-{c}", v) for c, v in (("start", 16), ("end", 16), ("top", 24), ("bottom", 24))) + prop("orientation", 1) + prop("spacing", 12) + prop("valign", 3) + prop("halign", 3),
     "".join(prop(f"margin-{c}", v) for c, v in (("start", 14), ("end", 14), ("top", 12), ("bottom", 12))) + prop("orientation", 0) + prop("spacing", 14) + prop("valign", 3) + prop("halign", 1)),
    (prop("pixel-size", 48), prop("pixel-size", 22)),
    (prop("halign", 3) + prop("xalign", "0.5"), prop("halign", 1) + prop("xalign", 0)))

# ---- 5. Feuille de style : celle de Bazaar, puis la nôtre. Le verre seulement si KWin floute derrière la fenêtre (kwinrc), sinon un fond plein.
try: verre = NOM.lower() in open("/etc/xdg/kwinrc", encoding="utf-8").read().lower()
except OSError: verre = False
css = open(f"{ICI}/boutique.css", encoding="utf-8").read()
ecrire("style.css", lire("style.css") + "\n" + (css if verre else re.sub(r"/\* VERRE \*/.*?/\* FIN DU VERRE \*/", "", css, flags=re.S)))

# ---- 6. Textes : la boutique s'appelle « Boutique », et les boutons disent « Tout voir »
def catalogue(p):
    with open(p, "rb") as h: return dict(gettext.GNUTranslations(h)._catalog)
def ecrire_mo(p, c):
    brut = {}
    for k, v in c.items():                                             # les pluriels sont rangés (texte, rang) : les regrouper
        if isinstance(k, tuple): brut.setdefault(k[0], {})[k[1]] = v
        else: brut[k] = v
    L = sorted(((k + ("\0" + PLURIELS.get(k, k) if isinstance(v, dict) else "")).encode(), ("\0".join(v[i] for i in sorted(v)) if isinstance(v, dict) else v).encode()) for k, v in brut.items())
    n = len(L); o = 28 + 16 * n; a, b, corps = [], [], b""
    for k, _ in L: a += [len(k), o + len(corps)]; corps += k + b"\0"
    for _, v in L: b += [len(v), o + len(corps)]; corps += v + b"\0"
    os.makedirs(os.path.dirname(p), exist_ok=True)
    open(p, "wb").write(struct.pack("<7I", 0x950412DE, 0, n, 28, 28 + 8 * n, 0, 0) + struct.pack(f"<{2*n}I", *a) + struct.pack(f"<{2*n}I", *b) + corps)
def pluriels(p):                                                       # le second texte anglais (« %d apps ») est perdu par gettext.py : le relire
    d = open(p, "rb").read(); n, o = struct.unpack_from("<2I", d, 8); r = {}
    for i in range(n):
        l, q = struct.unpack_from("<2I", d, o + 8 * i); k = d[q:q + l].decode()
        if "\0" in k: r[k.split("\0")[0]] = k.split("\0", 1)[1]
    return r
MO = "/usr/share/locale/{}/LC_MESSAGES/bazaar.mo"; PLURIELS = pluriels(MO.format("fr"))
TEXTES = {
    "fr": {"Software": "Boutique", "Explore": "Découvrir", "Search": "Rechercher", "Browse Categories": "Catégories", "Search Apps, Games, Software": "Applis, jeux, logiciels…", "We​ ♥​ Games": "Jeux", "_About Bazaar": "À _propos", "_Quit Bazaar": "_Quitter", "Refreshing": "Un instant…", "*": "Tout voir"},
    "ja": {"Software": "ストア", "Explore": "見つける", "Curated": "おすすめ", "Library": "ライブラリ", "Browse Categories": "カテゴリ", "New": "新着", "Popular": "人気", "Trending": "話題", "Updated": "更新", "We​ ♥​ Games": "ゲーム", "_About Bazaar": "このアプリについて(_A)", "_Quit Bazaar": "終了(_Q)", "*": "すべて見る"},
    "en": {"Software": "Software", "Explore": "Discover", "Curated": "Picks", "Browse Categories": "Categories", "Search Apps, Games, Software": "Apps, games, software…", "We​ ♥​ Games": "Games", "_About Bazaar": "_About", "_Quit Bazaar": "_Quit", "Refreshing": "One moment…", "*": "See all"},
    "de": {"Software": "Software", "*": "Alle anzeigen"}, "es": {"Software": "Tienda", "*": "Ver todo"}, "ko": {"Software": "스토어", "*": "모두 보기"},
}
MODELE = catalogue(MO.format("fr")); PLUS = [k for k in MODELE if isinstance(k, str) and re.match(r"More [A-Z]", k) and k != "More Add-Ons"]
if len(PLUS) < 15: stop("les textes des boutons « Plus de… » ont changé")
for l, t in TEXTES.items():
    p = MO.format(l)
    if l == "en": c = {"": "Content-Type: text/plain; charset=UTF-8\nPlural-Forms: nplurals=2; plural=n != 1;\n"}
    elif os.path.exists(p): c = catalogue(p); PLURIELS = pluriels(p)
    else: continue
    for k, v in t.items():
        if k not in ("*", "Software") and k not in MODELE: stop(f"texte disparu : {k}")
        if k != "*": c[k] = v
    for k in PLUS: c[k] = t["*"]
    ecrire_mo(p, c)
if catalogue(MO.format("fr"))["Explore"] != "Découvrir": stop("textes mal écrits")

# ---- 7. Chaque façon d'ouvrir la boutique passe par nos écrans (Dock, lien, recherche, démarrage par D-Bus ou systemd)
E = f"G_RESOURCE_OVERLAYS={R}={POSE}"
for p, a, b in ((f"/usr/share/applications/{NOM}.desktop", "Exec=bazaar-daemon", f"Exec=env {E} bazaar-daemon"),
                (f"/usr/share/dbus-1/services/{NOM}.service", "Exec=/usr/bin/bazaar-daemon", f"Exec=/usr/bin/env {E} /usr/bin/bazaar-daemon"),
                (f"/usr/share/dbus-1/services/{NOM}.SearchProvider.service", "Exec=/usr/bin/bazaar-daemon", f"Exec=/usr/bin/env {E} /usr/bin/bazaar-daemon"),
                (f"/usr/lib/systemd/user/{NOM}.service", "ExecStart=", f"Environment={E}\nExecStart=")):
    t = open(p, encoding="utf-8").read()
    if E in t: continue
    if a not in t: stop(f"{p} a changé")
    open(p, "w", encoding="utf-8").write(t.replace(a, b))
for p in glob.glob("/usr/share/ublue-os/bazaar/*.jxl") + ["/usr/share/ublue-os/bazaar/hooks.py"]:
    if os.path.exists(p): os.remove(p)                                 # bannières et messages de Bazzite, plus utilisés
subprocess.run(["glib-compile-schemas", "/usr/share/glib-2.0/schemas"], check=True)
print("Boutique TippOS posée", "(verre)" if verre else "(fond plein)")
