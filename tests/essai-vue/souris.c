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
  if (!strcmp(a[1], "touches")) { // 56+ 15+ 15- 2000 56- : touche enfoncee, relachee, attente en ms
    for (int i = 2; i < c; i++) { int n = atoi(a[i]); char s = a[i][strlen(a[i]) - 1]; if (s == '+' || s == '-') org_kde_kwin_fake_input_keyboard_key(f, n, s == '+'); else usleep(n * 1000); wl_display_roundtrip(d); usleep(60000); }
    return 0; }
  if (!strcmp(a[1], "glisser") && c > 5) { double x0=atof(a[2]),y0=atof(a[3]),x1=atof(a[4]),y1=atof(a[5]);
    org_kde_kwin_fake_input_pointer_motion_absolute(f, wl_fixed_from_double(x0), wl_fixed_from_double(y0)); wl_display_roundtrip(d); usleep(400000);
    org_kde_kwin_fake_input_button(f, 0x110, 1); wl_display_roundtrip(d); usleep(200000);
    for (int i=1;i<=30;i++) { org_kde_kwin_fake_input_pointer_motion_absolute(f, wl_fixed_from_double(x0+(x1-x0)*i/30), wl_fixed_from_double(y0+(y1-y0)*i/30)); wl_display_roundtrip(d); usleep(40000); }
    usleep(c > 6 ? atoi(a[6])*1000 : 300000); org_kde_kwin_fake_input_button(f, 0x110, 0); wl_display_roundtrip(d); return 0; }
  double x = atof(a[1]), y = atof(a[2]);
  for (int i = 6; i >= 0; i--) { org_kde_kwin_fake_input_pointer_motion_absolute(f, wl_fixed_from_double(x - i), wl_fixed_from_double(y)); wl_display_roundtrip(d); usleep(30000); }
  if (c > 3) { int b = !strcmp(a[3], "droit") ? 0x111 : 0x110; org_kde_kwin_fake_input_button(f, b, 1); wl_display_roundtrip(d); usleep(60000); org_kde_kwin_fake_input_button(f, b, 0); wl_display_roundtrip(d); }
  return 0; }

