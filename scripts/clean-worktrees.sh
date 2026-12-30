#!/usr/bin/env bash
# Copies de travail de .claude/worktrees : montre celles qui ne servent plus, retire celles qu'on nomme.
#   clean-worktrees.sh BRANCHE              état de chaque copie par rapport à la branche d'intégration
#   clean-worktrees.sh BRANCHE NOM...       retire ces copies et leur branche, si rien ne peut se perdre
# Une copie n'est retirée que si elle est propre, fusionnée dans BRANCHE et utilisée par aucun processus.
set -euo pipefail

[[ $# -ge 1 && $1 != -* ]] || { sed -n '2,5p' "$0" | cut -c3-; exit 2; }
target=$1; shift
root=$(dirname -- "$(git rev-parse --path-format=absolute --git-common-dir)")
folder=$root/.claude/worktrees
git -C "$root" rev-parse -q --verify "$target^{commit}" >/dev/null || { echo "branche inconnue : $target" >&2; exit 2; }
# Dossiers reconstruits par les outils : seuls fichiers ignorés qu'on accepte de perdre.
rebuilt='(^|/)(target|node_modules|build|dist|\.dart_tool|\.gradle|\.next|\.venv|__pycache__|\.pytest_cache|\.ruff_cache|\.security-reports)/$|\.pyc$'

kept_because() { # copie : écrit pourquoi la garder, rien si elle peut partir
  local copy=$1 link others
  git -C "$copy" rev-parse -q --verify HEAD >/dev/null || { echo "HEAD illisible"; return; }
  [[ $(git -C "$copy" symbolic-ref -q --short HEAD) != "$target" ]] || { echo "c'est la branche d'intégration"; return; }
  [[ -z $(git -C "$copy" status --porcelain) ]] || { echo "travail non commité"; return; }
  git -C "$root" merge-base --is-ancestor "$(git -C "$copy" rev-parse HEAD)" "$target" ||
    { echo "commits absents de $target"; return; }
  others=$(git -C "$copy" status --porcelain --ignored | sed -n 's/^!! //p' | grep -vE "$rebuilt" | head -3 | paste -sd' ' || true)
  [[ -z $others ]] || { echo "fichiers ignorés à regarder : $others"; return; }
  for link in /proc/[0-9]*/cwd; do
    case $(readlink "$link" 2>/dev/null || true) in "$copy" | "$copy"/*) echo "utilisée par le processus ${link//[^0-9]/}"; return ;; esac
  done
}

if (($# == 0)); then
  for copy in "$folder"/*/; do
    copy=${copy%/}; [[ -e $copy/.git ]] || continue
    why=$(kept_because "$copy")
    printf '%-28s %6s  %s\n' "${copy##*/}" "$(du -sh "$copy" 2>/dev/null | cut -f1)" "${why:+à garder, }${why:-peut partir}"
  done
  exit 0
fi

failed=0
for name in "$@"; do
  copy=$folder/$name
  [[ $name != */* && -e $copy/.git ]] || { echo "$name : pas une copie de $folder" >&2; failed=1; continue; }
  why=$(kept_because "$copy")
  [[ -z $why ]] || { echo "$name : gardée, $why" >&2; failed=1; continue; }
  branch=$(git -C "$copy" symbolic-ref -q --short HEAD || true)
  size=$(du -sh "$copy" | cut -f1)
  git -C "$root" worktree remove "$copy"
  [[ -z $branch ]] || git -C "$root" branch -q -D "$branch"
  echo "$name : retirée ($size)${branch:+, branche $branch supprimée}"
done
git -C "$root" worktree prune
exit "$failed"
