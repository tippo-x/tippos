#!/bin/bash
# Fabrique les trois images allégées à partir de « essai », les compare, et les met dans une seule clé
set -euxo pipefail; S=$(realpath $1); O=/var/tmp/oci; mkdir -p $O $S; J="just"
for n in tippos-amd tippos tippos-nvidia-ancien; do
  podman build --pull=newer --build-arg BASE=ghcr.io/tippo-x/$n:essai --build-arg NOM=$n -t localhost/$n:latest -f tmp/Containerfile . 2>&1 | tee $S/fabrication-$n.txt | grep -E "retiré|warning|error|initramfs|Checks|lint" | cut -c1-250
  if [ $n = tippos-amd ]; then touch build_files/*.sh; podman build --no-cache --build-arg BASE=ghcr.io/tippo-x/$n:essai --build-arg NOM=$n -t localhost/bis -f tmp/Containerfile . 2>&1 | grep -E "^[0-9a-f]{64}  /usr/lib/modules" | sed 's/^/deuxième fabrication : /' | tee -a $S/fabrication-$n.txt; podman rmi -f localhost/bis; fi
  podman run --rm localhost/$n:latest bash -c 'du -xsm /usr; rpm -qa | wc -l; ls -l /usr/lib/modules/*/initramfs.img; rpm -qa --qf "%{SIZE} %{NAME}\n" | sort -rn | head -40' > $S/contenu-$n.txt
  just rechunk $n latest > $S/chunkah-$n.txt 2>&1 || { tail -20 $S/chunkah-$n.txt; exit 1; }
  skopeo copy -q --dest-compress-format zstd --dest-compress-level 10 containers-storage:localhost/$n:latest oci:$O:$n
  [ $n = tippos-amd ] && { skopeo copy -q --dest-compress-format zstd --dest-compress-level 10 containers-storage:localhost/$n:latest oci:/var/tmp/bis:$n; diff <(ls $O/blobs/sha256) <(ls /var/tmp/bis/blobs/sha256) && echo "compression : identique à chaque fois" | tee -a $S/tailles.txt; rm -rf /var/tmp/bis; }
  podman rmi -af >/dev/null; df -h /var/tmp | tail -1
done
python3 - $O <<'P' | tee -a $S/tailles.txt
import json,sys
o=sys.argv[1]; b=lambda d: json.load(open(f"{o}/blobs/{d.replace(':','/')}")); D={}
for m in json.load(open(o+"/index.json"))["manifests"]:
    n=m["annotations"]["org.opencontainers.image.ref.name"]; x=b(m["digest"]); D[n]={l["digest"]:l["size"] for l in x["layers"]}; print(n,len(x["layers"]),round(sum(D[n].values())/1e9,3),"Go",{l["mediaType"].split("+")[-1] for l in x["layers"]}, {k:v for k,v in (b(x["config"]["digest"])["config"].get("Labels") or {}).items() if "bootc" in k or "ostree" in k or k.endswith("image.version")})
u=lambda *n: round(sum({k:v for x in n for k,v in D[x].items()}.values())/1e9,3)
print("amd + nvidia",u("tippos-amd","tippos"),"; les trois",u(*D))
P
for v in "tippos-amd" "tippos-amd tippos tippos-nvidia-ancien"; do
  d=$S/iso-$(echo $v | wc -w); mkdir -p $d; mkdir -p /var/tmp/iso; cp -r iso/. /var/tmp/iso/; sed -i 's#--policy politique.json#--insecure-policy#; s#"docker://ghcr.io/tippo-x/$i:$E"#"oci:/oci:$i"#' /var/tmp/iso/fabriquer.sh; grep -c "oci:/oci" /var/tmp/iso/fabriquer.sh
  podman run --rm --privileged -e SYSTEMES="$v" -v $O:/oci:ro -v $PWD/cosign.pub:/cosign.pub:ro -v /var/tmp/iso:/iso:ro -v $PWD/system_files/usr/share/fonts:/polices:ro -v $d:/sortie registry.fedoraproject.org/fedora:45 bash /iso/fabriquer.sh 45 /sortie tippos.essai > $S/iso.txt 2>&1 || { tail -30 $S/iso.txt; exit 1; }
  echo "clé complète ($v) : $(stat -c %s $d/TippOS-complet.iso) octets" | tee -a $S/tailles.txt; podman rmi -af >/dev/null
done
mkdir -p cle; mv $S/iso-3/TippOS-complet.iso cle/TippOS-installation.iso; rm -rf $S/iso-1 $S/iso-3; chmod -R a+rX $S cle
