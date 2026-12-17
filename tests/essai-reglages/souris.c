#include <wayland-client.h>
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
  if (c > 3 && !strcmp(a[3], "bas")) { for (int i = 0; i < 12; i++) { org_kde_kwin_fake_input_axis(f, 0, wl_fixed_from_double(40)); wl_display_roundtrip(d); usleep(30000); } return 0; }
  if (c > 4) { const char *l = "abcdefghijklmnopqrstuvwxyz"; int k[] = {30,48,46,32,18,33,34,35,23,36,37,38,50,49,24,25,16,19,31,20,22,47,17,45,21,44};
    for (const char *p = a[4]; *p; p++) { const char *q = strchr(l, *p); int n = *p == 0x2a ? 1 : q ? k[q - l] : 57; org_kde_kwin_fake_input_keyboard_key(f, n, 1); wl_display_roundtrip(d); usleep(20000); org_kde_kwin_fake_input_keyboard_key(f, n, 0); wl_display_roundtrip(d); usleep(60000); } return 0; }
  if (c > 3) { int b = !strcmp(a[3], "droit") ? 0x111 : 0x110; org_kde_kwin_fake_input_button(f, b, 1); wl_display_roundtrip(d); usleep(60000); org_kde_kwin_fake_input_button(f, b, 0); wl_display_roundtrip(d); }
  return 0; }
