#!/bin/bash
# Découpage par chunkah : taille, partage entre variantes, partage entre deux versions
set -uxo pipefail; S=$(realpath $1); R=ghcr.io/tippo-x; mkdir -p /var/tmp/o
podman pull -q quay.io/coreos/chunkah:latest; podman run --rm quay.io/coreos/chunkah:latest build --help > $S/aide.txt 2>&1
for i in tippos-amd:20261216-2564dd3 tippos-amd:20261216-bd89fff tippos-amd:20261216-795825a tippos:20261216-2564dd3; do
  podman pull -q $R/$i; podman inspect $R/$i > /tmp/c.json; n=${i/:/-}; mkdir -p /var/tmp/o/$n; t=$SECONDS
  podman run --rm --mount=type=image,src=$R/$i,target=/chunkah -v /tmp/c.json:/chunkah-config.json:ro -v /var/tmp/o/$n:/run/out quay.io/coreos/chunkah:latest build --compressed --max-layers ${C:-200} --prune /sysroot/ --label ostree.commit- --label ostree.final-diffid- --config /chunkah-config.json --output oci:/run/out/c > $S/$n.log 2>&1; tail -3 $S/$n.log
  echo "$n : $((SECONDS-t)) s" | tee -a $S/resultat.txt; podman rmi -f $R/$i >/dev/null; df -h /var/tmp | tail -1
done
python3 - <<'P' | tee -a $S/resultat.txt
import json,glob,os
D={}
for d in sorted(glob.glob("/var/tmp/o/*")):
    b=lambda x:json.load(open(f"{d}/c/blobs/sha256/{x[7:]}")); m=b(json.load(open(d+"/c/index.json"))["manifests"][0]["digest"])
    while "manifests" in m: m=b(m["manifests"][0]["digest"])
    D[os.path.basename(d)]={l["digest"]:(l["size"],(l.get("annotations") or {}).get("org.chunkah.component","")[:80]) for l in m["layers"]}; print(os.path.basename(d),len(m["layers"]),sum(l["size"] for l in m["layers"])/1e9,{l["mediaType"] for l in m["layers"]})
def maj(a,b): n=[v for k,v in D[b].items() if k not in D[a]]; print(a,"->",b,len(n),"couches",sum(v[0] for v in n)/1e6,"Mo",sorted(n,reverse=True)[:12])
maj("tippos-amd-20261216-795825a","tippos-amd-20261216-bd89fff"); maj("tippos-amd-20261216-bd89fff","tippos-amd-20261216-2564dd3"); maj("tippos-amd-20261216-2564dd3","tippos-20261216-2564dd3")
P
chmod -R a+r $S
