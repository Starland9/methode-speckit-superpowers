# Ce qu'on oublie souvent

Passe cette liste à chaque spec et à chaque plan. Pour chaque ligne qui concerne la feature : soit elle
est déjà couverte, soit tu l'ajoutes d'office en le disant, soit tu poses la question si elle change ce
qui sera construit. Ne recopie pas la liste dans la spec : retiens seulement ce qui s'applique.

## États d'un écran

- **Chargement** : squelette qui reproduit la mise en page pour une première charge de page ou de liste ;
  contenu gardé avec un petit indicateur pour un rafraîchissement ; indicateur dans le bouton (bouton
  désactivé) pour une action de formulaire ; rien sous ~1 s (un squelette qui clignote est pire).
- **Vide** : un message qui dit pourquoi et l'action qui en sort (« Ajouter un produit »).
- **Erreur** : message compréhensible et action (« Réessayer ») ; la saisie de l'utilisateur n'est pas
  perdue.
- **Hors ligne et réseau lent** : que voit-on sans réseau ? Bandeau, données en cache datées, actions
  d'écriture désactivées ou mises en file. Sur un réseau 3G, « connecté » ne veut pas dire « joignable » :
  délai d'attente traité comme une déconnexion.
- Rafraîchissement par tirage, pagination ou chargement au défilement des longues listes.
- Confirmation des actions destructrices, ou « Annuler » dans le message du bas.

## Confort et perception

- Animations courtes et utiles ; elles respectent le réglage « réduire les animations »
  (`MediaQuery.disableAnimations` sur Android, `reduceMotion` sur iOS, `prefers-reduced-motion` sur le
  web).
- Retour haptique léger sur les actions qui comptent.
- Mode sombre : à dessiner dans la maquette avant de le coder ; contrastes AA dans les deux thèmes.
- Formulaires : type de clavier, remplissage automatique (`autofillHints`, `autocomplete`), validation au
  fil de la saisie, bouton principal visible au-dessus du clavier.

## Accessibilité (plancher, même si personne ne l'a demandée)

- Lecteurs d'écran (TalkBack, VoiceOver) : libellé de chaque icône et bouton ; un squelette annonce
  « chargement » une fois, pas chaque os.
- Texte agrandi à 200 % sans texte coupé ; cibles tactiles de 48 dp (44 pt sur iOS) ; contrastes AA ;
  navigation au clavier et focus visible sur le web.

## Langues et formats

- Tous les textes externalisés, pluriels compris ; dates, heures, nombres et montants formatés selon la
  langue ; fuseaux horaires ; montants en entiers dans la plus petite unité de la devise.

## Performance

- Appareils d'entrée de gamme et réseau lent comme cible de test, pas le poste du développeur.
- Images redimensionnées et compressées à l'envoi, tailles adaptées à l'affichage, cache des images.
- Poids du bundle web, temps de démarrage de l'appli, requêtes en cascade.

## Cache

- Cache HTTP de l'API : `ETag` ou `Last-Modified` pour revalider sans renvoyer le corps ; `private` et
  `Vary: Authorization` pour toute réponse liée à un compte ; `public` seulement pour ce qui est public
  pour tout le monde (un cache partagé qui garde une réponse personnelle la sert à d'autres).
- Cache local d'une appli : effacé à la déconnexion, au changement de compte, à la perte d'un accès et à
  la suppression du compte ; sauvegarde du système (Android `allowBackup`) désactivée si des données
  sensibles y sont.
- Invalidation : qui vide quoi quand une donnée change ou devient privée.

## Sécurité

- Contrôle d'accès objet par objet sur chaque route (un identifiant deviné ne donne rien) : tests d'accès
  croisés entre deux comptes.
- Limites de débit sur connexion, inscription, réinitialisation, recherche d'utilisateurs, codes.
- En-têtes : HSTS, CSP complète (pas seulement `frame-ancestors`), `X-Content-Type-Options`,
  `Referrer-Policy`, `Permissions-Policy`.
- Jetons : durée courte, rotation, révocation à la réinitialisation du mot de passe ; stockage sûr sur
  mobile.
- Mobile : pas de trafic en clair, code de release minifié, liens profonds validés, pas de secret dans
  le binaire.
- Journaux sans données personnelles ni secrets ; erreurs remontées aux administrateurs.
- Secrets et dépendances vulnérables contrôlés par `make check-security` (`securite-check.md`).
- Image Docker : utilisateur non root, image de base épinglée.

## Données personnelles

- Collecte minimale, politique de confidentialité publiée avant les premiers utilisateurs, suppression
  du compte qui supprime vraiment (fichiers compris), mesure d'audience sans suivi individuel.

## Exploitation

- Sauvegardes **et restauration essayée** ; alerte en cas d'échec.
- Santé de chaque service, erreurs envoyées aux administrateurs, plantages de l'appli remontés.
- E-mails : SPF, DKIM, DMARC, hors des indésirables.
- Migrations sans perte ; déploiement vérifié après chaque poussée.

## Diffusion

- Aperçu d'un lien partagé (titre, image, description) sans donnée privée ; plan du site et robots.
- Fiche de store : captures, textes, déclarations de confidentialité, raisons des permissions demandées.
