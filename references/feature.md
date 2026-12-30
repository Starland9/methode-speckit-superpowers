# Une feature, de la demande aux tâches

## Questions avant la spec

Avant `/speckit-specify`, fais le tour de ce que la demande laisse ouvert et pose les questions par
séries de 2 à 4 (AskUserQuestion), l'option recommandée en premier.

- Commence par regarder le dépôt : ce que la feature touche, ce qui existe, les tâches encore ouvertes
  d'une feature précédente qui toucheraient les mêmes fichiers. Un conflit d'ordre (ex. des captures
  définitives prévues avant un changement visuel) est souvent la première question à poser.
- Chaque option dit ce qu'elle coûte et ce qu'elle change, en termes concrets pour ce projet.
- Une question n'a sa place que si la réponse change ce qui sera construit. Le reste, propose-le comme
  ton choix, avec ta raison, pour qu'il puisse le corriger.
- Passe `oublis-frequents.md` et annonce ce que tu ajoutes d'office.

## Spec, clarification, plan

- `/speckit-specify` : histoires priorisées (P1, P2…), chacune livrable et testable seule ; exigences
  FR-xxx ; critères mesurables SC-xxx (un chiffre, un appareil, un réseau).
- `/speckit-clarify` : jusqu'à 5 questions ; les réponses vont dans « Clarifications », datées.
- `/speckit-plan` : contrôle de constitution principe par principe (tout écart justifié, ou amendement
  proposé), research.md avec des choix R1…Rn argumentés (recherches web par sous-agents Haiku, sources
  citées, versions des paquets), data-model.md, contracts/, quickstart.md (scénarios de validation
  rejouables).

## Conventions de `tasks.md`

Écris en tête de `tasks.md`, en plus du format de Spec Kit :

- **Fin de tâche** : la règle de `SKILL.md` § 4, avec les vraies cibles du projet.
- **Contrats** : une tâche qui change une route, un champ ou une règle met à jour, dans la même tâche,
  `contracts/` de la feature, le contrat de référence d'une feature précédente s'il existe, et le schéma
  généré (`make openapi` ou équivalent).
- **Porteur** : une tâche **Porteur** est faite par le porteur (texte à fournir, test sur un vrai
  téléphone, action dans une console). Une tâche **Accord du porteur** est faite par l'agent seulement
  après un accord explicite donné au moment de l'action (fusion sur la branche déployée, action sur le
  serveur, le DNS, l'hébergeur). L'agent ne fait jamais une tâche Porteur.
- **Captures** : sur quel appareil, avec quelles données de démo. Par défaut, la langue de la maquette
  seulement, dans ses thèmes (clair et sombre) : les autres langues, le texte à 200 % et les variantes se
  vérifient par les goldens des tests, sans appareil. Sur l'appareil, seulement ce que les tests ne
  couvrent pas (hors ligne, verrou d'écran, notification, appareil photo, mesures sur réseau lent).
  Le travail sur appareil se fait en sessions groupées de fin de feature (viser moins d'une heure).
- **Review Focus** : les points que la revue finale Opus doit regarder en priorité (principes non
  négociables, zones à risque).
- `[P]` dit que deux tâches peuvent se faire en même temps, pas qu'il faut un agent de plus.
- Tâches de test avant les tâches de code de la même histoire ; `[P]` seulement pour des tâches qui ne
  touchent pas les mêmes fichiers ; chemins de fichiers exacts dans chaque tâche (l'adaptateur les
  extrait).

Puis **`/speckit-analyze`**, toujours. Présente les constats (CRITICAL, HIGH, MEDIUM, LOW), corrige
après accord, relance l'analyse si des critiques ou importants restaient, puis propose le commit.

## Maquette

Pour toute feature avec des écrans, avant le code :

- skills : `ui-ux-pro-max` (palette, typographie, accessibilité), `frontend-design`, et
  `superpowers:brainstorming` pour les questions de rendu (son compagnon visuel aide à comparer des
  pistes) ;
- forme : HTML, CSS et JS sans étape de construction, dans `design/maquette/` : une planche de tous les
  écrans (`index.html`), une démo cliquable (`demo.html`), un fichier qui décrit chaque écran par un
  `id` (ex. `assets/screens.js`) et une feuille de style qui porte les composants ;
- tout reste en local : `python3 -m http.server <port libre> --bind 127.0.0.1 --directory design/maquette` ;
  vérifie que le port n'appartient pas à un autre projet. Rien n'est publié dans le cloud sans accord ;
- vérification : captures sans fenêtre (`google-chrome --headless=new --screenshot=…`), relues par toi
  avant de montrer ;
- validation par le porteur, écran par écran ; ses décisions vont dans la spec (clarification datée),
  les contrats, le plan et les tâches ;
- à l'implémentation, chaque brief d'écran cite l'écran de maquette par son `id`, demande le rendu de la
  feuille de style (libellés, composants, bouton principal…) et une capture maquette/appli regardée côte
  à côte. Une fonction que la maquette montre hors du contrat se signale, elle ne s'invente pas.

## Échantillon

Pour ce qui se juge à l'œil ou à l'oreille et qu'une maquette HTML ne montre pas : modèle 3D, animation, effet, son,
illustration, texte de marque. Refaire une série entière coûte des heures, refaire un exemplaire quelques minutes.

1. **Un seul exemplaire de chaque nature**, le plus difficile ou le plus vu : une animation, un effet, une pièce, un son.
   Dans ses vraies conditions : taille réelle, vrai fond, en mouvement.
2. **La consigne dit trois choses** : à quoi ça doit ressembler (référence nommée ou image), à quoi ça **ne doit pas**
   ressembler (« pas des cailloux », « pas un klaxon »), et comment on tranche (« reconnu à 100 pixels »).
3. **Vérifie que c'est faisable** avant de l'écrire dans un contrat : une pose que les proportions du personnage
   interdisent se découvre en un essai, pas après toute la série.
4. Tu juges l'exemplaire, ou le porteur s'il est là. Refusé : on change la consigne, pas seulement le résultat. Au
   deuxième refus, change d'approche au lieu de retoucher.
5. Accepté : il devient la référence de la série, citée dans la consigne de l'agent.

Dans `tasks.md`, l'échantillon est une tâche à part, avant la série. Un son que personne ne peut écouter est marqué
« non écouté » jusqu'à l'avis du porteur.

## Rendu comparé

Le porteur a relevé une fois que l'appli « faisait générique » malgré les bonnes couleurs : reprendre la
palette et la police ne suffit pas, un écran non comparé visuellement dérive.
