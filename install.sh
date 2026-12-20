#!/usr/bin/env bash
# Installe ou met à jour le skill dans ~/.claude/skills/ (dépôt privé : gh connecté, ou clé SSH GitHub).
set -euo pipefail

REPO="Starland9/methode-speckit-superpowers"
DEST="${SKILL_DIR:-$HOME/.claude/skills/methode-speckit-superpowers}"

if [ -d "$DEST/.git" ]; then
  git -C "$DEST" pull --ff-only
  echo "Skill mis à jour : $DEST"
  echo
  bash "$DEST/scripts/audit-poste.sh"
  exit 0
fi

if [ -e "$DEST" ]; then
  backup="$DEST.avant-install-$(date +%Y%m%d-%H%M%S)"
  mv "$DEST" "$backup"
  echo "Ancienne copie gardée dans $backup"
fi

mkdir -p "$(dirname "$DEST")"
if command -v gh >/dev/null && gh auth status >/dev/null 2>&1; then
  gh repo clone "$REPO" "$DEST"
else
  git clone "git@github.com:$REPO.git" "$DEST"
fi
echo "Skill installé : $DEST (actif à la prochaine session de Claude Code)"
echo
bash "$DEST/scripts/audit-poste.sh"
