#!/usr/bin/env bash
# Lance une commande en gardant toute sa sortie dans un journal, et n'affiche que l'essentiel :
# la fin du journal en cas d'échec, les lignes de résumé des tests en cas de succès.
# usage : run-logged.sh <journal> <commande> [arguments...]
# Code de sortie : celui de la commande.
set -uo pipefail
if [ $# -lt 2 ]; then sed -n '2,5p' "$0"; exit 2; fi
log=$1; shift
mkdir -p "$(dirname "$log")"
"$@" > "$log" 2>&1; rc=$?
if [ $rc -ne 0 ]; then
  echo "ÉCHEC ($rc) : $* — fin de $log :"; tail -40 "$log"
else
  summary=$(grep -aE "passed|failed|[0-9]+ tests?|All tests|No issues found|Tests +[0-9]+|error|warning" "$log" | tail -6)
  echo "OK : $*"; [ -n "$summary" ] && echo "$summary" || tail -3 "$log"
fi
exit $rc
