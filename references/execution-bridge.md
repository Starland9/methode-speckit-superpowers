# Exécuter les tâches par le bridge

Ne commence que sur demande explicite du porteur (« lance les tâches », « je te laisse la main »). Cette
phrase vaut accord pour des commits locaux sur la branche de la feature, pas pour pousser ni fusionner.

Notations : `S=~/.claude/skills/methode-speckit-superpowers/scripts`,
`SP=$(ls -d ~/.claude/plugins/cache/claude-plugins-official/superpowers/*/skills | sort -V | tail -1)`
(la version de Superpowers change : ne code jamais `7.0.2` en dur).

## 1. Lancement

```bash
B=.specify/extensions/speckit-superpowers-bridge/scripts/bash
bash $B/update-handoff.sh --status executing --actor claude
bash $B/guard-command.sh --action "superpowers:executing-plans" --actor claude
```

Puis invoque `/speckit-superpowers-bridge` et suis-le. Ce qui suit précise comment le porteur veut que
ce soit fait.

Avant le premier lot, lance `scripts/audit-poste.sh` (le poste a pu changer depuis le démarrage du
projet) : `AGENTS_MAX` borne les lots en même temps, `FLUTTER_TEST_CONCURRENCY` et `EMULATORS_MAX` vont
dans `agent-brief.md`. Si l'audit signale un swap déjà chargé, cherche les orphelins d'abord.

## 2. Adaptateur et espace de travail

Superpowers attend des titres `### Task N`. Génère un adaptateur jetable **hors du dépôt** (scratchpad) :

```bash
python3 $S/gen_adapter.py --repo . --feature specs/<NNN-feature> \
  --out <scratchpad>/<projet>-<NNN>-adapter.md [--constraints <fichier de contraintes globales>]
$SP/subagent-driven-development/scripts/sdd-workspace <scratchpad>/<projet>-<NNN>-adapter.md
```

Le numéro de `Task N` vient de l'identifiant `T0NN` : il reste stable quand on régénère après une
reprise (seules les tâches non cochées y figurent). Le scratchpad peut être vidé au redémarrage :
`sdd-workspace` note le chemin de l'adaptateur dans le fichier `plan-path` de l'espace de travail ;
régénère l'adaptateur à ce chemin s'il manque.

L'espace `.superpowers/sdd/<adaptateur>/` (ignoré par git) contient :
- `progress.md`, le **registre** : première ligne = chemin de l'adaptateur ; une ligne
  `Task N: complete (commits a..b, tests: … → …)` par tâche finie ; une ligne
  `Ruling: <décision> — <pourquoi> — <coût si faux>` pour chaque écart au texte des tâches ou chaque
  choix de méthode (ex. « sous-agents Sonnet, 2 au plus, créneaux A et B ») ;
- `agent-brief.md`, la consigne commune des sous-agents (gabarit `assets/agent-brief.md.tmpl`, à
  compléter : principes, ports, appareils, créneaux, interdits) ;
- les journaux des vérifications (sorties longues redirigées ici, jamais dans le contexte).

## 3. Avant le premier lot : vérification croisée

Relis les tâches qui dépendent les unes des autres (une variable posée par l'une et lue par une autre,
un contrat écrit ici et consommé là) et note le résultat dans le registre (`Pre-flight: …`). Un conflit
trouvé maintenant coûte une ligne ; trouvé au milieu d'un lot, il coûte un lot.

## 4. Lots

- 6 à 15 tâches cohérentes, même sous-projet, qui finissent avec une vérification verte.
- Un sous-agent Sonnet par lot (`model: "sonnet"`, en arrière-plan), **2 au plus en même temps**, et
  jamais plus que `AGENTS_MAX` de l'audit du poste.
