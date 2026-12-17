"""TEMPORAIRE : faux appareils (Wi-Fi, Bluetooth, batterie) sur le bus système du conteneur."""
import subprocess, sys, time, dbus
def lancer(*a): return subprocess.Popen([sys.executable, "-m", "dbusmock", "--system", *a])
ps = [lancer("--template", t) for t in ("networkmanager", "bluez5", "upower", "upower_power_profiles_daemon", "power_profiles_daemon")]
time.sleep(3); b = dbus.SystemBus()
def faire(nom, f):
    try: f(); print("ok", nom, flush=True)
    except Exception as e: print("!!", nom, e, flush=True)
def nm():
    m = dbus.Interface(b.get_object("org.freedesktop.NetworkManager", "/org/freedesktop/NetworkManager"), "org.freedesktop.DBus.Mock")
    w = m.AddWiFiDevice("wifi0", "wlan0", 100); pts = []
    for i, (s, f, sec) in enumerate((("Freebox-8A21", 92, 0x188), ("Maison_5G", 78, 0x188), ("Livebox-F3D0", 45, 0x188), ("Café des Arts", 34, 0), ("Un réseau au nom vraiment très très long", 20, 0x188))):
        pts.append(m.AddAccessPoint(w, f"AP{i}", s, f"00:23:F8:7E:12:B{i}", 2, 5180, 54000, dbus.Byte(f), dbus.UInt32(sec)))
    c = m.AddWiFiConnection(w, "c0", "Freebox-8A21", "wpa-psk"); m.AddWiFiConnection(w, "c1", "Maison_5G", "wpa-psk")
    m.AddActiveConnection(dbus.Array([w], signature="o"), c, pts[0], "a0", 2)
def bt():
    m = dbus.Interface(b.get_object("org.bluez", "/org/bluez"), "org.bluez.Mock"); dbus.Interface(b.get_object("org.bluez", "/"), "org.freedesktop.DBus.Mock").AddObject("/org/bluez/profils", "org.bluez.ProfileManager1", {}, dbus.Array([], signature="(ssss)")); m.AddAdapter("hci0", "PC")
    for a, n, ic, on in (("11:22:33:44:55:66", "Casque du salon", "audio-headset", 1), ("11:22:33:44:55:67", "Manette sans fil", "input-gaming", 0), ("11:22:33:44:55:68", "Clavier de bureau", "input-keyboard", 0)):
        d = m.AddDevice("hci0", a, n); m.PairDevice("hci0", a)
        if on: m.ConnectDevice("hci0", a)
        dbus.Interface(b.get_object("org.bluez", d), "org.freedesktop.DBus.Mock").UpdateProperties("org.bluez.Device1", {"Icon": ic})
def up():
    m = dbus.Interface(b.get_object("org.freedesktop.UPower", "/org/freedesktop/UPower"), "org.freedesktop.DBus.Mock")
    m.AddAC("AC", "Secteur"); d = m.AddChargingBattery("BAT0", "Batterie", 82.0, 2520); dbus.Interface(b.get_object("org.freedesktop.UPower", d), "org.freedesktop.DBus.Mock").AddProperty("org.freedesktop.UPower.Device", "Capacity", dbus.Double(97.0))
for n, f in (("réseau", nm), ("bluetooth", bt), ("batterie", up)): faire(n, f)
for p in ps: p.wait()
