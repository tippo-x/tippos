"""Liste les icônes visibles dans l'image : inventaire.py <sortie>"""
import glob, json, os, re, subprocess, sys, collections
S = sys.argv[1]
def lire(f):
    d, sec = {}, None
    for l in open(f, encoding="utf-8", errors="replace"):
        l = l.rstrip("\n")
        if l.startswith("["): sec = l; continue
        if sec == "[Desktop Entry]" and "=" in l: k, v = l.split("=", 1); d.setdefault(k.strip(), v.strip())
    return d
def vu(d): return d.get("NoDisplay", "").lower() != "true" and d.get("Hidden", "").lower() != "true" and d.get("Icon") and (not d.get("OnlyShowIn") or "KDE" in d["OnlyShowIn"]) and "KDE" not in d.get("NotShowIn", "")
nom = lambda d: d.get("Name[fr]") or d.get("Name", "")
A, K, N = [], [], []
for f in sorted(glob.glob("/usr/share/applications/**/*.desktop", recursive=True)):
    d = lire(f); b = os.path.basename(f)
    if b.startswith("kcm_") or "kcm" in d.get("Exec", ""): K.append([d.get("Icon", "?"), nom(d)])
    elif vu(d): A.append([d["Icon"], nom(d)])
    elif d.get("Icon"): N.append([d["Icon"], nom(d) or b])
C = [[lire(f).get("Icon", "?"), nom(lire(f))] for f in sorted(glob.glob("/usr/share/systemsettings/categories/*.desktop"))]
D = [[lire(f).get("Icon", "?"), nom(lire(f))] for f in sorted(glob.glob("/usr/share/desktop-directories/*.directory"))]
tous = set()
for r in ("breeze", "Colloid", "Colloid-Dark", "hicolor", "TippOS"):
    for _, _, fs in os.walk(f"/usr/share/icons/{r}"): tous |= {re.sub(r"\.(svgz?|png)$", "", x) for x in fs}
def chaines(f):
    r = set()
    for o in ([], ["-el"]): r |= set(subprocess.run(["strings", "-n", "4", *o, f], capture_output=True, text=True, errors="replace").stdout.split("\n"))
    return {x for x in r if x in tous and ("-" in x or x in ("folder", "computer", "preferences", "configure", "document", "kwin"))}
cpt = collections.defaultdict(set)
B = [x for p in ("/usr/bin/dolphin", "/usr/bin/konsole", "/usr/bin/systemsettings", "/usr/bin/kwrite", "/usr/bin/spectacle", "/usr/bin/gwenview", "/usr/bin/ark", "/usr/bin/plasma*", "/usr/bin/haruna", "/usr/bin/okular", "/usr/bin/bazaar", "/usr/bin/tippos-*", "/usr/lib64/libdolphin*.so.?", "/usr/lib64/libkonsole*.so.?", "/usr/lib64/libKF6*.so.6", "/usr/lib64/libkate*.so*", "/usr/lib64/libkwin.so.?", "/usr/lib64/qt6/plugins/plasma/**/*.so", "/usr/lib64/qt6/plugins/kf6/**/*.so", "/usr/lib64/qt6/plugins/*.so", "/usr/lib64/qt6/qml/org/kde/**/*.so") for x in glob.glob(p, recursive=True)]
for f in B:
    for x in chaines(f): cpt[x].add(os.path.basename(f))
for f in glob.glob("/usr/share/plasma/**/*.qml", recursive=True) + glob.glob("/usr/share/plasma/**/*.js", recursive=True) + glob.glob("/usr/share/kio/servicemenus/*.desktop") + glob.glob("/usr/share/kwin*/**/*.qml", recursive=True) + glob.glob("/usr/share/templates/*.desktop") + glob.glob("/usr/lib64/qt6/qml/org/kde/**/*.qml", recursive=True):
    for x in set(re.findall(r"[a-zA-Z0-9.-]+", open(f, errors="replace").read())):
        if x in tous and "-" in x: cpt[x].add("/".join(f.split("/")[-4:]))
