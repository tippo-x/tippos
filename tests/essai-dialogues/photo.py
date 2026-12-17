import os, sys
from gi.repository import Gio, GLib
from PIL import Image
b = Gio.bus_get_sync(Gio.BusType.SESSION); r, w = os.pipe(); l = Gio.UnixFDList.new(); i = l.append(w)
v, _ = b.call_with_unix_fd_list_sync("org.kde.KWin", "/org/kde/KWin/ScreenShot2", "org.kde.KWin.ScreenShot2", "CaptureWorkspace",
    GLib.Variant("(a{sv}h)", ({"native-resolution": GLib.Variant("b", True), "include-cursor": GLib.Variant("b", False)}, i)), None, 0, 20000, l)
os.close(w); m = v.unpack()[0]; f = os.fdopen(r, "rb"); d = f.read(m["stride"] * m["height"])
Image.frombuffer("RGBA", (m["width"], m["height"]), d, "raw", {4: "BGRA", 5: "BGRA", 6: "BGRA"}.get(m["format"], "RGBA"), m["stride"], 1).convert("RGB").save(sys.argv[1])
