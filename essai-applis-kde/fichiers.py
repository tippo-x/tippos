"""Fichiers d'exemple : une photo, d'autres images, un PDF de 3 pages, une archive, une note, une vidéo."""
import glob, os, subprocess, sys, zipfile
R = sys.argv[1]; fonds = sorted(glob.glob("/usr/share/wallpapers/TippOS*/contents/images/*.*"))
for n, s in zip(("lac", "montagne", "soir", "plage"), fonds * 4): subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", s, "-vf", "scale=1600:-2", f"{R}/Images/{n}.png"])
L = [["Guide de voyage", "Trois jours au bord du lac", "", "Jour 1 : arrivee et balade en ville", "Jour 2 : tour du lac a velo", "Jour 3 : marche et retour"], ["Jour 1", "", "Le train arrive a 10 h 12. La gare est a dix minutes du centre."], ["Jour 2", "", "Le tour fait 32 km, presque plat."]]
o = ["<</Type/Catalog/Pages 2 0 R>>", f"<</Type/Pages/Count 3/Kids[4 0 R 6 0 R 8 0 R]>>", "<</Type/Font/Subtype/Type1/BaseFont/Helvetica>>"]
for i, p in enumerate(L):
    s = "BT /F 30 Tf 70 740 Td " + " ".join(f"({t}) Tj 0 -{40 if j == 0 else 26} Td /F 15 Tf" for j, t in enumerate(p)) + " ET"
    o += [f"<</Type/Page/Parent 2 0 R/MediaBox[0 0 595 842]/Resources<</Font<</F 3 0 R>>>>/Contents {5 + 2*i} 0 R>>", f"<</Length {len(s)}>>stream\n{s}\nendstream"]
b, pos = "%PDF-1.4\n", []
for i, t in enumerate(o): pos.append(len(b)); b += f"{i+1} 0 obj{t}endobj\n"
x = len(b); b += f"xref\n0 {len(o)+1}\n0000000000 65535 f \n" + "".join(f"{p:010d} 00000 n \n" for p in pos) + f"trailer<</Size {len(o)+1}/Root 1 0 R>>\nstartxref\n{x}\n%%EOF"
open(f"{R}/Documents/guide.pdf", "w").write(b)
open(f"{R}/Documents/notes.txt", "w").write("Courses\n- pain\n- tomates\n- café\n\nÀ faire ce week-end\n- appeler Léa\n- réserver le train pour samedi matin\n")
with zipfile.ZipFile(f"{R}/Documents/vacances.zip", "w") as z:
    for f in ("lac", "montagne", "soir"): z.write(f"{R}/Images/{f}.png", f"Photos/{f}.png")
    z.write(f"{R}/Documents/guide.pdf", "guide.pdf"); z.write(f"{R}/Documents/notes.txt", "notes.txt")
subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-loop", "1", "-i", f"{R}/Images/lac.png", "-f", "lavfi", "-i", "anullsrc", "-t", "60", "-r", "10", "-vf", "scale=1280:720", "-pix_fmt", "yuv420p", f"{R}/Vidéos/plage.mp4"])