- Deux lots parallèles ne touchent jamais les mêmes fichiers (ex. serveur d'un côté, appli de l'autre)
  et n'utilisent pas les mêmes ressources de test : **créneau A** = réglages par défaut, **créneau B** =
  base de test, base Redis et ports séparés, écrits dans `agent-brief.md`. Un seul agent à la fois sur
  l'émulateur ou les tests de navigateur.
- Le prompt d'un lot contient : « Lis d'abord la consigne commune : <chemin>/agent-brief.md, et suis-la
  strictement. Les décisions déjà prises sont dans <chemin>/progress.md (lignes `Ruling:`) :
  respecte-les. » ; le créneau ; l'ordre exact (« T014 (ROUGE) → T027, T028 (VERT) ») ; ce qui existe
  déjà et ce qu'il ne faut pas toucher ; les tâches à ne pas faire maintenant ; la commande de fin de lot.
- Deux features à la fois : la seconde tourne dans son worktree de Claude
  (`.claude/worktrees/<NNN-feature>`, voir SKILL.md § 2), avec son propre `.specify/feature.json`, son
  propre transfert et son propre registre ; la limite de 2 sous-agents Sonnet ou Opus vaut pour les deux
  features ensemble. Avant d'en coder les tâches, fusionner localement la branche dont elle part si
  celle-ci a avancé (jamais `main` sans accord).
- Une tâche **Porteur** ou **Accord du porteur** n'entre jamais dans un lot : arrête-toi et demande, le
  travail non bloqué continue pendant ce temps.

## 5. Au retour d'un lot

1. Relance toi-même la vérification de la partie touchée, sans te fier au rapport :
   `$S/run-logged.sh <espace>/chk-<partie>-<lot>.log make check-<partie>`.
2. Inscris la première tâche avec le script de Superpowers, qui n'écrit rien si la commande échoue :
   `$SP/executing-plans/scripts/task-done <adaptateur> <N> <SHA de départ> -- <commande>` ; les autres
   tâches vérifiées par le même passage avec
   `$S/ledger-batch.sh <espace>/progress.md <SHA de départ> "<commande> → <résultat> (même passage que Task N)" <N>...`.
3. Recopie les `Ruling:` du rapport dans le registre ; note un test écrit après le code si le
   sous-agent l'avoue.
4. Coche les cases et commite `tasks.md` seul : `$S/tick.sh specs/<NNN-feature>/tasks.md T011 T012`.

## 6. Fin de phase et fin de feature

- **Fin de phase** : `make check` complet, tests d'intégration et `check-security` compris, sortie
  jointe ; point avec le porteur (ce qui est fait, ce qui reste, ce qui l'attend).
- **Fin de feature** :
  1. revue de toute la branche par un sous-agent Opus (dis pourquoi Opus : revue finale), avec la
     section « Review Focus » de `tasks.md` et les `Ruling:` du registre ;
  2. une seule passe de corrections : chaque défaut critique ou important reçoit un test qui échoue,
     puis la correction ;
  3. mineurs notés et remis au porteur ;
  4. `superpowers:finishing-a-development-branch` ;
  5. `bash $B/update-handoff.sh --status complete --actor claude`.

## 7. Reprise après une coupure

Le registre et `git log` font foi, jamais la mémoire de la conversation. Relis `progress.md`,
régénère l'adaptateur s'il a disparu, compare les cases de `tasks.md` aux lignes du registre, vérifie
`git status` (travail non commité d'un agent arrêté : relis-le avant de reprendre, ne le jette pas).
Après un plantage de l'IDE ou de la machine, refais l'audit du poste et arrête par pid les processus
restés de tes agents (`pieges.md`, « Mémoire et robustesse du poste ») avant de relancer.

## 8. Mise en ligne

Si la branche déployée redéploie à chaque push : on pousse seulement aux points vérifiés (contrôles
verts) et avec l'accord du porteur ; après chaque poussée, vérifie la santé du déploiement et dis-le.
Un accord donné pour un déploiement ne vaut pas pour le suivant, sauf si le porteur l'a dit.
