#!/usr/bin/env bash
# Coche des tâches dans tasks.md et commite tasks.md seul.
# usage : tick.sh <specs/NNN-feature/tasks.md> T011 T012 ...
# Variable facultative TRAILER : ligne d'attribution ajoutée au message (ex. « Co-Authored-By: … »).
# À lancer depuis la racine du dépôt. Échoue sans rien écrire si un identifiant est absent.
set -euo pipefail
if [ $# -lt 2 ]; then sed -n '2,5p' "$0"; exit 2; fi
tasks=$1; shift
feature=$(basename "$(dirname "$tasks")"); num=${feature%%-*}
python3 - "$tasks" "$@" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1]); s = p.read_text()
for t in sys.argv[2:]:
    if f"- [ ] {t} " not in s and f"- [x] {t} " not in s:
        sys.exit(f"tâche absente de {p} : {t}")
for t in sys.argv[2:]:
    s = s.replace(f"- [ ] {t} ", f"- [x] {t} ", 1)
p.write_text(s)
PY
msg="chore($num): cocher $*"
[ -n "${TRAILER:-}" ] && msg="$msg

$TRAILER"
git commit -q -m "$msg" -- "$tasks"
git log --oneline -1
