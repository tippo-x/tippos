#!/bin/bash
set -uxo pipefail; S=$(realpath $1); I=ghcr.io/tippo-x/tippos-amd:essai
podman pull -q $I; skopeo --version; nproc
for r in gzip: zstd:3 zstd:10 zstd:19 zstd:chunked; do
  f=${r%%:*}; n=${r##*:}; a="--dest-compress-format $f"; [ "$n" ] && a="$a --dest-compress-level $n"; [ "$n" = chunked ] && a="--dest-compress-format zstd:chunked --dest-compress-level 19"
  d=/var/tmp/c-$f-$n; t=$SECONDS; skopeo copy -q --dest-compress $a containers-storage:$I dir:$d 2>&1 | tail -3
  python3 - "$d" "$r" $((SECONDS-t)) <<'P' | tee -a $S/compression.txt
import json,sys; m=json.load(open(sys.argv[1]+"/manifest.json")); print(sys.argv[2], "Go", round(sum(l["size"] for l in m["layers"])/1e9,3), {l["mediaType"].split(".")[-1] for l in m["layers"]}, "compression", sys.argv[3], "s")
P
  t=$(date +%s.%N); for x in $(python3 -c 'import json,sys; [print(l["digest"][7:]) for l in json.load(open(sys.argv[1]+"/manifest.json"))["layers"]]' $d); do case $f in gzip) zcat < $d/$x;; *) zstdcat < $d/$x;; esac; done | wc -c | tee -a $S/compression.txt
  echo "$r décompression, un coeur : $(echo "$(date +%s.%N) - $t" | bc) s" | tee -a $S/compression.txt; rm -rf $d
done
