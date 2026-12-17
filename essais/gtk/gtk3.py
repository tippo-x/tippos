# Une fenêtre GTK 3 avec les éléments courants
import gi; gi.require_version("Gtk", "3.0")
from gi.repository import Gtk, GLib
GLib.set_prgname("essai3"); w = Gtk.Window(); b = Gtk.HeaderBar(title="Carnet", subtitle="Appli GTK 3", show_close_button=True); w.set_titlebar(b)
n = Gtk.Button.new_from_icon_name("list-add-symbolic", 1); b.pack_start(n); b.pack_end(Gtk.Button.new_from_icon_name("open-menu-symbolic", 1))
h = Gtk.Box(); g = Gtk.ListBox(); g.get_style_context().add_class("navigation-sidebar"); g.set_size_request(200, -1)
for t in ("Tous les carnets", "Voyages", "Recettes", "Idées"): g.add(Gtk.Label(label=t, xalign=0, margin=9))
h.add(g); v = Gtk.Box(orientation=1, spacing=14, margin=24); h.pack_start(v, True, True, 0)
v.add(Gtk.Label(label="<span size='x-large' weight='bold'>Préférences du carnet</span>", use_markup=True, xalign=0)); v.add(Gtk.Label(label="Où la graisse et le rendu doivent être ceux du bureau : 0123456789", xalign=0))
v.add(Gtk.Entry(text="Nom du carnet")); r = Gtk.Box(spacing=12); r.add(Gtk.Switch(active=True, valign=3)); r.add(Gtk.Switch(valign=3)); c = Gtk.CheckButton(label="Synchroniser"); c.set_active(True); r.add(c)
d = Gtk.RadioButton(label="Choix"); r.add(d); v.add(r); s = Gtk.Scale.new_with_range(0, 0, 100, 1); s.set_value(40); v.add(s); p = Gtk.ProgressBar(fraction=.6); v.add(p)
e = Gtk.Box(spacing=10, halign=2); e.add(Gtk.Button(label="Annuler")); k = Gtk.Button(label="Enregistrer"); k.get_style_context().add_class("suggested-action"); e.add(k); z = Gtk.Button(label="Supprimer"); z.get_style_context().add_class("destructive-action"); e.add(z); v.pack_end(e, False, False, 0)
w.add(h); w.set_default_size(900, 640); w.connect("destroy", Gtk.main_quit); w.show_all()
import sys
if "ouvrir" in sys.argv: f = Gtk.FileChooserNative.new("Ouvrir un carnet", w, Gtk.FileChooserAction.OPEN, None, None); f.show()
Gtk.main()
