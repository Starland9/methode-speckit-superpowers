---
name: methode-speckit-superpowers
description: >
  Méthode de travail du porteur pour tous ses projets : Spec Kit écrit le quoi (constitution, spec,
  plan, tâches), Superpowers exécute le comment (tests d'abord, sous-agents, vérification), le pont
  speckit-superpowers-bridge relie les deux. À utiliser dès qu'on démarre un projet, qu'on lance ou
  reprend une feature, qu'on « speckit » une demande, qu'on écrit une constitution, une spec, un plan
  ou des tâches, qu'on lance ou reprend l'implémentation (« lance les tâches », « je te laisse la
  main », « on reprend où on en était »), qu'on fait une maquette avant de coder, ou qu'un dépôt
  contient `.specify/`, même si la demande ne nomme ni Spec Kit ni Superpowers. Aussi pour installer
  Spec Kit et le bridge dans un projet qui ne les a pas encore.
---

# Méthode Spec Kit + Superpowers

**Spec Kit écrit le quoi** : constitution, spec, plan, tâches. **Superpowers exécute le comment** : tests
d'abord, débogage, revue, vérification. Le pont `speckit-superpowers-bridge` fait passer les tâches de
l'un à l'autre. On n'utilise jamais `/speckit-implement` : il coderait sans la discipline de tests ni le
registre qui permet de reprendre après une coupure.

Le `CLAUDE.md` du projet et sa constitution priment sur ce skill. Ce qui suit, ce sont les défauts du
porteur pour un projet qui n'a encore rien dit.

## 1. Où en est le projet ?

Commence par regarder l'état, puis va à l'étape qui suit. Ne refais pas ce qui est déjà fait.

| Ce que tu trouves | Étape suivante |
|---|---|
| Pas de `.specify/` | Démarrage : `references/demarrage-projet.md`. Propose l'installation, fais-la après accord. |
| `.specify/` mais constitution vide ou gabarit | `/speckit-constitution`, avec questions en séries (§ 2). |
| Demande d'une nouvelle feature | Questions, recherche de skills, puis `/speckit-specify` : `references/feature.md`. |
| `spec.md` sans `plan.md` | `/speckit-clarify` si des points restent ouverts, puis `/speckit-plan`. |
| `plan.md` sans `tasks.md` | `/speckit-tasks` **puis toujours** `/speckit-analyze`. |
| `tasks.md` analysé, handoff `ready` | Attendre la demande explicite d'implémenter, puis `references/execution-bridge.md`. |
| Handoff `executing` | Reprise : registre `.superpowers/sdd/<adaptateur>/progress.md` et `git log` font foi, jamais ta mémoire. |

Lis l'état : `cat .specify/feature.json`, `cat .specify/superpowers-handoff.json`
(champ `status`), `git log --oneline -10`, et compte les cases de `tasks.md`
(`grep -c '^- \[ \]'`).

## 2. Règles de collaboration (défauts)

Écris-les dans le `CLAUDE.md` du projet au démarrage (gabarit `assets/CLAUDE.md.tmpl`). Chacune a
coûté cher la fois où elle manquait.

- **Langue** : répondre et rédiger en français. Textes de l'interface externalisés (français et
  anglais au minimum) : ajouter une langue ne doit pas toucher au code.
- **Questions d'abord, en séries.** Avant une constitution, une spec, un choix de stack ou de produit,
  pose toutes les questions utiles par séries de 2 à 4 (AskUserQuestion). Chaque série tient compte des
  réponses précédentes, l'option recommandée vient en premier avec sa raison. Ne te limite pas aux trois
  `[NEEDS CLARIFICATION]` de Spec Kit. Le porteur répond souvent en texte libre qui modifie une option :
  lis chaque réponse en entier. Ne redemande pas ce que le dépôt ou ses autres projets montrent déjà.
- **Ne pas oublier à sa place.** Le porteur l'a dit : « ce n'est pas parce que j'oublie un truc que toi
  aussi tu dois ». À chaque spec, passe la liste de `references/oublis-frequents.md` et ajoute d'office
  ce qui découle de ses choix, en le disant (ex. : il demande des animations → elles respectent
  « réduire les animations »).
- **Commits** : seulement avec l'accord du porteur. « Je te laisse la main » ou « lance les tâches » sur
  l'implémentation vaut accord pour des commits locaux sur la branche de la feature, pas pour pousser.
- **Production** : pas de push ni de fusion sur la branche déployée, pas de mise en production, pas de
  publication sur un store, aucune action sur un serveur, un DNS ou une console sans accord explicite
  donné au moment de l'action. Si un push déclenche un déploiement (Dokploy, Vercel…), le dire dans
  `CLAUDE.md`.
- **Données** : `docs/ideas/` (vocaux, captures, données personnelles) reste hors de git. Aucun secret
  dans le dépôt ; configuration par variables d'environnement ; jamais afficher un secret.
