# Chercher, vérifier et installer des skills

Au début d'une feature, ou quand un domaine nouveau arrive (sécurité, animations, paiement…), cherche
s'il existe de bons skills ou plugins pour ce travail. Un skill tiers est du texte qui pilote l'agent,
et un plugin peut porter des hooks et des scripts qui s'exécutent : on vérifie avant d'installer.

## 1. Recherche (sous-agents Haiku, en parallèle)

Un agent par domaine, `model: "haiku"`, consigne : recherche web seulement, rien installer, rien écrire.
Donne-lui la stack exacte, ce qui est déjà installé (`claude plugin list`, `ls ~/.claude/skills`), et
demande pour chaque candidat : nom exact, dépôt, commande d'installation, apport concret, signaux de
confiance (éditeur, étoiles, dernier commit), risques (scripts, hooks, réseau, envoi de code à un
service), puis un classement « à installer / facultatif / à éviter » avec sources.

Sources qui ont donné de bons résultats : `anthropics/claude-plugins-official`, `anthropics/skills`,
`vercel-labs/agent-skills`, `flutter/agent-plugins`, `trailofbits/skills`, les éditeurs de la bibliothèque
concernée (ex. Very Good Ventures pour Bloc), skills.sh, les listes « awesome-claude-code ».

## 2. Vérification (toi, pas l'agent)

Les rapports d'agents web se trompent : un skill « de cache Flutter » annoncé n'existait pas, des
commandes d'installation divergeaient d'une source à l'autre. Avant de recommander :

- `gh api repos/<dépôt>` : étoiles, dernier push, licence, archivé ou non ;
- `gh api "repos/<dépôt>/git/trees/main?recursive=1"` : liste réelle des fichiers ; cherche
  `hooks/`, `hooks.json`, `.mcp.json`, scripts `.sh`, `.py`, `.js` ;
- lis le README du plugin (section hooks) et le `SKILL.md` ;
- compare au déjà-installé : un dépôt peut n'être qu'un autre nom d'un plugin présent.

**Refuse un hook qui casse la méthode.** Exemple vécu : un plugin Flutter réputé avait un hook qui
bloque toute modification tant que `dart analyze` échoue (or un test écrit avant son code ne compile
pas : le test d'abord devient impossible) et un autre qui refuse `flutter test` dans le shell. La
solution a été de copier ses skills (texte, licence MIT) sans le plugin. Même vigilance pour un hook qui
appelle le modèle à chaque tour (coût dans tous les projets) ou qui envoie du code à un service tiers.

## 3. Présentation et installation

Présente un tri court (retenus, écartés et pourquoi, outils en ligne de commande à part), puis demande
au porteur lesquels installer et à quelle portée :
- `user` (`~/.claude`) : tous ses projets y ont accès. Bon défaut pour les skills de texte, qui ne se
  chargent que quand la tâche s'y prête ;
- `local` (`.claude/settings.local.json`, non commité) : ce projet seulement, utile pour un plugin à
  hooks coûteux ;
- `project` (`.claude/settings.json`, commité) : proposé à quiconque clone le dépôt.

Commandes :

```bash
claude plugin install <plugin>@<marketplace> [--scope user|local|project]
claude plugin marketplace add <owner/repo>        # marketplace tierce, après vérification
```

Copie d'un skill sans son plugin : télécharge dans un dossier neuf du scratchpad
(`gh api repos/<dépôt>/contents/<chemin> --jq .content | base64 -d`), contrôle qu'il n'y a que du texte,
copie dans `~/.claude/skills/<préfixe>-<nom>/`, préfixe le champ `name:` pour éviter les collisions et
ajoute un `SOURCE.txt` (dépôt, licence, date de copie).

Les skills sont actifs tout de suite ; les plugins à la session suivante ou après `/reload-plugins`.
Note dans la mémoire ce qui a été installé et écarté, avec la raison, pour ne pas refaire la recherche.
