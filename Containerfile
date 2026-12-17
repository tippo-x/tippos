# TippOS : meilleure base pour le jeu et le matériel NVIDIA (décision 003), puis notre couche.
# Cette image contient aussi les pilotes libres AMD et Intel.
ARG BASE=ghcr.io/ublue-os/bazzite-nvidia-open:stable

FROM scratch AS ctx
COPY build_files /
COPY system_files /system_files

# Étape 1 : compiler le verre liquide et l'assistant contre les versions exactes de l'image
FROM ${BASE} AS composants
# (seulement ses propres fichiers : modifier build.sh ne doit pas tout recompiler)
COPY build_files/composants.sh build_files/mesures.py build_files/boutons-fenetre.py build_files/dock.py build_files/attente.py build_files/notifications.py build_files/verre.py build_files/icones-lumiere.py build_files/reglages.py build_files/reglages.sh build_files/verrou.py build_files/verrou.sh build_files/menus.py build_files/panneaux.py build_files/panneaux.sh build_files/dialogues.py build_files/dialogues.sh build_files/vue.* /ctx/
COPY build_files/repos /ctx/repos
COPY build_files/bienvenue /ctx/bienvenue
COPY build_files/applis /ctx/applis
COPY build_files/connexion /ctx/connexion
COPY build_files/reglages /ctx/reglages
RUN bash /ctx/composants.sh

# Étape 2 : l'image TippOS
FROM ${BASE}
ARG NOM=tippos
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=bind,from=composants,source=/out,target=/composants \
    --mount=type=cache,dst=/var/cache \
    --mount=type=cache,dst=/var/log \
    --mount=type=tmpfs,dst=/tmp \
    NOM=${NOM} bash /ctx/build.sh
RUN bootc container lint
