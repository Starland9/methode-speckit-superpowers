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
  choix de méthode (ex. « un seul sous-agent Sonnet, T011 à T036 ») ;
- `agent-brief.md`, la consigne commune des sous-agents (gabarit `assets/agent-brief.md.tmpl`, à
  compléter : principes, ports, appareils, créneaux, interdits) ;
- les journaux des vérifications (sorties longues redirigées ici, jamais dans le contexte).

## 3. Avant le premier lot : vérification croisée

Relis les tâches qui dépendent les unes des autres (une variable posée par l'une et lue par une autre,
un contrat écrit ici et consommé là) et note le résultat dans le registre (`Pre-flight: …`). Un conflit
trouvé maintenant coûte une ligne ; trouvé au milieu d'un lot, il coûte un lot.

## 4. Répartir le travail

**Carte des parties, au lancement.** Passe toute la feature en revue, arrêts du porteur compris, et note dans le
registre chaque partie avec ce qu'elle attend (`Carte: <partie> — attend <rien, une tâche, une réponse>`). Une partie
qui n'attend rien démarre tout de suite, même si ses tâches sont numérotées après un arrêt. Si la réponse du porteur
peut la rendre inutile, elle attend l'arrêt. Relis la carte à chaque arrêt : une partie s'est peut-être libérée.

Un **lot** est ce qu'un sous-agent Sonnet reçoit (`model: "sonnet"`, en arrière-plan). Départ : **un seul lot**,
toute la suite de tâches jusqu'au prochain arrêt du porteur.

Une **partie** est un sous-projet qui a son propre dossier et sa propre vérification (serveur, appli, outil). Une
série de tâches de même nature est une seule partie, quel que soit son nombre de fichiers. Une partie sort du lot
pour un autre agent quand les trois réponses sont oui :

1. **Fichiers** : aucun fichier commun avec ce que font les autres agents pendant ce temps ?
2. **Attente** : peut-elle commencer et être vérifiée sans le résultat des autres (contrat déjà figé, faux serveur
   en place) ?
3. **Taille** : au moins 6 tâches, ou un outil complet à elle seule ?

Il y a un agent par partie qui passe, jusqu'à `AGENTS_MAX`. S'il y a plus de parties, l'agent qui finit le premier
prend la suivante, relancé par SendMessage. L'intégration revient à un agent déjà en place, une fois les parties
vérifiées.

| Situation | Répartition |
|---|---|
| Suite de tâches sur les mêmes fichiers, ou chacune utilise la précédente | un agent |
| Serveur et appli, contrats figés, 20 tâches chacun | deux agents, puis l'un d'eux pour l'intégration |
| Personnage, puis arrêt du porteur, puis décor ; pièces du décor dans leur propre dossier | deux agents dès le départ ; seule la pose du décor attend l'arrêt |
| Petits écrans ajoutés à la même scène ou au même routeur | un agent |
| Petites tâches `[P]` de même nature, même nombreuses | un agent, l'une après l'autre |

- **Contrôle sans redécouper** : l'agent rend un rapport et s'arrête à chaque fin de phase. Tu vérifies (§ 5), puis
  tu le relances par SendMessage : il garde son contexte. Un nouvel agent prend la suite quand le premier perd le
  fil ou approche de la limite de son contexte.
- **Agents en même temps** : à chacun son créneau de test. **Créneau A** = réglages par défaut ; **créneau B** et
  suivants = base de test, base Redis et ports séparés, écrits dans `agent-brief.md`. Un seul agent à la fois sur
  l'émulateur ou les tests de navigateur.
- Le prompt d'un lot contient : « Lis d'abord la consigne commune : <chemin>/agent-brief.md, et suis-la
  strictement. Les décisions déjà prises sont dans <chemin>/progress.md (lignes `Ruling:`) :
  respecte-les. » ; le créneau ; l'ordre exact (« T014 (ROUGE) → T027, T028 (VERT) ») ; ce qui existe
  déjà et ce qu'il ne faut pas toucher ; les tâches à ne pas faire maintenant ; la commande de fin de lot.