- **Modèles et répartition** :
  - la session principale (Opus) coordonne et vérifie ;
  - l'implémentation passe par des sous-agents Sonnet (`model: "sonnet"`) ;
  - Opus en sous-agent seulement pour la revue finale de la branche ou un blocage qu'un Sonnet n'a pas
    résolu, en disant pourquoi ;
  - **un seul sous-agent par défaut**, pour toute la suite de tâches. Un de plus par partie indépendante, au
    sens des trois questions de `references/execution-bridge.md` § 4 (fichiers, attente, taille). Le but est
    le meilleur temps total, consignes, vérifications et intégration comprises ;
  - plafond : `AGENTS_MAX` de l'audit du poste, même si le porteur en accorde davantage ;
  - recherches et lectures web : sous-agents Haiku (`model: "haiku"`), hors de cette limite ;
  - un outil qui lance une équipe d'agents (scan `claude-security`, workflow multi-agents) dépasse la
    limite : il faut l'accord du porteur au moment du lancement.
- **Appareils et services du porteur** : tests et captures sur un émulateur ou un appareil dédié aux
  tests, jamais celui de ses démos. N'arrête jamais un processus, un serveur ou un conteneur que tu n'as
  pas lancé ; arrête les tiens par leur pid.
- **Audit du poste d'abord** : les postes n'ont pas tous la même puissance. Lance
  `scripts/audit-poste.sh` au démarrage d'un projet, au lancement ou à la reprise de l'exécution, et
  après un plantage. Ses valeurs fixent le nombre maximal de lots lourds en même temps (`AGENTS_MAX`, ou
  la limite du porteur si elle est plus basse), les processus de test, la mémoire de Gradle et le nombre
  d'émulateurs ; elles vont dans le `CLAUDE.md` du projet, le Makefile, `gradle.properties` et
  `agent-brief.md`. Après un plantage de l'IDE, chercher la cause et arrêter les orphelins de ses agents
  avant de relancer (`references/pieges.md`, « Mémoire et robustesse du poste »).
- **Worktrees** : une deuxième feature menée en parallèle (spec, maquette ou code pendant qu'une autre
  s'exécute) vit dans un worktree de Claude, `.claude/worktrees/<NNN-feature>` dans le dépôt (outil
  `EnterWorktree`, ou `git worktree add .claude/worktrees/<NNN-feature> -b <NNN-feature> <base>`),
  jamais dans un dossier hors du dépôt. Le porteur l'a exigé : « utilise les worktree claude pas de
  dossiers externes ». `.claude/worktrees/` est dans le `.gitignore`. Les agents de l'autre feature
  reçoivent le chemin absolu du worktree et l'interdiction de toucher au dossier principal.
  **Une copie qui ne sert plus est retirée tout de suite**, avec sa branche : dès que son travail est fusionné
  et vérifié, puis en fin de feature. `scripts/clean-worktrees.sh <branche>` montre leur état, le même suivi
  de noms les retire ; il garde toute copie qui a du travail non commité ou non fusionné. Ce qu'il garde
  se règle avec le porteur, jamais avec `--force` ni `rm -rf`.
- **Mémoire** : garde dans la mémoire persistante les décisions et points ouverts qui ne se lisent pas
  dans le dépôt (état du projet, accords donnés, préférences), pour reprendre après une coupure.

## 3. Déroulé d'une feature

Détail, gabarits et conventions de `tasks.md` : `references/feature.md`.

0. **Sources** : vocaux, captures, anciens projets dans `docs/ideas/` (hors git). Lis-les, transcris si
   besoin, tires-en les questions.
1. **Questions en séries** (§ 2), puis **recherche de skills** pour le domaine de la feature
   (`references/recherche-skills.md`) : sous-agents Haiku, vérification sur GitHub, lecture avant
   installation, installation après accord.
2. `/speckit-specify` : histoires priorisées, exigences FR-xxx, critères mesurables SC-xxx.
3. `/speckit-clarify` : jusqu'à 5 questions ; réponses datées dans « Clarifications ».
4. `/speckit-plan` : plan.md (contrôle de constitution principe par principe), research.md (choix
   R1…Rn argumentés, recherches par Haiku), data-model.md, contracts/, quickstart.md.
5. **Maquette avant le code** pour toute feature qui a des écrans : maquette HTML locale validée par le
   porteur écran par écran (`references/feature.md`, « Maquette »). Les décisions de revue reviennent
   dans spec, contrats, plan et tâches. Pour ce qu'une maquette HTML ne montre pas (3D, animation, effet,
   son, illustration) : **un échantillon d'abord**, la série ensuite (même fichier, « Échantillon »).
6. `/speckit-tasks`, **puis `/speckit-analyze` à chaque fois**, sans exception : sur un projet, l'analyse
   a trouvé 14 corrections que personne n'avait vues. Corrige ce qui compte, refais l'analyse si des
   critiques ou importants restaient, puis propose le commit.
