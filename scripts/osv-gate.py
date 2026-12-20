#!/usr/bin/env python3
"""Tri des vulnérabilités trouvées par osv-scanner : rouge sur grave, rapport pour le reste.

osv-scanner n'a pas de seuil de gravité natif (seule `fix` a `--min-severity`). Ce script lit sa
sortie JSON (`osv-scanner scan source -r --format=json …`) et :
  - échoue (code 1) si un groupe de vulnérabilités est grave (HIGH ou CRITICAL) ou de gravité
    inconnue : une faille sans gravité publiée n'est pas présumée bénigne ;
  - liste sans échouer les groupes de gravité faible ou moyenne.
Les exceptions acceptées se déclarent dans `osv-scanner.toml` (`[[IgnoredVulns]]` avec `id`,
`reason` et `effectiveUntil`) : osv-scanner les retire de sa sortie jusqu'à la date.

Gravité d'un groupe (ids alias l'un de l'autre) = la plus haute de ses enregistrements :
  1. `database_specific.severity` (étiquette GHSA : LOW, MODERATE, HIGH, CRITICAL) ;
  2. sinon un score numérique dans `severity[].score`, ou un vecteur CVSS 3.x dont le score de
     base est calculé ici (spécification CVSS 3.1) ; un vecteur CVSS 4.0 seul reste « inconnu ».

Usage : osv-gate.py <osv.json>   (fichier vide ou sans résultat : rien à signaler)
"""
import json
import math
import sys

RANK = {"LOW": 1, "MODERATE": 2, "MEDIUM": 2, "HIGH": 3, "CRITICAL": 4}
NAME = {0: "INCONNUE", 1: "LOW", 2: "MODERATE", 3: "HIGH", 4: "CRITICAL"}

W = {
    "AV": {"N": 0.85, "A": 0.62, "L": 0.55, "P": 0.2},
    "AC": {"L": 0.77, "H": 0.44},
    "UI": {"N": 0.85, "R": 0.62},
    "CIA": {"H": 0.56, "L": 0.22, "N": 0.0},
}


def _roundup(x: float) -> float:
    i = round(x * 100000)
    return i / 100000.0 if i % 10000 == 0 else (math.floor(i / 10000) + 1) / 10.0


def cvss3_base(vector: str) -> float | None:
    if not vector.startswith("CVSS:3."):
        return None
    try:
        m = dict(part.split(":", 1) for part in vector.split("/")[1:])
        changed = m["S"] == "C"
        pr = {"N": 0.85, "L": 0.68 if changed else 0.62, "H": 0.5 if changed else 0.27}[m["PR"]]
        iss = 1 - (1 - W["CIA"][m["C"]]) * (1 - W["CIA"][m["I"]]) * (1 - W["CIA"][m["A"]])
        impact = 7.52 * (iss - 0.029) - 3.25 * (iss - 0.02) ** 15 if changed else 6.42 * iss
        expl = 8.22 * W["AV"][m["AV"]] * W["AC"][m["AC"]] * pr * W["UI"][m["UI"]]
    except (KeyError, ValueError):
        return None
    if impact <= 0:
        return 0.0
    return _roundup(min((1.08 if changed else 1) * (impact + expl), 10))


def score_rank(score: float) -> int:
    return 4 if score >= 9 else 3 if score >= 7 else 2 if score >= 4 else 1 if score > 0 else 1


def vuln_rank(v: dict) -> int:
    label = str((v.get("database_specific") or {}).get("severity", "")).upper()
    if label in RANK:
        return RANK[label]
    best = 0
    for s in v.get("severity") or []:
        raw = str(s.get("score", ""))
        try:
            best = max(best, score_rank(float(raw)))
            continue
        except ValueError:
            pass
        base = cvss3_base(raw)
        if base is not None:
            best = max(best, score_rank(base))
    return best


def main() -> int:
    if len(sys.argv) != 2:
        print(__doc__)
        return 2
    text = open(sys.argv[1], encoding="utf-8").read().strip()
    data = json.loads(text) if text else {}
    blocking, report = [], []
    for res in data.get("results") or []:
        path = (res.get("source") or {}).get("path", "?")
        for pkg in res.get("packages") or []:
            p = pkg.get("package") or {}
            label = f"{p.get('ecosystem', '?')}/{p.get('name', '?')}@{p.get('version', '?')} ({path})"
            by_id = {v.get("id"): v for v in pkg.get("vulnerabilities") or []}
            groups = pkg.get("groups") or [{"ids": [i]} for i in by_id]
            for g in groups:
                ids = [i for i in g.get("ids", []) if i]
                rank = max((vuln_rank(by_id[i]) for i in ids if i in by_id), default=0)
                line = f"{NAME[rank]:9} {label} : {', '.join(ids)}"
                (blocking if rank == 0 or rank >= 3 else report).append(line)
    for line in report:
        print(f"rapport   {line}")
    for line in blocking:
        print(f"BLOQUANT  {line}")
    if blocking:
        sys.stdout.flush()
        print(
            f"\n{len(blocking)} groupe(s) grave(s) ou de gravité inconnue. Mets à jour la dépendance, ou "
            "déclare une exception datée dans osv-scanner.toml ([[IgnoredVulns]] id, reason, effectiveUntil).",
            file=sys.stderr,
        )
        return 1
    print(f"osv-gate : aucun blocage ({len(report)} à surveiller).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
