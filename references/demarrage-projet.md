# Démarrer un projet avec la méthode

À suivre quand le dépôt n'a pas de `.specify/`, ou sur une nouvelle machine. Propose chaque étape au
porteur avec la liste de ce qu'elle va créer, puis fais-la après son accord.

## 1. Outils de la machine

Commence par l'audit du poste : `~/.claude/skills/methode-speckit-superpowers/scripts/audit-poste.sh`.
Ses valeurs vont dans le `CLAUDE.md` du projet (section Modèles), le Makefile (§ 6) et, pour une appli
Android, `android/gradle.properties` (`org.gradle.jvmargs`, `kotlin.daemon.jvmargs`,
`org.gradle.daemon.idletimeout=900000`). Montre au porteur ce qui coince (disque, swap, pas
d'accélération pour l'émulateur).

Vérifie avant d'installer (`command -v …`) ; n'installe que ce qui manque, avec accord.

| Outil | Rôle | Installation |
|---|---|---|
| `uv` | Python et outils Python | `curl -LsSf https://astral.sh/uv/install.sh \| sh` |
| `specify` (Spec Kit CLI) | initialise Spec Kit, ajoute des extensions | `uv tool install specify-cli --from git+https://github.com/github/spec-kit.git` |
| `jq`, `bash` ≥ 4, `git` | scripts du bridge | paquets du système |
| Chrome ou Chromium | captures de maquette sans fenêtre | paquet du système |
| `gitleaks`, `osv-scanner` | cible `check-security` (`securite-check.md`) | binaire officiel de leur dépôt GitHub, version épinglée |

## 2. Plugins et skills de Claude Code

Obligatoire : `superpowers@claude-plugins-official` (le bridge vérifie sa version).

Déjà évalués et installés au niveau utilisateur chez le porteur (vérifie avec `claude plugin list` et
`ls ~/.claude/skills`, ne réinstalle pas) :

- `code-simplifier`, `frontend-design`, `pyright-lsp`, `skill-creator` (marketplace officielle) ;
- `dart-flutter` (marketplace `flutter/agent-plugins`) pour Flutter ;
- sécurité : `security-guidance` et `claude-security` (officiels), `insecure-defaults`,
  `static-analysis`, `sharp-edges` et `supply-chain-risk-auditor` (marketplace `trailofbits`) ;
- skills copiés sans hooks : `vgv-animations`, `vgv-accessibility`, `vgv-material-theming`,
  `vgv-static-security` (Very Good Ventures), `vercel-react-best-practices` ;
- `ui-ux-pro-max` pour les maquettes.

Pour un domaine nouveau, fais la recherche de `recherche-skills.md`.

## 3. Spec Kit et le bridge dans le dépôt

```bash
cd <projet>
git init                                  # si besoin : le bridge exige au moins un commit
specify init --here --integration claude --script sh
specify extension add speckit-superpowers-bridge \
  --from https://github.com/lihan3238/speckit-superpowers-bridge/releases/latest/download/speckit-superpowers-bridge.zip
```

Résultat :
- `.specify/` : modèles, scripts, constitution, état de la feature (`feature.json`) ;
- `.claude/skills/speckit-*` : `/speckit-specify`, `/speckit-plan`, … et `/speckit-superpowers-bridge` ;
- `.specify/extensions.yml` : crochets du bridge. Après `/speckit-tasks`, le handoff passe à `ready` ;
  tant qu'il est `ready` ou `executing`, `/speckit-implement` est bloqué.

Ajoute `assets/gitignore.fragment` au `.gitignore` (sources brutes, état local du bridge, secrets).

## 4. `CLAUDE.md` du projet

Pars de `assets/CLAUDE.md.tmpl`. Remplis avec le porteur : structure du dépôt, commandes, branche
déployée et ce qui se passe à un push, principes non négociables du projet, appareil de test.
`CLAUDE.md` porte les consignes d'exécution ; il ne contredit jamais la constitution.

## 5. Constitution

`/speckit-constitution`, précédé de questions en séries. Terrain à couvrir (pas un questionnaire à lire
tel quel) :

- les **principes non négociables** et leur raison (ex. cloisonnement des données sensibles, tests
  d'abord) : un principe sans raison se contourne au premier conflit ;
- les **contraintes produit** : langues, monnaie et arrondis, identité des comptes, données
  personnelles, mesure d'audience, paiement ;
- la **stack, figée** : changer ou ajouter une brique exige un amendement. Pars des habitudes du porteur
  (mémoire « stack habituelle ») et justifie chaque écart ;
- le **flux et les contrôles** : `make check` local comme seule CI, contenu de chaque cible, sécurité
  comprise ;
- les **assouplissements temporaires** éventuels (phase pilote…) avec leur condition de fin ;
- la **gouvernance** : versionnage sémantique des amendements, qui les valide.

## 6. Makefile

Cibles attendues dès le début, même vides :
- `make check-<partie>` par sous-projet (ex. `check-backend`, `check-web`, `check-mobile`) ;
- `make check-security` (`securite-check.md`) ;
- `make check` : toutes les cibles, plus les tests d'intégration.

Un test lancé sans aucun test peut sortir en erreur (pytest rend 5) : fais réussir la cible tant que le
sous-projet n'a pas encore de tests, puis retire l'exception.

Tout lanceur de tests parallèle reçoit une borne réglable, avec la valeur de l'audit pour défaut, par
exemple `FLUTTER_TEST_CONCURRENCY ?= 4` puis `flutter test --concurrency=$(FLUTTER_TEST_CONCURRENCY)` :
un processus par cœur sature la mémoire dès que plusieurs lots tournent.

## 7. Mémoire

Crée une note de mémoire « état du projet » (type `project`) : feature en cours, accords donnés,
points ouverts, emplacement des secrets (jamais leur valeur). Mets-la à jour à chaque étape qui
compte.
