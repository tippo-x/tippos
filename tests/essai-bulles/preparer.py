"""TEMPORAIRE : écrit les petits fichiers de l'essai (souris, travail, glyphes, zone, workflow)."""
import os
D = os.path.dirname(os.path.abspath(__file__)); R = os.path.dirname(os.path.dirname(D))
def w(p, s): os.makedirs(os.path.dirname(p), exist_ok=True); open(p, "w", encoding="utf-8", newline="\n").write(s)
w(f"{D}/souris.c", r'''#include <wayland-client.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include "fi.h"
static struct org_kde_kwin_fake_input *f;
static void g(void *d, struct wl_registry *r, uint32_t n, const char *i, uint32_t v) { if (!strcmp(i, "org_kde_kwin_fake_input")) f = wl_registry_bind(r, n, &org_kde_kwin_fake_input_interface, v < 4 ? v : 4); }
static void h(void *d, struct wl_registry *r, uint32_t n) {}
static const struct wl_registry_listener l = { g, h };
int main(int c, char **a) {
  struct wl_display *d = wl_display_connect(NULL); if (!d || c < 3) return 1;
  struct wl_registry *r = wl_display_get_registry(d); wl_registry_add_listener(r, &l, NULL); wl_display_roundtrip(d);
  if (!f) { fprintf(stderr, "pas de fake input\n"); return 2; }
  org_kde_kwin_fake_input_authenticate(f, "essai", "captures"); wl_display_roundtrip(d);
  double x = atof(a[1]), y = atof(a[2]);
  for (int i = 6; i >= 0; i--) { org_kde_kwin_fake_input_pointer_motion_absolute(f, wl_fixed_from_double(x - i), wl_fixed_from_double(y)); wl_display_roundtrip(d); usleep(30000); }
  if (c > 3) { int b = !strcmp(a[3], "droit") ? 0x111 : 0x110; org_kde_kwin_fake_input_button(f, b, 1); wl_display_roundtrip(d); usleep(60000); org_kde_kwin_fake_input_button(f, b, 0); wl_display_roundtrip(d); }
  return 0; }
''')
w(f"{D}/travail.py", r'''import time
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
''')
w(f"{D}/glyphes.py", r'''import glob, os, shutil, sys
from fontTools.ttLib import TTCollection, TTFont
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.boundsPen import BoundsPen
from fontTools.varLib.instancer import instantiateVariableFont
F = [f for m in ("*CJK*Medium*", "*CJK*", "*JP*") for f in sorted(glob.glob("/usr/share/fonts/**/" + m, recursive=True)) if "Sans" in f and "Mono" not in f]; print(F)
p = F[0]; ft = next(x for x in TTCollection(p) if "JP" in str(x["name"].getDebugName(1))) if p.endswith(".ttc") else TTFont(p)
if "fvar" in ft: ft = instantiateVariableFont(ft, {"wght": 700})
gs, cm = ft.getGlyphSet(), ft.getBestCmap()
def trace(c, haut):
    n = cm[ord(c)]; b = BoundsPen(gs); gs[n].draw(b); x0, y0, x1, y1 = b.bounds; k = haut / max(y1 - y0, (x1 - x0) * .9)
    s = SVGPathPen(gs, ntos=lambda v: f"{v:.2f}".rstrip("0").rstrip(".")); gs[n].draw(TransformPen(s, (k, 0, 0, -k, 12 - k * (x0 + x1) / 2, 12 + k * (y0 + y1) / 2))); return s.getCommands()
J = {"hiragana": trace("あ", 18), "katakana_full": trace("ア", 17.5), "katakana_half": trace("ｱ", 17.5), "alpha_full": trace("Ａ", 15), "alpha_half": trace("A", 15), "direct": trace("A", 15)}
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
''')
w(f"{D}/zone.js", '''var zone = barre.addWidget("org.kde.plasma.systemtray");
zone.currentConfigGroup = ["General"];
// Déjà dans le centre de contrôle (ou inutile tous les jours) : replié, jamais perdu
zone.writeConfig("hiddenItems", ["org.kde.plasma.clipboard", "org.kde.plasma.brightness", "org.kde.plasma.bluetooth", "org.kde.plasma.mediacontroller", "org.kde.plasma.keyboardlayout", "org.kde.plasma.keyboardindicator", "org.kde.plasma.manage-inputmethod", "org.kde.kscreen", "org.kde.plasma.weather"]);
zone.writeConfig("shownItems", ["org.kde.plasma.networkmanagement", "org.kde.plasma.volume"]);
zone.writeConfig("iconSpacing", 3);
''')
w(f"{R}/.github/workflows/essai-bulles.yml", '''name: Essai des bulles (temporaire)
on: { push: { branches: [ui-notifs] } }
permissions: { contents: read }
concurrency: { group: essai-bulles, cancel-in-progress: true }
jobs:
  captures:
    runs-on: ubuntu-26.04
    timeout-minutes: 45
    steps:
      - uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7
      - name: Compiler et photographier dans l'image
        run: |
          mkdir -p captures
          sudo modprobe vgem || { sudo apt-get update -q; sudo apt-get install -yq "linux-modules-extra-$(uname -r)"; sudo modprobe vgem; } || true
          ls -l /dev/dri || true; G=; [ -d /dev/dri ] && G="--device /dev/dri"
          sudo docker run --rm --privileged $G --shm-size 1g -v "$PWD:/src" -v "$PWD/captures:/captures" ghcr.io/tippo-x/tippos-amd:latest bash /src/tests/essai-bulles/compiler.sh
      - uses: actions/upload-artifact@cf430e030ddbb5b0abf93d22962f4752f3646cd9 # v7.0.2
        if: always()
        with: { name: captures, path: captures }
''')
print("ok")
