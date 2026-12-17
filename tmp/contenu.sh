#!/bin/bash
# Ce qui pèse dans l'image
set -uxo pipefail; S=$(realpath $1); I=ghcr.io/tippo-x/tippos-amd:essai
podman pull -q $I; cat > /tmp/dedans.sh <<'D'
S=/sortie
rpm -qa --qf '%{SIZE}\t%{NAME}\t%{ARCH}\t%{SUMMARY}\n' | sort -rn > $S/paquets.tsv
for d in / /usr /usr/lib /usr/lib64 /usr/share /usr/lib/firmware /usr/lib/modules /usr/lib/modules/* /usr/libexec /usr/bin /opt /usr/lib/opt /etc /var; do echo "== $d"; du -xk --max-depth=1 $d 2>/dev/null | sort -rn | head -45; done > $S/dossiers.txt
rpm -qal | sort -u > /tmp/connus; find / -xdev -type f \( -path /proc -o -path /sys -o -path /sortie \) -prune -o -xdev -type f -printf '%p\t%s\n' 2>/dev/null | sort > /tmp/tous
awk -F'\t' 'NR==FNR{k[$1]=1;next} {p=$1; q=p; if(p~/^\/usr\/(lib|lib64|bin|sbin)\//){q=substr(p,5)} r=p; sub(/^\/usr\/bin\//,"/usr/sbin/",r); if(!(p in k)&&!(q in k)&&!(r in k)) print $2"\t"p}' /tmp/connus /tmp/tous | sort -rn > $S/hors-paquets.tsv
awk -F'\t' '$2>4096{print $1}' /tmp/tous | tr '\n' '\0' | xargs -0 -P4 -n200 sha256sum 2>/dev/null | sort > /tmp/h
awk 'NR==FNR{split($0,a,"\t");t[a[1]]=a[2];next}{h=$1;f=substr($0,67);n[h]++;s[h]=t[f];l[h]=l[h]" "f}END{for(h in n)if(n[h]>1)print (n[h]-1)*s[h]"\t"n[h]"\t"substr(l[h],1,300)}' /tmp/tous /tmp/h | sort -rn > $S/doubles.tsv
du -sk /usr/share/locale /usr/lib/locale /usr/share/doc /usr/share/man /usr/share/info /usr/share/licenses /usr/share/fonts/* /usr/share/wallpapers /usr/share/icons/* /usr/share/help /usr/share/gtk-doc /usr/src /usr/lib/python3*/site-packages/* /usr/lib64/python3*/site-packages/* /usr/lib/sysimage/* 2>/dev/null | sort -rn | head -150 > $S/themes.txt
find /usr/lib/modules /usr/lib/firmware -name '*' -type f -size +3M -printf '%s\t%p\n' | sort -rn | head -80 > $S/micrologiciels.txt
bootc --version; ostree --version | head -2; skopeo --version; rpm-ostree compose build-chunked-oci --help; ostree container image deploy --help; bootc switch --help
lsinitrd /usr/lib/modules/*/initramfs.img 2>/dev/null | awk '$1~/^-/{print $5"\t"$NF}' | sort -rn | head -80 > $S/initramfs.txt; lsinitrd -m /usr/lib/modules/*/initramfs.img | head -80 >> $S/initramfs.txt
# retraits possibles : qui dépend de quoi
for p in $(head -260 $S/paquets.tsv | cut -f2 | sort -u); do echo "$p <- $(rpm -q --whatrequires --qf '%{NAME} ' $p 2>/dev/null | tr '\n' ' ' | cut -c1-160)"; done > $S/dependants.txt
D
podman run --rm -v /tmp/dedans.sh:/d.sh:ro -v $S:/sortie $I bash /d.sh > $S/journal.txt 2>&1; tail -5 $S/journal.txt; chmod -R a+r $S
