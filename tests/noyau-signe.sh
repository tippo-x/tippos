#!/bin/bash
# Pose le noyau signé par Fedora sur une image déjà fabriquée, sous le même nom.   noyau-signe.sh <image> <image akmods de Universal Blue>
set -euxo pipefail
podman pull -q "$2"; podman build --pull=never --build-arg "IMAGE=$1" --build-arg "NOYAU=$2" --tag "$1" --file Containerfile.secureboot .
