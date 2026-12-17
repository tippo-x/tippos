// tippos-prechauffe : au démarrage, lit d'avance et dans l'ordre du disque les fichiers dont la connexion et le bureau ont besoin.
//   prechauffe demarrage LISTE CLE SIGNAL   LISTE connue pour cette CLE (version du système) : lire. Sinon : apprendre, jusqu'à ce que SIGNAL (motif) existe.
// Sans lui, chaque programme attend ses propres lectures, éparpillées sur le disque. La liste ne contient que des fichiers de /usr et /etc, jamais ceux de la personne.
#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <glob.h>
#include <linux/fiemap.h>
#include <linux/fs.h>
#include <poll.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/fanotify.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>

typedef struct { char *nom; unsigned long long place; long debut, pages; } Morceau;   // pages de 4 Kio
static Morceau *m; static size_t nb, cap;
static void ajouter(const char *nom, unsigned long long place, long debut, long pages) {
    if (nb == cap) { cap = cap ? cap * 2 : 4096; m = realloc(m, cap * sizeof *m); if (!m) exit(1); }
    m[nb++] = (Morceau){ strdup(nom), place, debut, pages };
}

/* ---- Lire ---- */
static size_t suivant;
static void *lecteur(void *x) {
    (void)x; size_t i;
    while ((i = __atomic_fetch_add(&suivant, 1, __ATOMIC_RELAXED)) < nb) {
        int f = open(m[i].nom, O_RDONLY | O_CLOEXEC | O_NOFOLLOW | O_NOATIME); if (f < 0) continue;
        for (long p = 0; p < m[i].pages; p += 512) readahead(f, (off64_t)(m[i].debut + p) * 4096, (size_t)(m[i].pages - p > 512 ? 512 : m[i].pages - p) * 4096);
        close(f);
    }
    return NULL;
}
static int lire(const char *liste, const char *cle) {
    FILE *f = fopen(liste, "r"); if (!f) return 0;
    char *l = NULL; size_t n = 0; ssize_t k = getline(&l, &n, f);
    if (k <= 0) { fclose(f); return 0; }
    l[strcspn(l, "\n")] = 0; if (strcmp(l, cle)) { fclose(f); return 0; }
    long d, p; int c;
    while ((k = getline(&l, &n, f)) > 0) { l[strcspn(l, "\n")] = 0; if (sscanf(l, "%ld %ld %n", &d, &p, &c) == 2 && l[c] == '/') ajouter(l + c, 0, d, p); }
    fclose(f); if (nb < 100) return 0;
    pthread_t t[8]; for (int i = 0; i < 8; i++) pthread_create(&t[i], NULL, lecteur, NULL);
    for (int i = 0; i < 8; i++) pthread_join(t[i], NULL);
    return 1;
}

