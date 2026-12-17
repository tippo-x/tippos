import glob, os, shutil, sys
from fontTools.ttLib import TTCollection, TTFont
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.boundsPen import BoundsPen
from fontTools.varLib.instancer import instantiateVariableFont
F = [f for m in ("*CJK*Bold*", "*CJK*", "*JP*") for f in sorted(glob.glob("/usr/share/fonts/**/" + m, recursive=True)) if "Sans" in f and "Mono" not in f]; print(F)
p = F[0]; ft = next(x for x in TTCollection(p) if "JP" in str(x["name"].getDebugName(1))) if p.endswith(".ttc") else TTFont(p)
if "fvar" in ft: ft = instantiateVariableFont(ft, {"wght": 700})
gs, cm = ft.getGlyphSet(), ft.getBestCmap()
def trace(c, haut):
    n = cm[ord(c)]; b = BoundsPen(gs); gs[n].draw(b); x0, y0, x1, y1 = b.bounds; k = haut / max(y1 - y0, (x1 - x0) * .9)
    s = SVGPathPen(gs, ntos=lambda v: f"{v:.2f}".rstrip("0").rstrip(".")); gs[n].draw(TransformPen(s, (k, 0, 0, -k, 12 - k * (x0 + x1) / 2, 12 + k * (y0 + y1) / 2))); return s.getCommands()
J = {"hiragana": trace("あ", 19), "katakana_full": trace("ア", 17.5), "katakana_half": trace("ｱ", 17.5), "alpha_full": trace("Ａ", 16.5), "alpha_half": trace("A", 16.5), "direct": trace("A", 16.5)}
noms = {}
for k, d in J.items():
    for pre in ("fcitx_mozc_", "org.fcitx.Fcitx5.fcitx_mozc_", "fcitx-mozc-"): noms[pre + k] = d
for n in ("input-keyboard", "keyboard-layout", "fcitx-keyboard"): noms[n] = J["direct"]
for n in ("fcitx_mozc", "fcitx-mozc", "org.fcitx.Fcitx5.fcitx-mozc", "org.fcitx.Fcitx5.fcitx_mozc"): noms[n] = J["hiragana"]
for jeu, t in (("TippOS", "#f2f3f7"), ("TippOS-Clair", "#1b1d24")):
    d = f"{sys.argv[1]}/usr/share/icons/{jeu}/status/scalable"; s = f"{sys.argv[2]}/{jeu}"; os.makedirs(s, exist_ok=True)
    for n, g in noms.items():
        for suf, m in (("", 2.667), ("-symbolic", 1)):
            x = f'<svg xmlns="http://www.w3.org/2000/svg" width="22" height="22" viewBox="{-m} {-m} {round(24+2*m,3)} {round(24+2*m,3)}"><defs><style type="text/css" id="current-color-scheme">.ColorScheme-Text{{color:{t}}}</style></defs><path class="ColorScheme-Text" fill="currentColor" d="{g}"/></svg>\n'
            for q in (d, s): open(f"{q}/{n}{suf}.svg", "w", newline="\n").write(x)
print(len(noms), "glyphes")
