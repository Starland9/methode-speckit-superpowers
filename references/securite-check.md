# Sécurité dans `make check`

Règle par défaut du porteur : **rouge sur grave, exceptions datées, rapport pour le reste.**
- Rouge : un secret dans le dépôt ou son historique ; une vulnérabilité de dépendance grave (HIGH,
  CRITICAL) ou de gravité inconnue.
- Exception : une faille sans correctif disponible (ou un faux positif) s'accepte dans un fichier
  versionné, avec sa raison et une date de fin. Passé la date, elle redevient rouge.
- Rapport : gravité faible ou moyenne, listée sans bloquer.

## Outils (vérifiés le 2026-12-12)

| Outil | Rôle | Notes |
|---|---|---|
| gitleaks 8.30.1 | secrets dans l'historique git | `gitleaks git --redact --no-banner .` rend 1 sur une fuite, 0 sinon. `detect`/`protect` sont dépréciés. Le mainteneur annonce un successeur (Betterleaks) : surveille. |
| osv-scanner v2 | dépendances vulnérables (uv/pip, pnpm/npm, pubspec, …) | `osv-scanner scan source -r --config=osv-scanner.toml --format=json .` ; d'après une source tierce, rend 1 si des vulnérabilités sont trouvées et 128 si aucun lockfile (à confirmer au premier essai). **Pas de seuil de gravité natif** : le tri passe par `osv-gate.py`. |

Installe-les depuis le binaire de release officiel (version épinglée, somme de contrôle vérifiée), avec
l'accord du porteur. Teste la cible une fois sur un lockfile volontairement vulnérable avant de t'y fier
(la structure JSON réelle doit contenir les champs que `osv-gate.py` lit).

## Cible Makefile

Copie `scripts/osv-gate.py` du skill dans le dépôt (ex. `scripts/osv-gate.py`) : le Makefile ne doit pas
dépendre de `~/.claude`.

```make
check-security:
	@mkdir -p .security-reports
	gitleaks git --redact --no-banner .
	@osv-scanner scan source -r --config=osv-scanner.toml --format=json . > .security-reports/osv.json; \
	  rc=$$?; if [ $$rc -ne 0 ] && [ $$rc -ne 1 ] && [ $$rc -ne 128 ]; then \
	    echo "osv-scanner a échoué (code $$rc)"; exit $$rc; fi
	python3 scripts/osv-gate.py .security-reports/osv.json
```

`make check` appelle `check-security`. `.security-reports/` est dans `.gitignore`.

## Fichiers d'exceptions

`osv-scanner.toml` à la racine. Avec `--config`, il vaut pour tous les lockfiles ; sans, chaque
`osv-scanner.toml` ne vaut que pour son propre dossier.

```toml
[[IgnoredVulns]]
id = "GHSA-xxxx-xxxx-xxxx"
effectiveUntil = 2027-03-01          # pas `ignoreUntil` (déprécié)
reason = "Pas de correctif publié ; fonction vulnérable non appelée (vérifié le 2026-12-12)."
```

`.gitleaksignore` à la racine : une empreinte par ligne (lue dans le rapport JSON de gitleaks, champ
`Fingerprint`, forme `commit:fichier:règle:ligne`), précédée d'un commentaire `#` daté (vérifié).

```text
# faux positif : jeton d'exemple de la doc, accepté le 2026-12-12, revoir le 2027-03-01
422b346de56e063a58470c1ca4979963ce623f3f:docs/exemple.md:github-pat:12
```

gitleaks n'a pas de date d'expiration : la date du commentaire sert à la revue de fin de phase. Un
**vrai** secret trouvé ne s'ignore pas : il se révoque, se remplace, puis on nettoie l'historique avec
l'accord du porteur.

## Au-delà de `make check` (à la demande, pas à chaque fois)

- `security-guidance` (plugin) : relit chaque modification et chaque fin de tour.
- `claude-security` (plugin) : audit complet du dépôt et modèle de menaces, ponctuel. Il lance une
  équipe d'agents, donc il dépasse la limite de 2 : accord du porteur au moment du scan.
- Trail of Bits : `insecure-defaults` (configurations qui échouent en ouvert), `static-analysis`
  (semgrep et CodeQL en local), `sharp-edges`, `supply-chain-risk-auditor`.
- `vgv-static-security` pour Flutter (MASVS, stockage, réseau, journaux).
- Analyses de fin de feature, sur ce qui tourne en local : ZAP baseline contre la pile de dev, MobSF
  sur l'APK de release, trivy (version épinglée : l'écosystème a été compromis en mars 2026) sur les
  images Docker. Jamais contre la production sans accord du porteur.