/* ---- Apprendre ---- */
static int cmpn(const void *a, const void *b) { return strcmp(*(char *const *)a, *(char *const *)b); }
static int cmpp(const void *a, const void *b) { const Morceau *x = a, *y = b; return x->place < y->place ? -1 : x->place > y->place; }
static unsigned long long place(int f) {
    union { struct fiemap f; char t[sizeof(struct fiemap) + sizeof(struct fiemap_extent)]; } u; memset(&u, 0, sizeof u);
    u.f.fm_length = ~0ULL; u.f.fm_extent_count = 1;
    return ioctl(f, FS_IOC_FIEMAP, &u.f) == 0 && u.f.fm_mapped_extents ? u.f.fm_extents[0].fe_physical : 0;
}
static void examiner(const char *nom) {      // quelles pages de ce fichier ont vraiment servi ?
    int f = open(nom, O_RDONLY | O_CLOEXEC | O_NOFOLLOW | O_NOATIME); struct stat s; if (f < 0) return;
    if (fstat(f, &s) || !S_ISREG(s.st_mode) || !s.st_size) { close(f); return; }
    long pages = (s.st_size + 4095) / 4096; void *a = mmap(NULL, s.st_size, PROT_READ, MAP_SHARED, f, 0); unsigned char *v = malloc(pages);
    if (a != MAP_FAILED && v && !mincore(a, s.st_size, v)) {
        unsigned long long pl = place(f);
        for (long i = 0; i < pages;) {
            if (!(v[i] & 1)) { i++; continue; }
            long d = i, fin = i + 1; for (long j = i + 1; j < pages && j - fin < 32; j++) if (v[j] & 1) fin = j + 1;     // petits trous comblés
            ajouter(nom, pl + (unsigned long long)d * 4096, d, fin - d); i = fin;
        }
    }
    if (a != MAP_FAILED) munmap(a, s.st_size);
    free(v); close(f);
}
static int apprendre(const char *liste, const char *cle, const char *signal) {
    int fa = fanotify_init(FAN_CLASS_NOTIF | FAN_CLOEXEC | FAN_NONBLOCK | FAN_UNLIMITED_QUEUE, O_RDONLY | O_LARGEFILE | O_CLOEXEC | O_NOATIME);
    if (fa < 0 || fanotify_mark(fa, FAN_MARK_ADD | FAN_MARK_MOUNT, FAN_OPEN, AT_FDCWD, "/usr")) { perror("fanotify"); return 1; }
    fanotify_mark(fa, FAN_MARK_ADD | FAN_MARK_MOUNT, FAN_OPEN, AT_FDCWD, "/etc");
    char **noms = NULL; size_t n = 0, c = 0; time_t debut = time(NULL), pret = 0; _Alignas(struct fanotify_event_metadata) char t[65536];
    for (;;) {
        struct pollfd p = { fa, POLLIN, 0 }; poll(&p, 1, 1000);
        ssize_t l = read(fa, t, sizeof t);
        for (struct fanotify_event_metadata *e = (void *)t; l > 0 && FAN_EVENT_OK(e, l); e = FAN_EVENT_NEXT(e, l)) {
            if (e->fd < 0) continue;
            char lien[40], nom[4096]; snprintf(lien, sizeof lien, "/proc/self/fd/%d", e->fd); ssize_t k = readlink(lien, nom, sizeof nom - 1); close(e->fd);
            if (k <= 0 || e->pid == getpid()) continue;
            nom[k] = 0; if ((strncmp(nom, "/usr/", 5) && strncmp(nom, "/etc/", 5)) || strchr(nom, '\n')) continue;
            if (n == c) { c = c ? c * 2 : 16384; noms = realloc(noms, c * sizeof *noms); if (!noms) return 1; }
            noms[n++] = strdup(nom);
            if (n > 400000) { qsort(noms, n, sizeof *noms, cmpn); size_t j = 0; for (size_t i = 0; i < n; i++) if (!j || strcmp(noms[j - 1], noms[i])) noms[j++] = noms[i]; else free(noms[i]); n = j; if (n > 300000) break; }
        }
        glob_t g; if (!pret && !glob(signal, 0, NULL, &g)) { pret = time(NULL); globfree(&g); }
        if (pret && time(NULL) - pret >= 12) break;              // le menu et les panneaux se préparent juste après le bureau
        if (time(NULL) - debut > 420) return 0;                  // personne n'a ouvert de session : on apprendra la prochaine fois
    }
    close(fa); qsort(noms, n, sizeof *noms, cmpn);
    for (size_t i = 0; i < n; i++) if (!i || strcmp(noms[i - 1], noms[i])) examiner(noms[i]);
    qsort(m, nb, sizeof *m, cmpp);
    char tmp[4096]; snprintf(tmp, sizeof tmp, "%s.tmp", liste); FILE *f = fopen(tmp, "w"); if (!f) { perror(tmp); return 1; }
    long total = 0; fprintf(f, "%s\n", cle); for (size_t i = 0; i < nb; i++) { fprintf(f, "%ld %ld %s\n", m[i].debut, m[i].pages, m[i].nom); total += m[i].pages; }
    if (fflush(f) || fsync(fileno(f)) || fclose(f) || rename(tmp, liste)) { perror(liste); return 1; }
    printf("appris : %zu morceaux, %ld Mio\n", nb, total / 256); return 0;
}
int main(int c, char **v) {
    if (c != 5 || strcmp(v[1], "demarrage")) { fprintf(stderr, "prechauffe demarrage LISTE CLE SIGNAL\n"); return 2; }
    struct timespec a, b; clock_gettime(CLOCK_BOOTTIME, &a);
    if (lire(v[2], v[3])) { clock_gettime(CLOCK_BOOTTIME, &b); printf("%zu morceaux demandés de %ld,%ld s à %ld,%ld s\n", nb, (long)a.tv_sec, a.tv_nsec / 100000000, (long)b.tv_sec, b.tv_nsec / 100000000); return 0; }
    return apprendre(v[2], v[3], v[4]);
}
