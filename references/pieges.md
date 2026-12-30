# Pièges déjà rencontrés

Chacun a coûté du temps au moins une fois. Relis la section utile avant un lot, et quand quelque chose
casse de façon bizarre. Ajoute ici tout nouveau piège qui vaut pour d'autres projets (avec la parade).

## Agents et git

| Piège | Parade |
|---|---|
| Deux sous-agents commitent en même temps : l'un embarque les fichiers indexés par l'autre | toujours `git add <chemins> && git commit -m "…" -- <chemins>` |
| Une suite qu'un agent pouvait faire seul est coupée en plusieurs lots : consignes répétées, attente, intégration à refaire | les trois questions de `execution-bridge.md` § 4 avant tout deuxième agent |
| Deux agents partagent la même base de test et s'écrasent | créneaux A et B : base de test, base Redis et ports séparés, écrits dans `agent-brief.md` |
| Un sous-agent écrit un test après le code | il doit l'avouer dans son rapport ; le coordinateur le note dans le registre |
| Le rapport d'un sous-agent dit « vert » alors que ce n'est pas le cas | le coordinateur relance toujours la vérification lui-même |
| Fusion refusée en silence : la sortie de `git merge` était filtrée | toute la sortie et le code affichés, puis `git log -1` ; tester l'ensemble réuni, pas supposer |
| Fusion sans conflit mais fausse : deux branches ont pris le même identifiant, numéro de migration ou rang | relire les fichiers partagés après chaque fusion et y chercher les doublons |
| Chaque lot tient son budget, l'ensemble le dépasse | mesurer sur l'ensemble réuni, à l'état le plus chargé et non à l'ouverture |
| Version cassée donnée au porteur : contrôlée sur une image fixe, le défaut ne se voyait qu'en mouvement | parcours entier avec de vraies entrées, images prises pendant le mouvement (`execution-bridge.md` § 6) |
| Un agent se fige (aucune réponse pendant dix minutes) | `git status` et `git log` d'abord, puis SendMessage avec ce qui est acquis et le point exact où reprendre |
| Un agent arrêté laisse un fichier modifié non commité | le relire avant de reprendre ; ne pas le jeter ni le commiter à l'aveugle |
| Le scratchpad est vidé au redémarrage : l'adaptateur disparaît | `plan-path` de l'espace de travail garde son chemin ; le régénérer avec `gen_adapter.py` |
| Les agents de recherche web inventent ou se trompent (skill inexistant, commande fausse, champ JSON absent) | vérifier par `gh api`, par l'outil lui-même ou par un essai dans un dossier jetable avant d'écrire quoi que ce soit |
| Un plugin à hooks bloque l'édition tant que l'analyse échoue : le test d'abord devient impossible | refuser le plugin, copier ses skills de texte seulement (`recherche-skills.md`) |
| `rm -rf $VAR` refusé par le contrôle de sécurité de Claude Code | travailler dans des dossiers `mktemp -d -p <scratchpad>` neufs plutôt que vider un dossier |
| `/security-review` ne voit que le diff de la branche et exige un remote `origin` | audit complet par `claude-security` (avec accord) ou les outils de `securite-check.md` |

## Environnement de la machine

| Piège | Parade |
|---|---|
| Ports déjà pris par d'autres projets (PostgreSQL 5432, Redis 6379, serveurs de démo) | ports dédiés dans le compose de dev, notés dans `CLAUDE.md` et `agent-brief.md` |
| L'émulateur de test est pris par l'AVD d'un autre projet | exception temporaire notée dans le registre, jamais l'appareil de démo du porteur |
| Lancer l'émulateur à chaque tâche coûte trop | preuve par sous-projet à chaque tâche, `make check` complet avec intégration à chaque fin de phase |
| Arrêter « tous les serveurs node » tue ceux du porteur | arrêter seulement ses propres processus, par pid |

## Mémoire et robustesse du poste (plusieurs lots en parallèle)

