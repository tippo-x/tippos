#!/usr/bin/env python3
"""Compare le relevé d'une image à reference.json et prévient si elle est plus lourde ou plus lente.   comparer.py <bilan-releve.md>"""
import json, os, re, statistics, sys

def valeurs(texte):
    """{mesure: médiane} depuis le premier tableau du bilan."""
    v = {}
    for l in texte.splitlines():
        c = [x.strip() for x in l.strip().strip("|").split("|")]
        try: n = [float(x) for x in c[1:]]
        except ValueError: continue
        if n and c[0] not in v: v[c[0]] = statistics.median(n)
    return v

def comparer(texte, reference):
    v, L, alertes = valeurs(texte), ["", "| Mesure | Référence | Cette image | Écart |", "|---|---|---|---|"], []
    for nom, r in reference.items():
        if nom == "_": continue
        if nom not in v: alertes.append(f"{nom} : absente du relevé"); L.append(f"| {nom} | {r['valeur']} | absente | |"); continue
        L.append(f"| {nom} | {r['valeur']} | {v[nom]:g} | {100 * (v[nom] / r['valeur'] - 1):+.0f} % |")
        if v[nom] > r["valeur"] * r["marge"]: alertes.append(f"{nom} : {r['valeur']} → {v[nom]:g}")
    return "\n".join(L) + "\n", alertes

if __name__ == "__main__":
    t, a = comparer(open(sys.argv[1], encoding="utf-8").read(), json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "reference.json"), encoding="utf-8")))
    print(t)
    for x in a: print(f"::warning title=TippOS plus lourd ou plus lent::{x}")
    if f := os.environ.get("GITHUB_STEP_SUMMARY"): open(f, "a", encoding="utf-8").write(t)
