#!/usr/bin/env bash
# Inscrit au registre plusieurs tâches vérifiées par un même passage vert.
# usage : ledger-batch.sh <progress.md> <SHA de départ> "<commande> → <résultat> (même passage que Task N)" <N>...
# À lancer depuis la racine du dépôt. N'écrit rien si un argument manque.
set -euo pipefail
if [ $# -lt 4 ]; then sed -n '2,4p' "$0"; exit 2; fi
ledger=$1; base=$(git rev-parse --short=7 "$2"); res=$3; shift 3
head=$(git rev-parse --short=7 HEAD)
[ -f "$ledger" ] || { echo "registre introuvable : $ledger" >&2; exit 1; }
for n in "$@"; do
  case $n in (*[!0-9]*|'') echo "numéro invalide : $n" >&2; exit 1;; esac
  echo "Task $n: complete (commits $base..$head, tests: $res)" >> "$ledger"
  echo "Task $n inscrite"
done
