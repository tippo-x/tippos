import time
from gi.repository import Gio, GLib
b = Gio.bus_get_sync(Gio.BusType.SESSION)
b.call_sync("org.freedesktop.Notifications", "/org/freedesktop/Notifications", "org.freedesktop.Notifications", "Notify", GLib.Variant("(susssasa{sv}i)", ("Messages", 0, "appli-inconnue", "Camille", "Tu viens ce soir ? On mange vers vingt heures.", ["inline-reply", "Répondre", "lu", "Marquer comme lu"], {"x-kde-reply-placeholder-text": GLib.Variant("s", "Répondre à Camille…")}, 0)), None, 0, -1, None)
time.sleep(60)
