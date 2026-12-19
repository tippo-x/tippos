#!/usr/bin/bash
# Compile le service d'énergie (rust/energie), versions figées par Cargo.lock.   energie.sh <source> <dossier de sortie>
# À lancer dans une étape à part : ni Rust ni ses outils n'entrent dans l'image.
set -euo pipefail
command -v cargo >/dev/null && command -v gcc >/dev/null || dnf -yq install cargo gcc
export CARGO_TARGET_DIR="${CARGO_TARGET_DIR:-/tmp/energie}" CARGO_HOME="${CARGO_HOME:-/tmp/cargo}"
cargo test --locked --quiet --manifest-path "$1/Cargo.toml"; cargo build --locked --release --manifest-path "$1/Cargo.toml"
install -Dm755 "$CARGO_TARGET_DIR/release/tippos-energie" "$2/usr/libexec/tippos/energie"
install -Dm644 "$1/tippos-energie.service" "$2/usr/lib/systemd/system/tippos-energie.service"