7. **Implémentation** seulement sur demande explicite : `/speckit-superpowers-bridge`
   (`references/execution-bridge.md`).

Dans un projet Spec Kit, la spec tient le rôle de `superpowers:brainstorming` et `tasks.md` celui de
`superpowers:writing-plans` : n'invoque ni l'un ni l'autre pour une feature active (le bridge les
bloque). Le brainstorming reste utile pour les questions de rendu d'une maquette.

## 4. Exécution (résumé)

Détail, commandes et scripts : `references/execution-bridge.md`.

- Handoff à `executing`, garde lancé, adaptateur jetable généré par `scripts/gen_adapter.py`, espace de
  travail et registre `progress.md`, consigne commune `agent-brief.md` (gabarit `assets/`).
- Au lancement, **carte des parties de toute la feature**, pas seulement jusqu'au prochain arrêt du porteur.
  Un seul sous-agent Sonnet enchaîne les tâches dans l'ordre et s'arrête à chaque fin de phase ; un autre
  travaille en même temps seulement sur une partie indépendante, lancée dès que possible (§ 4 de la référence).
- À chaque arrêt, **tu relances toi-même la vérification**, sans te fier au rapport ; tu inscris les
  tâches au registre, recopies les `Ruling:`, coches `tasks.md` dans un commit à part.
- Avant de donner une version au porteur : **contrôlée comme il va s'en servir** (§ 6 de la référence).

**Fin de tâche** (règle à écrire en tête de `tasks.md`) :
- tâche de test : nouveaux tests vus en échec pour la bonne raison, commande et ligne d'échec jointes ;
- tâche d'implémentation : vérification verte de la partie touchée (`make check-<partie>`), sortie
  jointe ;
- fin de phase : `make check` complet (sécurité et tests d'intégration compris), sortie jointe, point
  avec le porteur ;
- tâche « Porteur » : terminée quand sa preuve est consignée.

**À mi-parcours**, dès qu'une version entière s'utilise : relecture courte par un Sonnet neuf, en lecture
seule (§ 6 de la référence). Un défaut vu là ne se construit pas dessus.

**Fin de feature** : revue de toute la branche par un sous-agent Opus (section « Review Focus » de
`tasks.md` et `Ruling:` du registre), une passe de corrections (chaque défaut grave ou important reçoit
d'abord un test qui échoue), mineurs remis au porteur, puis `superpowers:finishing-a-development-branch`
et handoff à `complete`.

## 5. Discipline de chaque tâche

- `superpowers:test-driven-development` : test vu en échec pour la bonne raison (code absent, pas faute
  de frappe), puis code minimal, puis nettoyage. Preuves ROUGE et VERTE dans le rapport.
- `superpowers:systematic-debugging` devant tout échec inattendu : la cause, pas le symptôme.
- `superpowers:verification-before-completion` : pas de « c'est fini » sans la sortie de la commande.
- Un choix qui change un contrat (route, champ, règle) met à jour `contracts/` (et le schéma généré,
  OpenAPI ou autre) dans le même commit.
- Commentaires rares et courts : le pourquoi non évident, en une ou deux lignes. Pas de récit (tâche,
  lot, historique : c'est `git log`), pas de paraphrase du code ni du contrat. Le porteur l'a dit :
  « on dirait des histoires dans le code ». La revue de fin de feature le vérifie.
- Écran livré = écran de la maquette, comparé par capture côte à côte, pas un composant générique de la
  bibliothèque d'interface.

## 6. Annexes

| Fichier | Quand le lire |
|---|---|
| `references/demarrage-projet.md` | projet sans Spec Kit, ou nouvelle machine |
| `references/feature.md` | nouvelle feature : questions, conventions de `tasks.md`, maquette |
| `references/oublis-frequents.md` | à chaque spec et à chaque plan |
| `references/recherche-skills.md` | début de feature, ou quand un domaine nouveau arrive |
| `references/securite-check.md` | démarrage (cible `check-security`) et quand un outil de sécurité sonne |
| `references/execution-bridge.md` | lancement ou reprise de l'implémentation |
| `references/pieges.md` | avant un lot, et quand quelque chose casse de façon bizarre |
| `assets/CLAUDE.md.tmpl`, `assets/agent-brief.md.tmpl`, `assets/gitignore.fragment` | démarrage, lancement du bridge |
| `scripts/audit-poste.sh` | démarrage, lancement ou reprise de l'exécution, après un plantage |
| `scripts/gen_adapter.py`, `scripts/ledger-batch.sh`, `scripts/tick.sh`, `scripts/run-logged.sh`, `scripts/clean-worktrees.sh`, `scripts/osv-gate.py` | exécution et contrôles |

Le chemin des scripts est `~/.claude/skills/methode-speckit-superpowers/scripts/`. Lance chacun avec
`--help` (ou sans argument) pour son usage.
