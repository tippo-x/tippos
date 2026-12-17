#!/bin/bash
# Combinaison retenue : allègement + découpage rpm-ostree + zstd
set -euxo pipefail; n=$1; S=$PWD/sortie; O=/var/tmp/oci; mkdir -p $O $S cle
podman build --pull=newer --build-arg BASE=ghcr.io/tippo-x/$n:essai --build-arg NOM=$n -t localhost/$n:latest -f tmp/Containerfile . 2>&1 | grep -E "retiré|warning|rror|Checks" | cut -c1-250
just ostree-rechunk $n latest > $S/rechunk.txt 2>&1 || { tail -20 $S/rechunk.txt; exit 1; }
skopeo copy -q --dest-compress-format zstd --dest-compress-level 10 containers-storage:localhost/$n:latest oci:$O:$n; cat $O/index.json; podman rmi -af >/dev/null
m=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["manifests"][0]["digest"][7:])' $O/index.json); cp $O/blobs/sha256/$m $S/manifeste.json; c=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["config"]["digest"][7:])' $S/manifeste.json); cp $O/blobs/sha256/$c $S/config.json
python3 -c 'import json; l=json.load(open("sortie/manifeste.json"))["layers"]; print("TAILLE", len(l), sum(x["size"] for x in l)/1e9)' | tee $S/taille.txt
[ $n = tippos-amd ] || exit 0
cp -r iso /var/tmp/iso; sed -i 's#--policy politique.json#--insecure-policy#; s#"docker://ghcr.io/tippo-x/$i:$E"#"oci:/oci:$i"#' /var/tmp/iso/fabriquer.sh
podman run --rm --privileged -e SYSTEMES=$n -v $O:/oci:ro -v $PWD/cosign.pub:/cosign.pub:ro -v /var/tmp/iso:/iso:ro -v $PWD/system_files/usr/share/fonts:/polices:ro -v $PWD/cle:/sortie registry.fedoraproject.org/fedora:45 bash /iso/fabriquer.sh 45 /sortie tippos.essai > $S/iso.txt 2>&1 || { tail -30 $S/iso.txt; exit 1; }
stat -c 'ISO %s octets' cle/TippOS-complet.iso | tee -a $S/taille.txt; chmod -R a+rX cle $S
