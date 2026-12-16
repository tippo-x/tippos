/* PIN TippOS pour PAM. Ce module ne décide de rien : il transmet ce qui a été tapé au service « tippos-pin » (root), par une socket locale.
   - Écran de connexion (root) : si c'est le bon PIN, le service rend le vrai mot de passe ; on le pose comme s'il avait été tapé et pam_unix
     le vérifie normalement. Le portefeuille KDE s'ouvre donc aussi. Retour : PAM_IGNORE.
   - Écran de verrouillage (utilisateur) : le service répond seulement oui ou non, jamais le mot de passe. Oui : PAM_SUCCESS.
   Au moindre problème : PAM_IGNORE, le mot de passe habituel reste demandé.   Option « auto » : connexion automatique, sans rien taper. */
#define PAM_SM_AUTH
#include <security/pam_modules.h>
#include <security/pam_ext.h>
#include <sys/socket.h>
#include <sys/time.h>
#include <sys/un.h>
#include <string.h>
#include <unistd.h>

static int demander(const char *mode, const char *qui, const char *pin, char *rep, size_t taille) {
    struct sockaddr_un a = { .sun_family = AF_UNIX, .sun_path = "/run/tippos-pin.sock" };
    struct timeval t = { .tv_sec = 8 };
    char q[1024]; size_t n = 0; ssize_t r;
    size_t lm = strlen(mode) + 1, lq = strlen(qui) + 1, lp = strlen(pin) + 1;
    if (lm + lq + lp > sizeof q) return -1;
    memcpy(q, mode, lm); memcpy(q + lm, qui, lq); memcpy(q + lm + lq, pin, lp);
    int s = socket(AF_UNIX, SOCK_STREAM | SOCK_CLOEXEC, 0);
    if (s < 0) return -1;
    setsockopt(s, SOL_SOCKET, SO_RCVTIMEO, &t, sizeof t); setsockopt(s, SOL_SOCKET, SO_SNDTIMEO, &t, sizeof t);
    int ok = connect(s, (struct sockaddr *)&a, sizeof a) == 0 && send(s, q, lm + lq + lp, MSG_NOSIGNAL) == (ssize_t)(lm + lq + lp);
    explicit_bzero(q, sizeof q);
    if (ok) { shutdown(s, SHUT_WR); while (n < taille - 1 && (r = recv(s, rep + n, taille - 1 - n, 0)) > 0) n += r; }
    close(s); rep[n] = 0;
    return ok && n > 0 ? 0 : -1;
}

int pam_sm_authenticate(pam_handle_t *h, int flags, int argc, const char **argv) {
    const char *qui = NULL, *tape = NULL; char rep[512] = ""; int resultat = PAM_IGNORE, automatique = argc > 0 && !strcmp(argv[0], "auto");
    (void)flags;
    if (pam_get_user(h, &qui, NULL) != PAM_SUCCESS || !qui || !*qui) return PAM_IGNORE;
    if (!automatique && (pam_get_authtok(h, PAM_AUTHTOK, &tape, NULL) != PAM_SUCCESS || !tape)) return PAM_IGNORE;
    if (!automatique && !*tape) return PAM_AUTHINFO_UNAVAIL;      /* Entrée sans rien taper : laisser sa chance au visage ou à l'empreinte */
    if (demander(automatique ? "auto" : "pin", qui, automatique ? "" : tape, rep, sizeof rep) == 0) {
        if (rep[0] == 'M' && geteuid() == 0) pam_set_item(h, PAM_AUTHTOK, rep + 1);      /* M + mot de passe */
        else if (rep[0] == 'O' && !automatique) resultat = PAM_SUCCESS;                  /* O : PIN juste */
    }
    explicit_bzero(rep, sizeof rep);
    return resultat;
}
/* PAM rejoue ici le même chemin que pour l'authentification et garde cette réponse : PAM_IGNORE ferait échouer toute la connexion, mot de passe compris. */
int pam_sm_setcred(pam_handle_t *h, int flags, int argc, const char **argv) { (void)h; (void)flags; (void)argc; (void)argv; return PAM_SUCCESS; }
