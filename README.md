# Méthode Spec Kit + Superpowers

Skill Claude Code : Spec Kit écrit le quoi (constitution, spec, plan, tâches), Superpowers exécute le
comment (tests d'abord, sous-agents, vérification), le pont `speckit-superpowers-bridge` relie les deux.
Le point d'entrée est `SKILL.md`, les détails sont dans `references/`.

## Installer sur un poste

Il faut Claude Code et un accès au dépôt privé (`gh auth login`, ou une clé SSH GitHub).

```bash
bash <(gh api repos/Starland9/methode-speckit-superpowers/contents/install.sh -H "Accept: application/vnd.github.raw")
```

Sans `gh` :

```bash
git clone git@github.com:Starland9/methode-speckit-superpowers.git ~/.claude/skills/methode-speckit-superpowers
```

Le skill est pris en compte à la session suivante de Claude Code. Pour le mettre à jour, relancer la même
commande, ou `git -C ~/.claude/skills/methode-speckit-superpowers pull`.

## Audit du poste

Le script d'installation finit par `scripts/audit-poste.sh` (Linux et macOS). Il mesure les cœurs, la
mémoire, le swap, le disque et l'accélération des émulateurs, puis donne les limites à tenir sur ce poste :
lots en parallèle, processus de test, mémoire de Gradle, émulateurs. Le skill le relance au démarrage d'un
projet, avant l'exécution des tâches et après un plantage, donc un poste modeste travaille moins vite sans
planter.

## Dans un projet

Spec Kit, le plugin Superpowers et l'extension du pont s'installent par projet : il suffit de demander à
Claude de démarrer un projet avec la méthode. Il propose l'installation (`references/demarrage-projet.md`)
et la fait après accord.