- Deux features à la fois : la seconde tourne dans son worktree de Claude
  (`.claude/worktrees/<NNN-feature>`, voir SKILL.md § 2), avec son propre `.specify/feature.json`, son
  propre transfert et son propre registre ; `AGENTS_MAX` vaut pour les deux features ensemble. Avant d'en
  coder les tâches, fusionner localement la branche dont elle part si celle-ci a avancé (jamais `main` sans
  accord).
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
5. Lot fait dans une copie de travail : fusionne-le **dès qu'il est vérifié**, sans attendre les autres.
   - Affiche toute la sortie de `git merge` et son code ; vérifie ensuite que le commit de fusion existe.
   - « Pas de conflit » ne prouve rien : relis les fichiers où chacun a ajouté une ligne (scène, routeur, index,
     migrations, identifiants) et cherche les doublons.
   - Relance les contrôles sur l'ensemble : budgets (poids, taille, temps) et tests communs ne sont vrais qu'une
     fois tout réuni.
6. Si le lot avait sa copie de travail : une fois fusionné, et la vérification verte sur la branche
   d'intégration, retire-la : `$S/clean-worktrees.sh <branche d'intégration> <nom>`. Chaque copie garde ses
   propres dossiers de compilation, souvent plusieurs Go. Pas avant : une reprise du lot en aurait besoin.

## 6. Fin de phase et fin de feature

- **Fin de phase** : `make check` complet, tests d'intégration et `check-security` compris, sortie
  jointe ; point avec le porteur (ce qui est fait, ce qui reste, ce qui l'attend).
- **Version donnée au porteur** (essai, démo, aperçu) : utilise-la d'abord comme lui. Même commande de lancement, un
  parcours entier avec de vraies entrées, et des images prises **pendant** le mouvement ou la transition, pas une
  capture au repos. Donne-lui une copie que les agents ne modifient pas, et dis ce qui n'a pas pu être contrôlé
  (son, vrai appareil, vraie carte graphique).
- **Mi-parcours** : dès qu'une version entière s'utilise, un Sonnet neuf la relit en lecture seule, 60 lignes au plus.
  Deux questions : quelles exigences de la spec la version contredit-elle, avec la preuve ? Quels tests passeraient
  même si le code était faux ? Il regarde aussi les cas de bord et les formats extrêmes. Ses défauts importants sont
  corrigés avant la phase suivante. La revue finale par Opus reste due.
- **Fin de feature** :
  1. revue de toute la branche par un sous-agent Opus (dis pourquoi Opus : revue finale), avec la
     section « Review Focus » de `tasks.md` et les `Ruling:` du registre ;
  2. une seule passe de corrections : chaque défaut critique ou important reçoit un test qui échoue,
     puis la correction ;
  3. mineurs notés et remis au porteur ;
  4. `superpowers:finishing-a-development-branch` ;
  5. `bash $B/update-handoff.sh --status complete --actor claude` ;
  6. `$S/clean-worktrees.sh <branche>` : retire toutes les copies de la feature qui « peuvent partir », et
     donne au porteur la liste de celles qui restent, avec la raison.

## 7. Reprise après une coupure

Le registre et `git log` font foi, jamais la mémoire de la conversation. Relis `progress.md`,
régénère l'adaptateur s'il a disparu, compare les cases de `tasks.md` aux lignes du registre, vérifie
`git status` (travail non commité d'un agent arrêté : relis-le avant de reprendre, ne le jette pas).
`$S/clean-worktrees.sh <branche>` donne d'un coup l'état de toutes les copies de travail ; retire celles des
lots déjà fusionnés.
Après un plantage de l'IDE ou de la machine, refais l'audit du poste et arrête par pid les processus
restés de tes agents (`pieges.md`, « Mémoire et robustesse du poste ») avant de relancer.

## 8. Mise en ligne

Si la branche déployée redéploie à chaque push : on pousse seulement aux points vérifiés (contrôles
verts) et avec l'accord du porteur ; après chaque poussée, vérifie la santé du déploiement et dis-le.
Un accord donné pour un déploiement ne vaut pas pour le suivant, sauf si le porteur l'a dit.
