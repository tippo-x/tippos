#!/usr/bin/env python3
"""La comparaison de poids : une image plus lourde, plus lente ou sans relevé est signalée ; une plus légère passe."""
import json, os, sys
R = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, f"{R}/poids")
from comparer import comparer, valeurs
ref = {"_": "note", "Mémoire utilisée (Mo)": {"valeur": 1000, "marge": 1.03}, "→ écran d'attente parti": {"valeur": 10, "marge": 1.15}}
def t(m, e): return "| Quoi | n° 1 | n° 2 | n° 3 |\n|---|---|---|---|\n| Mémoire utilisée (Mo) | " + " | ".join(map(str, m)) + " |\n| → écran d'attente parti | " + " | ".join(map(str, e)) + " |\n\n| Programme | Nombre | Mémoire (Mo) |\n|---|---|---|\n| kwin | 1 | 200 |\n"
assert valeurs(t([1, 5, 3], [2, 2, 9]))["Mémoire utilisée (Mo)"] == 3
assert comparer(t([900, 910, 5000], [8, 8, 8]), ref)[1] == [], "plus légère"
assert comparer(t([1020, 1020, 1020], [11, 11, 11]), ref)[1] == [], "dans la marge"
assert len(comparer(t([1100, 1100, 900], [8, 8, 8]), ref)[1]) == 1 and len(comparer(t([900] * 3, [12] * 3), ref)[1]) == 1
assert len(comparer("rien", ref)[1]) == 2, "relevé absent"
v = json.load(open(f"{R}/poids/reference.json", encoding="utf-8")); s = open(f"{R}/poids/mesure.py", encoding="utf-8").read()
for n in v: assert n == "_" or f'"{n}"' in s, f"{n} : nom inconnu de mesure.py"
print("poids : tout est bon")
