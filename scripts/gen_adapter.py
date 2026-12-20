#!/usr/bin/env python3
"""Génère l'adaptateur jetable que Superpowers lit (`### Task N`) depuis le tasks.md de Spec Kit.

Une section `### Task N: T0NN` par tâche NON cochée ; N vient de l'identifiant, donc reste stable
quand on régénère après une reprise. Les chemins de fichiers cités dans une tâche sont extraits
(premier segment = dossier ou fichier existant à la racine du dépôt).

Usage :
  gen_adapter.py --repo . --feature specs/003-ma-feature --out /chemin/hors/depot/adapter.md \
                 [--constraints contraintes.md] [--title "Projet feature 003"]

--constraints : fichier Markdown (une ligne `- …` par contrainte) recopié dans « Global Constraints ».
Sans lui, les contraintes par défaut de la méthode sont écrites.
"""
import argparse
import pathlib
import re
import sys

DEFAULT_CONSTRAINTS = [
    "- La constitution (`.specify/memory/constitution.md`) et `CLAUDE.md` priment ; principes non négociables respectés.",
    "- Tests d'abord : test vu en échec pour la bonne raison, puis code minimal, puis nettoyage.",
    "- Fin de tâche selon l'en-tête de tasks.md (« Fin de tâche ») ; sortie de la vérification jointe.",
    "- Un choix qui change un contrat met à jour `contracts/` (et le schéma généré) dans la même tâche.",
    "- Branche de la feature seulement ; aucun push, aucune fusion, aucune action de production.",
    "- Jamais de secret dans le dépôt ; `docs/ideas/` jamais ajouté à git.",
    "- Tâches **Porteur** / **Accord du porteur** : ne pas les faire, s'arrêter et demander.",
    "- Interdits : `speckit.implement`, `superpowers:brainstorming`, `superpowers:writing-plans`.",
]


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--repo", default=".", help="racine du dépôt (défaut : .)")
    ap.add_argument("--feature", required=True, help="dossier de la feature, ex. specs/003-ma-feature")
    ap.add_argument("--out", required=True, help="fichier de sortie, hors du dépôt")
    ap.add_argument("--constraints", help="fichier de contraintes globales (lignes `- …`)")
    ap.add_argument("--title", help="titre de l'adaptateur (défaut : nom du dépôt + feature)")
    a = ap.parse_args()

    root = pathlib.Path(a.repo).resolve()
    feature = pathlib.Path(a.feature)
    tasks_path = root / feature / "tasks.md"
    if not tasks_path.is_file():
        print(f"tasks.md introuvable : {tasks_path}", file=sys.stderr)
        return 1
    out_path = pathlib.Path(a.out).resolve()
    if root in out_path.parents:
        print("L'adaptateur est jetable : écris-le hors du dépôt (scratchpad).", file=sys.stderr)
        return 1

    title = a.title or f"{root.name} feature {feature.name}"
    constraints = (
        pathlib.Path(a.constraints).read_text().strip().splitlines() if a.constraints else DEFAULT_CONSTRAINTS
    )
    top_level = {p.name for p in root.iterdir() if not p.name.startswith(".git")}
    path_re = re.compile(r"(?<![\w/])([\w.\-]+(?:/[\w\-.\[\]{}<>*]+)+|Makefile|\.gitignore)")

    out = [
        f"# Superpowers adapter — {title} (DISPOSABLE, derived from tasks.md)\n",
        "Source of truth (read before every task): `.specify/memory/constitution.md`, "
        f"`{feature}/spec.md`, `plan.md`, `tasks.md`, `research.md`, `data-model.md`, `contracts/`, "
        f"`quickstart.md`. Repo root: {root}.\n",
        "## Global Constraints\n",
        *constraints,
        "",
    ]
    phase = sub = ""
    n = 0
    for line in tasks_path.read_text().splitlines():
        if line.startswith("## Phase"):
            phase, sub = line[3:].strip(), ""
        elif line.startswith("### ") and phase:
            sub = line[4:].strip()
        elif line.startswith("## "):
            phase = ""
        m = re.match(r"^- \[ \] (T(\d{3,4}))\b", line)
        if not m:
            continue
        tid, num = m.group(1), int(m.group(2))
        out += [f"### Task {num}: {tid}\n", f"Phase: {phase}" + (f" — {sub}" if sub else "") + "\n", line + "\n"]
        paths = sorted(
            {p.rstrip(".,;:)") for p in path_re.findall(line) if p.split("/")[0] in top_level or p in top_level}
        )
        if paths:
            out.append("Files: " + ", ".join(f"`{p}`" for p in paths) + "\n")
        n += 1

    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text("\n".join(out) + "\n")
    print(f"{n} tâches -> {out_path}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
