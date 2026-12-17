import time
from gi.repository import Gio, GLib
b = Gio.bus_get_sync(Gio.BusType.SESSION)
v = lambda t, x: GLib.Variant(t, x)
p = b.call_sync("org.kde.kuiserver", "/JobViewServer", "org.kde.JobViewServerV2", "requestView", v("(sia{sv})", ("org.kde.dolphin", 3, {"title": v("s", "Copie en cours")})), None, 0, -1, None).unpack()[0]
G = 1 << 30; t = 0
import signal, sys
def fin(*_): b.call_sync("org.kde.kuiserver", p, "org.kde.JobViewV3", "terminate", v("(usa{sv})", (0, "", {})), None, 0, -1, None); time.sleep(6); sys.exit()
signal.signal(signal.SIGTERM, fin)
while True:
    f = 2.9 + t * .01; t += 1
    b.call_sync("org.kde.kuiserver", p, "org.kde.JobViewV3", "update", v("(a{sv})", ({"title": v("s", "Copie en cours"), "percent": v("u", int(f / 4.6 * 100)), "totalBytes": v("t", int(4.6 * G)), "processedBytes": v("t", int(f * G)), "speed": v("t", 24 << 20),
        "totalFiles": v("t", 128), "processedFiles": v("t", 80), "destUrl": v("s", "file:///home/essai/Vid%C3%A9os"), "descriptionLabel1": v("s", "Source"), "descriptionValue1": v("s", "/home/essai/Téléchargements")},)), None, 0, -1, None)
    time.sleep(.5)