json.dump({k: sorted(v) for k, v in sorted(cpt.items(), key=lambda t: -len(t[1]))}, open(S + "/noms.json", "w"), indent=0)
g = lambda s: [[x, ""] for x in s.split()]
Act = [[x, ""] for x in cpt if not x.startswith(("preferences-", "application-", "folder", "audio-x", "image-x", "text-x", "video-x", "fcitx", "battery-", "network-wireless", "input-", "flag-"))]
def secs(titre, l, n=96): 
    l = [list(t) for t in dict.fromkeys(map(tuple, l))]
    return [{"titre": f"{titre} {i//n+1}", "noms": l[i:i+n]} for i in range(0, len(l), n)]
F = g("folder folder-open user-home user-desktop folder-desktop folder-documents folder-download folder-downloads folder-music folder-pictures folder-videos folder-publicshare folder-public folder-templates folder-network folder-remote network-workgroup network-server folder-recent folder-favorites folder-bookmark folder-games folder-cloud folder-git folder-development folder-script folder-locked folder-temp folder-root folder-saved-search folder-image folder-video folder-sound folder-text folder-important folder-activities folder-tar folder-print folder-mail folder-html folder-flatpak folder-steam user-trash user-trash-full user-trash-symbolic user-bookmarks drive-harddisk drive-harddisk-root drive-removable-media drive-removable-media-usb media-flash-sd-mmc media-optical media-flash phone smartphone camera-photo computer computer-laptop folder-symbolic user-home-symbolic user-desktop-symbolic folder-documents-symbolic folder-download-symbolic folder-music-symbolic folder-pictures-symbolic folder-videos-symbolic folder-recent-symbolic document-open-recent folder-network-symbolic drive-harddisk-symbolic network-workgroup-symbolic")
M = g("text-plain text-x-generic text-markdown text-html text-css text-csv text-x-python text-x-script application-x-shellscript text-x-c++src text-x-csrc text-x-chdr application-json application-xml text-xml application-javascript text-x-java text-rust text-x-go application-yaml application-toml text-x-log application-pdf application-rtf application-msword application-vnd.openxmlformats-officedocument.wordprocessingml.document application-vnd.openxmlformats-officedocument.spreadsheetml.sheet application-vnd.openxmlformats-officedocument.presentationml.presentation application-vnd.oasis.opendocument.text application-vnd.oasis.opendocument.spreadsheet application-vnd.oasis.opendocument.presentation x-office-document x-office-spreadsheet x-office-presentation application-epub+zip image-x-generic image-png image-jpeg image-svg+xml image-gif image-webp audio-x-generic audio-mpeg audio-flac video-x-generic video-mp4 video-x-matroska application-zip application-x-tar application-x-compressed-tar application-x-7z-compressed application-vnd.rar application-x-archive application-x-executable application-x-ms-dos-executable application-x-msdownload application-x-msi application-vnd.appimage application-x-desktop application-x-sharedlib application-octet-stream application-x-cd-image application-x-raw-disk-image application-x-rpm application-x-deb application-vnd.flatpak application-vnd.flatpak.ref application-x-bittorrent application-x-font-ttf font-x-generic font-ttf text-calendar text-vcard x-content-x-generic unknown inode-directory application-x-trash application-x-zerosize application-sql application-x-sqlite3 application-certificate message-rfc822 model-stl")
json.dump(secs("Applis du menu", A) + secs("Catégories du menu", D) + secs("Réglages, catégories", C) + secs("Réglages, pages", K) + secs("Applis cachées", N), open(S + "/applis.json", "w"))
json.dump(secs("Dossiers et lieux", F) + secs("Types de fichiers", M), open(S + "/fichiers.json", "w"))
json.dump(secs("Actions", Act, 180), open(S + "/actions.json", "w"))
json.dump(secs("preferences et divers", [[x, ""] for x in cpt if x.startswith(("preferences-", "input-"))], 180), open(S + "/preferences.json", "w"))
