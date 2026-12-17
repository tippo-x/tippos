"""Tests de l'analyse de l'outil Jeux (manettes, batterie, avancement, MangoHud) : python3 test_jeux.py"""
import importlib.machinery, importlib.util, os, sys
sys.dont_write_bytecode = True
f = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../system_files/usr/libexec/tippos/jeux")
l = importlib.machinery.SourceFileLoader("jeux", f); s = importlib.util.spec_from_loader("jeux", l); J = importlib.util.module_from_spec(s); l.exec_module(J)

PROC = '''I: Bus=0003 Vendor=045e Product=028e Version=0110
N: Name="Microsoft X-Box 360 pad"
H: Handlers=event12 js0

I: Bus=0003 Vendor=046d Product=c534 Version=0111
N: Name="Logitech USB Receiver"
H: Handlers=sysrq kbd event3 leds

I: Bus=0003 Vendor=054c Product=0ce6 Version=8111
N: Name="Wireless Controller"
H: Handlers=event20 js1

I: Bus=0003 Vendor=054c Product=0ce6 Version=8111
N: Name="Wireless Controller Motion Sensors"
H: Handlers=event21
'''
assert J.analyser_manettes(PROC) == ["Microsoft X-Box 360 pad", "Wireless Controller"]
# Une tablette ou un stylet qui déclare un « jsN » n'est pas une manette (crayon 0x14b : « 800 » dans le 6e mot ; bouton A 0x130 : bit 48 du 5e mot)
TAB = 'I: Bus=0003 Vendor=056a Product=0374 Version=0110\nN: Name="Wacom Intuos S Pen"\nH: Handlers=event9 js2\nB: KEY=800 0 0 0 0 0\n'
PAD = 'I: Bus=0003 Vendor=045e Product=028e Version=0110\nN: Name="Pad filaire"\nH: Handlers=event12 js0\nB: KEY=1000000000000 0 0 0 0\n'
assert J.analyser_manettes(TAB) == [] and J.analyser_manettes(PAD) == ["Pad filaire"] and J.analyser_manettes(PROC + "\n" + TAB) == ["Microsoft X-Box 360 pad", "Wireless Controller"]
assert J.analyser_manettes('N: Name="Tablette graphique"\nH: Handlers=event3 js4\n') == []                  # sans ligne KEY : le nom suffit
assert J._touches("B: KEY=800 0 0 0 0 0") == {0x14b} and J._touches("B: KEY=zz") == set()
assert J.analyser_manettes("") == [] and J.analyser_manettes("n'importe quoi") == []

UP = '''  native-path:          gip0
  model:                Xbox Wireless Controller
  power supply:         no
  updated:              mar. 15 déc. 2026
  battery
    present:             yes
    state:               discharging
    percentage:          55%
    icon-name:          'battery-good-symbolic'
'''
p = J.analyser_upower(UP); assert p["model"] == "Xbox Wireless Controller" and p["pourcent"] == 55
assert J.analyser_upower("  model: X\n  line-power\n    online: yes\n") is None
r = J.associer(["Xbox Wireless Controller", "Autre"], [{"model": "xbox wireless controller", "pourcent": 55, "jeu": True}])
assert r == [{"nom": "Xbox Wireless Controller", "batterie": 55}, {"nom": "Autre", "batterie": None}]
r = J.associer(["Wireless Controller"], [{"model": "DualSense", "pourcent": 80, "jeu": True}]); assert r[0]["batterie"] == 80   # une manette, une pile
r = J.associer(["Pad filaire"], [{"model": "Portable", "pourcent": 90, "jeu": False}]); assert r[0]["batterie"] is None          # la pile de l'ordinateur n'est pas celle de la manette

assert J.progression("Installing… ████ 45%") == 45 and J.progression("Installing 2/4") == 25 and J.progression("Looking for matches") == -1
assert J.progression("Installing runtime/org.freedesktop.Platform/x86_64/26.08") == -1
assert J.progression("100%") == 100 and J.progression("150%") == 100

D = "[Desktop Entry]\nName=Steam\nExec=/usr/bin/steam %U\nActions=Store;\n[Desktop Action Store]\nExec=steam steam://store\n"
o = J.prefixer_exec(D); assert o.count("Exec=env MANGOHUD=1 ") == 2 and "Name=Steam" in o and J.prefixer_exec(o) == o

assert J.branche_extension("org.freedesktop.Platform/x86_64/26.08", []) == "26.08"
assert J.branche_extension("org.gnome.Platform/x86_64/51", ["24.08", "25.08"]) == "25.08"
assert J.branche_extension("", []) == "26.08"
assert J.RESEAU.search("error: Unable to connect to dl.flathub.org") and not J.RESEAU.search("error: no space left on device")
assert "MANGOHUD" not in J.CONF_MANGOHUD and "cpu_temp" in J.CONF_MANGOHUD and "gpu_temp" in J.CONF_MANGOHUD and J.MARQUE in J.CONF_MANGOHUD
print("Jeux : tout est bon")
