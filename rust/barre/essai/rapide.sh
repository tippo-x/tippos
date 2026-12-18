#!/bin/bash
# Essais rapides sans machine virtuelle, dans une session D-Bus jetable : réveils de la pile zbus au repos, et son natif contre un vrai PipeWire.
#   dbus-run-session -- bash rapide.sh <dossier des programmes>
P=$1; export XDG_RUNTIME_DIR=$(mktemp -d); chmod 700 "$XDG_RUNTIME_DIR"; cd "$XDG_RUNTIME_DIR"
compte() { for t in /proc/$1/task/*; do echo "$(cat $t/comm) $(awk '/^voluntary_ctxt_switches/{print $2}' $t/status)"; done; }
reveils() { # pid, secondes
  compte $1 > a.txt; sleep $2; compte $1 > b.txt
  python3 - "$2" <<'PY'
import sys, collections
def lire(f):
    d = collections.Counter()
    for l in open(f): n, v = l.rsplit(" ", 1); d[n] += int(v)
    return d
a, b = lire("a.txt"), lire("b.txt"); s = float(sys.argv[1]); t = sum(b.values()) - sum(a.values())
print(f"   {len(b)} fils ({sum(1 for _ in open('b.txt'))} tâches), {t} réveils en {s:.0f} s, soit {t * 60 / s:.1f} par minute ; par fil :", {k: b[k] - a.get(k, 0) for k in b if b[k] - a.get(k, 0)})
PY
}
echo "── Réveils de zbus au repos (exécuteur tokio, sans async-io ni blocking)"
"$P/dbus_essai" 80 & pid=$!; sleep 8; reveils $pid 60; ls /proc/$pid/task | wc -l; kill $pid
echo "── sni_essai (objets zbus servis, comme la zone) : panique ?"
"$P/sni_essai" 2> sni.err & pid=$!; sleep 8; echo "paniques : $(grep -c panicked sni.err)"; head -3 sni.err; reveils $pid 40; kill $pid
echo "── Son natif contre PipeWire"
pipewire & wireplumber & pipewire-pulse & sleep 5
pactl info | grep -E "Nom du serveur|Server Name|Default Sink|Sink par"
pactl load-module module-null-sink sink_name=essai sink_properties=device.description=Essai && pactl set-default-sink essai; sleep 1
pactl set-sink-volume essai 40%; pactl set-sink-mute essai 0; sleep 1
TIPPOS_JOURNAL=1 "$P/son_essai" ecoute > son.out 2>&1 & pid=$!; sleep 2
pactl set-sink-volume essai 25%; sleep 1; pactl set-sink-mute essai 1; sleep 1; pactl set-sink-mute essai 0; sleep 1
"$P/son_essai" volume +10; sleep 1; "$P/son_essai" muet; sleep 1
echo "pactl : $(pactl get-sink-volume essai | head -1) ; $(pactl get-sink-mute essai)"
"$P/son_essai" muet; sleep 1; "$P/son_essai" volume -5; sleep 1
echo "pactl : $(pactl get-sink-volume essai | head -1) ; $(pactl get-sink-mute essai)"
echo "── Sorties, sortie par défaut et volume absolu (protocole natif, contre pactl)"
pactl load-module module-null-sink sink_name=autre sink_properties=device.description=Autre >/dev/null; sleep 1
echo "pactl : $(pactl list short sinks | awk '{print $2}' | tr '\n' ' ')"
TIPPOS_JOURNAL=1 "$P/son_essai" sorties
"$P/son_essai" sortie autre; sleep 1; echo "pactl, sortie par défaut : $(pactl get-default-sink)"
"$P/son_essai" regler 73; sleep 1; echo "pactl : $(pactl get-sink-volume autre | head -1)"
"$P/son_essai" sortie essai; sleep 1; echo "pactl, sortie par défaut : $(pactl get-default-sink)"
echo "   réveils du suiveur de son au repos :"; reveils $pid 20
kill $pid; echo "── journal du suiveur :"; cat son.out