| Piège | Parade |
|---|---|
| Des limites pensées pour un gros poste font planter un poste plus modeste | `scripts/audit-poste.sh` d'abord ; ses valeurs remplacent tous les chiffres de cette section |
| L'IDE plante (RAM et swap pleins) et tue la session et tous les sous-agents | chercher d'abord : `free -g`, `swapon --show`, processus triés par `VmRSS` et `VmSwap`, puis l'audit du poste ; appliquer ensuite les bornes ci-dessous |
| `flutter test` (comme tout lanceur parallèle) prend un processus par cœur ; 3 ou 4 suites en même temps saturent la mémoire | borne dans le Makefile (`FLUTTER_TEST_CONCURRENCY ?= <valeur de l'audit>` puis `flutter test --concurrency=$(FLUTTER_TEST_CONCURRENCY)`), rappelée dans `agent-brief.md` |
| Gradle du gabarit Flutter à `-Xmx8G`, plus un démon Kotlin à 8 Go, vivants des heures | `gradle.properties` : `org.gradle.jvmargs` et `kotlin.daemon.jvmargs` de l'audit, `org.gradle.daemon.idletimeout=900000` ; en fin de session, arrêter ses démons par pid, jamais `gradlew --stop` (il tue ceux des autres projets) |
| Émulateur en rendu logiciel (`-gpu swiftshader_indirect`) : chaque image passe par le processeur, sessions plus lentes, mesures pessimistes | `-gpu host` par défaut (marche sans fenêtre avec Mesa ou NVIDIA), rendu logiciel par une variable quand le porteur a besoin de sa carte (jeu) |
| Deux émulateurs et quatre lots dépassent la mémoire | `EMULATORS_MAX` de l'audit ; avec `EMULATOR_ALONE=oui`, aucun autre lot lourd pendant l'émulateur ; les autres lots font le code et attendent leur tour |
| Après un plantage, les processus des agents morts (API, worker Celery, proxys, émulateur) gardent la mémoire | vérifier commande, dossier et port de chacun, puis les arrêter par pid ; émulateur par son script ; relancer chaque agent par SendMessage avec l'état de son worktree (`git status`, dernier commit) |
| Une coupure réseau tue tous les sous-agents (`ENOTFOUND`) | attendre le retour (`getent hosts api.anthropic.com`), puis relancer chacun par SendMessage là où il s'est arrêté |
| Un hook de build télécharge un binaire avec une limite de 60 s (`livekit_ffi`) et échoue sur réseau lent | lancer d'abord un petit `flutter test` (un dossier) pour le mettre en cache, puis la suite complète |
| Le porteur utilise le poste (jeu, visio) pendant le travail | `taskset -a -cp <cœurs>`, `renice -n 15` et `ionice -c3` sur le processus de Claude Code et ses descendants, `docker update --cpuset-cpus` sur les conteneurs ; tout rendre ensuite avec `nproc --all` (`nproc` ne compte que les cœurs déjà autorisés) |

## Tests et outils

| Piège | Parade |
|---|---|
| `pytest` sans aucun test rend le code 5 | la cible de check le traite comme un succès tant que le sous-projet n'a pas de tests |
| pnpm récent refuse une version publiée il y a moins de 24 h | prendre la précédente, ou une exception temporaire `minimumReleaseAgeExclude` retirée le lendemain |
| Playwright demande un Chromium absent | `pnpm exec playwright install chromium-headless-shell` sur chaque machine |
| npm (ou un téléchargement de Node, Chrome de Remotion…) expire en `ETIMEDOUT` alors que `curl` et pnpm passent | sélection automatique de la famille réseau de Node 22 : `NODE_OPTIONS="--no-network-family-autoselection --dns-result-order=ipv4first"` pour la commande |
| Un test de navigateur instable fait douter de tout | relancer seul le test en cause, puis chercher la cause (attente réseau, port, ordre) avant de toucher au code |
| Une règle du produit liée à l'heure (heures calmes, fenêtre d'envoi) rend la suite rouge la nuit seulement | fixture automatique qui neutralise le défaut dans les tests et marque explicite pour ceux qui le vérifient ; preuve en figeant le départ à plusieurs heures (23 h 30, 3 h, 12 h) ; jamais d'horloge figée pour toute la suite (signature S3, limites de débit) |
| gitleaks parcourt toutes les branches (les worktrees partagent les références) : un faux positif d'une branche rend rouges toutes les autres | dater l'empreinte dans `.gitleaksignore` de la branche fautive et renommer la constante ; ailleurs, vérifier avec un fichier d'exceptions temporaire (`--gitleaks-ignore-path`) |

## Web (Next.js)

| Piège | Parade |
|---|---|
| Next.js 16 : `cacheComponents` du gabarit renvoie 200 et une coquille vide au lieu d'un 404 | l'enlever ; cache classique `fetch(…, { next: { revalidate, tags } })` et `revalidateTag` |
| Un fichier lu à l'exécution (Markdown, JSON) manque dans l'image `standalone` | `outputFileTracingIncludes` dans `next.config`, vérifié dans `.next/standalone/` |
| Deux règles d'en-têtes posent le même en-tête : la dernière l'emporte | une seule règle par en-tête et par chemin |

## Mobile (Flutter, Android)

| Piège | Parade |
|---|---|
| L'appli « fait générique » malgré la bonne palette (champs Material, espacement des lettres par défaut) | composants de la maquette, comparés par capture ; retirer les réglages Material qui trahissent |
| Captures avec une barre d'état variable (heure, batterie, notifications) | mode démo de la barre d'état d'Android avant chaque série |

## Déploiement

| Piège | Parade |
|---|---|
| Chaque push sur la branche déployée redéploie | pousser seulement aux points vérifiés, avec accord ; santé vérifiée après chaque poussée |
| Un gros envoi de fichier coupé par la limite de temps du proxy (60 s) | envoi en plusieurs parties (5 Mio chacune), une à une |
| Un accord de déploiement donné une fois est réutilisé | un accord vaut pour l'action nommée ; redemander pour la suivante sauf permission durable |
