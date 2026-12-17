import json, subprocess, glob, os, re
D = "/usr/lib64/qt6/plugins/plasma/kcms"
for f in sorted(glob.glob(D + "/**/*.so", recursive=True)):
    b = open(f, "rb").read(); m = None
    r = subprocess.run(["/usr/lib64/qt6/bin/qtplugininfo", "--full-json", f], capture_output=True, text=True).stdout
    try: j = json.loads(r)["MetaData"]
    except Exception: print("??", f, r[:80]); continue
    k = j.get("KPlugin", {})
    print("|".join(str(x) for x in [os.path.relpath(f, D)[:-3], j.get("X-KDE-System-Settings-Parent-Category"), j.get("X-KDE-System-Settings-Parent-Category-V2"), j.get("X-KDE-Weight"), k.get("Icon"), k.get("Name"), k.get("Name[fr]"), k.get("Name[ja]"), j.get("X-KDE-System-Settings-Category"), j.get("X-KDE-System-Settings-Uses-ModuleData")]))
