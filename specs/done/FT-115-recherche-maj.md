---
id: FT-115
title: "Desktop Windows : recherche de mise à jour"
status: done
priority: high
assigned_to: "Matéo"
assigned_agent: "Claude"
depends_on: [FT-083, FT-110]
evolves: "FT-110"
created: 2026-12-10
updated: 2026-12-10
started: 2026-12-10
completed: 2026-12-10
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-115 — Desktop Windows : recherche de mise à jour

## Contexte

Ceux qui installent la version Windows (pour l'upscale) ne reçoivent plus
les nouveautés : rien ne leur dit qu'une version plus récente existe. Le
web est toujours à jour, le mobile n'est pas concerné.

Les versions sont publiées en Releases GitHub par le workflow « Windows
release » sur un tag `v<version>` (FT-083, FT-110). La dernière version
normale se lit sans clé :
`https://api.github.com/repos/MateoTh/proxyForge/releases/latest`
(champ `tag_name`, 60 requêtes par heure et par adresse IP). L'installeur a
un nom fixe (FT-110).

## Objectif

L'app desktop Windows cherche une nouvelle version au lancement puis une
fois par jour, et affiche un message avec un lien vers l'installeur quand
il y en a une. Elle ne télécharge et n'installe rien elle-même.

## Décisions de Matéo (2026-12-10)

1. **Exception réseau confirmée.** La règle « seul service réseau :
   Scryfall » reçoit une exception : l'app desktop Windows envoie une
   requête GET anonyme à `api.github.com` (`releases/latest` de
   `MateoTh/proxyForge`), pour la recherche de version et rien d'autre. Le
   lien du message est ouvert par le navigateur de l'utilisateur.
2. **Affichage : un bandeau en haut de la fenêtre**, fait avec le composant
   existant `InlineNotice`, sans maquette. L'interprétation est décrite au
   § Contrat UI. Aucun fichier de l'accueil n'est touché (chantier FT-114 en
   parallèle).
3. **Fréquence : au lancement, puis toutes les 24 h** tant que l'app reste
   ouverte.
4. **Fermer pour cette version.** Une croix ferme le message ; la version
   ignorée est mémorisée, le message revient à la version suivante. Pas de
   réglage pour désactiver la recherche.
5. **macOS : ne rien faire.** Aucune recherche, aucun message.
6. **Numéro FT-115**, et exception « trois specs actives » : FT-083 (essai
   Windows en attente), FT-114 (sélecteur, branche `ft/selecteur-jeu`) et
   FT-115 coexistent dans `specs/active`.

## Périmètre

- **Dedans** : un nouveau dossier `lib/features/update/` ; un point de
  branchement dans `lib/main.dart` (racine desktop) ; `AGENTS.md` (ligne
  « service réseau ») et `agents/architecture/overview.md`.
- **Dehors** : le web, le mobile, macOS, Linux ; le téléchargement et
  l'installation automatiques ; un réglage pour désactiver la recherche ;
  les notes de version dans l'app ; `pubspec.yaml` (aucune dépendance
  ajoutée) ; l'accueil, sa barre et les fichiers liés aux jeux.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-115-recherche-maj.md` | Source de vérité |
| 2 | Demande produit | Brief de Matéo du 2026-12-10 et ses six décisions | Intention |
| 3 | UX | Charte `refs/maquette/forge-1-charte.dc.html`, composant `InlineNotice` (FT-092) | Pas de maquette propre : interprétation ci-dessous |

## Référence design canonique

Pas de maquette (décision 2). Le bandeau réutilise `InlineNotice` (ligne
de message à icône, `refs/maquette` page 2, R2 et X1) et les jetons de la
charte Forge.

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Bandeau de mise à jour | Toute largeur desktop | `InlineNotice` avec action + charte Forge | Interprétation de l'agent, validée avec la spec |

## Contrat UI / copy / responsive

| Élément | Contrat |
|---------|---------|
| Place | Au-dessus de la page desktop, sur toute la largeur de la fenêtre. La page occupe le reste : elle descend de 40 quand le bandeau est là, rien n'est recouvert. |
| Forme | Hauteur 40, fond `sf`, filet bas de 1 en `bd`, marges horizontales 24 ; **80 à gauche sous macOS** (la barre de titre est transparente, FT-039 : les pastilles de la fenêtre sont dans le bandeau ; même valeur que `WebAppBar.macPadLeft`). Rayon 0, pas d'ombre. |
| Message | `InlineNotice` avec action : icône alerte 16 en `wa`, texte « **proxyforge 0.1.3 est disponible** » (le numéro est celui de la version trouvée, sans « v »), « · », lien souligné « **Télécharger** ». |
| Croix | À droite, icône `ForgeIcons.x` 16 en `fg3`, zone de clic 32 × 32, info-bulle et sémantique « Ignorer cette version ». |
| Clic sur « Télécharger » | Ouvre le lien de l'installeur dans le navigateur par défaut. Le bandeau reste. |
| Clic sur la croix | Le bandeau disparaît ; la version est mémorisée comme ignorée. |
| Absence | Aucune version plus récente, version ignorée, recherche en échec ou pas encore finie : pas de bandeau, pas d'espace réservé. |
| Étroitesse | Le texte rétrécit plutôt que d'être coupé (comportement de `InlineNotice`). |
| Clés | `UpdateKeys.banner`, `UpdateKeys.notice` (la ligne `InlineNotice`), `UpdateKeys.dismiss`. |

Lien : `https://github.com/MateoTh/proxyForge/releases/latest/download/proxyforge-windows-setup.exe`
(même valeur que `windowsDownloadUrl` de FT-110 ; un test vérifie l'égalité).

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| « Mettre à jour », « Installer » | L'app n'installe rien | « Télécharger » |
| Tout message d'erreur de recherche | Échec silencieux | Rien |

## Invariants de cohérence

- Le démarrage n'attend jamais la recherche : la première image s'affiche
  avant toute réponse.
- Aucun échec de recherche n'est visible ni ne lève d'exception.
- macOS, Linux, le web et le mobile n'envoient aucune requête à GitHub.
- L'app n'appelle que Scryfall (et les sources d'images déjà arbitrées),
  plus cette seule requête GitHub.
- Aucune dépendance ajoutée.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| Plateforme | racine | Windows desktop | Recherche active | `update_platform_test` |
| Plateforme | racine | macOS, Linux, web, iOS, Android | Aucune recherche, aucun bandeau | `update_platform_test` |
| Plateforme | essai | `--dart-define=PROXYFORGE_FORCE_UPDATE_CHECK=true` | Recherche active sur desktop non Windows, pour l'essai réel depuis le Mac ; jamais dans une version publiée | `update_platform_test` |
| Version | format | `1.2.3`, `v1.2.3` | Trois entiers comparés nombre par nombre (`0.1.10` > `0.1.9`) | `app_version_test` |
| Version | format | suffixe de build `1.2.3+4` | Le suffixe est ignoré | `app_version_test` |
| Version | format | autre (`v1.2`, `1.2.3-beta`, `latest`, vide) | Mal formé : pas de mise à jour | `app_version_test` |
| Version locale | format | mal formée (`—`) | Pas de mise à jour | `update_checker_test` |
| Comparaison | distante > locale | | Mise à jour disponible | `update_checker_test` |
| Comparaison | distante = locale | | Rien | `update_checker_test` |
| Comparaison | distante < locale | | Rien | `update_checker_test` |
| Réponse GitHub | `prerelease: true` ou `draft: true` | | Ignorée : rien | `github_release_source_test` |
| Réponse GitHub | statut ≠ 200 (403 limite, 404, 5xx) | | Rien | `github_release_source_test` |
| Réponse GitHub | JSON invalide, pas un objet, `tag_name` absent ou non texte | | Rien | `github_release_source_test` |
| Réseau | exception (hors ligne), délai de 10 s dépassé | | Rien | `github_release_source_test` |
| Version ignorée | = version trouvée | | Pas de bandeau | `update_cubit_test` |
| Version ignorée | < version trouvée | | Bandeau | `update_cubit_test` |

## Persistance / offline

| Flux | Stockage | Succès | Échec | Notes |
|------|----------|--------|-------|-------|
| Version ignorée | `update.json` dans le dossier de support de l'app (`{"dismissed":"0.1.3"}`), à côté de `settings.json` | Lue au lancement, écrite au clic sur la croix | Lecture impossible ou contenu invalide : aucune version ignorée. Écriture impossible : le bandeau disparaît pour la session, sans message | Fichier à part : `settings.json` et `ForgeCubit` ne sont pas touchés |
| Hors ligne | — | — | Pas de bandeau ; nouvelle tentative 24 h plus tard ou au prochain lancement | Rien n'est mis en cache |

## Critères d'acceptation

- [x] AC-1 Comparaison : `0.1.10` est plus récent que `0.1.9` ; `v` et
      `+build` sont acceptés ; un tag mal formé ne donne jamais de mise à
      jour.
- [x] AC-2 Recherche : version distante plus récente → mise à jour
      disponible ; identique ou plus ancienne → rien.
- [x] AC-3 Source GitHub : une requête GET sur l'URL `releases/latest`,
      client HTTP injecté ; pré-version, brouillon, statut ≠ 200, réponse
      inattendue, hors ligne et délai dépassé → rien, sans exception.
- [x] AC-4 Fréquence : une recherche au lancement, puis une toutes les
      24 h ; plus aucune après la fermeture.
- [x] AC-5 Bandeau : affiché avec « proxyforge X.Y.Z est disponible » et
      « Télécharger » quand une mise à jour est disponible ; absent sinon,
      sans espace réservé.
- [x] AC-6 « Télécharger » ouvre le lien de l'installeur (lanceur simulé) ;
      le lien est égal à `windowsDownloadUrl`.
- [x] AC-7 Croix : le bandeau disparaît, la version est mémorisée ; au
      lancement suivant elle reste ignorée ; une version encore plus
      récente réaffiche le bandeau.
- [x] AC-8 Plateformes : recherche active sous Windows seulement (et avec
      l'option d'essai) ; sur macOS, aucune requête et aucun bandeau.
- [x] AC-9 Démarrage : `runApp` n'attend pas la recherche ; une source qui
      ne répond jamais ne bloque rien.
- [x] AC-10 Essai réel : app construite en version `0.1.0` avec l'option
      d'essai, bandeau « proxyforge 0.1.2 est disponible » (ou la dernière
      Release du jour), clic qui ouvre le lien, croix qui tient au
      relancement. Capture dans `refs/recherche-maj/qa/`.
- [x] AC-11 Qualité : format ; analyse sans nouvel avertissement ; suite
      verte (hors « AC-7 Kill », déjà rouge sur `main`).

## Cible de convergence

### Architecture cible

```
lib/features/update/
├── domain/
│   ├── app_version.dart            # analyse et comparaison
│   ├── update_checker.dart         # version distante > locale ?
│   └── ports/
│       ├── release_source.dart     # Future<String?> latestTag()
│       ├── dismissed_version_store.dart
│       └── url_opener.dart
├── data/
│   ├── github_release_source.dart  # http.Client injecté, délai 10 s
│   ├── json_dismissed_version_store.dart
│   └── process_url_opener.dart     # rundll32 url.dll,FileProtocolHandler (Windows), open (macOS)
├── presentation/
│   ├── update_cubit.dart           # start(), dismiss(), minuterie 24 h
│   ├── update_banner.dart          # bandeau + enfant
│   └── update_keys.dart
└── update_root.dart                # activation par plateforme + câblage
```

Branchement : dans `lib/main.dart`, la racine desktop passe
`home: updateHome(child: const ForgePage())`, qui rend la page seule quand
la recherche est inactive.

### Reliquats / dépréciations

- Les versions 0.1.0 à 0.1.2 déjà installées n'ont pas ce code : elles ne
  préviendront jamais leurs utilisateurs.

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| 1 | domaine | `lib/features/update/domain/app_version.dart` | Nouveau |
| 2 | domaine | `lib/features/update/domain/update_checker.dart`, `ports/*` | Nouveau |
| 3 | données | `lib/features/update/data/github_release_source.dart` | Nouveau |
| 7 | données | `lib/features/update/data/json_dismissed_version_store.dart` | Nouveau |
| 6 | données | `lib/features/update/data/process_url_opener.dart` | Nouveau |
| 4, 7 | présentation | `lib/features/update/presentation/update_cubit.dart` | Nouveau |
| 5, 6, 7 | présentation | `lib/features/update/presentation/update_banner.dart`, `update_keys.dart` | Nouveau |
| 8, 9 | racine | `lib/features/update/update_root.dart` | Nouveau |
| 8, 9 | racine | `lib/main.dart` | Une ligne : `home:` de la racine desktop |
| — | docs | `AGENTS.md`, `agents/architecture/overview.md` | Exception réseau, nouveau dossier |

## Précédents réutilisés

| Mécanisme | Précédent | Réutilisé tel quel / étendu / aucun |
|-----------|-----------|--------------------------------------|
| Ligne de message avec lien | `widgets/inline_notice.dart` | Tel quel |
| Lancement de processus injecté | `data/process_file_revealer.dart` (`ProcessRun`) | Même forme, nouveau fichier |
| Fichier JSON dans le dossier de support | `data/json_settings_store.dart` | Même forme, nouveau fichier |
| Client HTTP injecté | `data/magic/http_scryfall_gateway.dart` | Même forme |
| Lien de l'installeur | `web_formats.dart` (`windowsDownloadUrl`, FT-110) | Valeur recopiée, égalité testée |
| Script de référence | `proxyforge.py` | Aucun : le script n'a pas de recherche de mise à jour (ajout, pas un écart) |

## Scénarios BDD de cadrage

### Couche domaine

```gherkin
Feature: Recherche de mise à jour

  Scenario: AC-1 - 0.1.10 est plus récent que 0.1.9
    Given la version locale 0.1.9
    When la dernière version publiée est v0.1.10
    Then une mise à jour 0.1.10 est disponible

  Scenario: AC-1 - tag mal formé
    Given la version locale 0.1.2
    When la dernière version publiée est "nightly"
    Then aucune mise à jour n'est disponible

  Scenario: AC-2 - version identique
    Given la version locale 0.1.2
    When la dernière version publiée est v0.1.2
    Then aucune mise à jour n'est disponible

  Scenario: AC-2 - version locale plus récente
    Given la version locale 0.2.0
    When la dernière version publiée est v0.1.2
    Then aucune mise à jour n'est disponible

  Scenario: AC-3 - pré-version ignorée
    Given GitHub répond avec une version marquée prerelease
    When l'app cherche une mise à jour
    Then aucune mise à jour n'est disponible

  Scenario: AC-3 - hors ligne
    Given le client HTTP lève une erreur de connexion
    When l'app cherche une mise à jour
    Then aucune mise à jour n'est disponible et aucune exception ne sort

  Scenario: AC-3 - limite atteinte
    Given GitHub répond 403
    When l'app cherche une mise à jour
    Then aucune mise à jour n'est disponible
```

### Couche présentation

```gherkin
Feature: Bandeau de mise à jour

  Scenario: AC-4 - au lancement puis toutes les 24 h
    Given une app Windows lancée
    When 48 heures passent
    Then trois recherches ont eu lieu

  Scenario: AC-5 - bandeau affiché
    Given une mise à jour 0.1.3 disponible
    Then le bandeau dit « proxyforge 0.1.3 est disponible » avec « Télécharger »

  Scenario: AC-5 - pas de bandeau
    Given aucune mise à jour disponible
    Then la page occupe toute la fenêtre, sans bandeau

  Scenario: AC-6 - télécharger
    Given le bandeau affiché
    When je clique sur « Télécharger »
    Then le lien de l'installeur est ouvert

  Scenario: AC-7 - ignorer cette version
    Given le bandeau affiché pour 0.1.3
    When je clique sur la croix
    Then le bandeau disparaît et 0.1.3 est mémorisée
    And au lancement suivant, 0.1.3 ne fait pas de bandeau
    And 0.1.4 en fait un

  Scenario: AC-8 - macOS
    Given une app macOS
    Then aucune requête n'est envoyée et la page est rendue seule

  Scenario: AC-9 - source muette
    Given une source qui ne répond jamais
    When l'app démarre
    Then la page est affichée, sans bandeau
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `app_version.dart` | domaine | `test/features/update/domain/app_version_test.dart` | AC-1, formats |
| `update_checker.dart` | domaine | `test/features/update/domain/update_checker_test.dart` | AC-1, AC-2, version locale mal formée |
| `github_release_source.dart` | données | `test/features/update/data/github_release_source_test.dart` | AC-3 (`MockClient` de `package:http/testing.dart`) |
| `json_dismissed_version_store.dart` | données | `test/features/update/data/json_dismissed_version_store_test.dart` | AC-7, fichier absent ou invalide |
| `process_url_opener.dart` | données | `test/features/update/data/process_url_opener_test.dart` | AC-6, commande par plateforme |
| `update_cubit.dart` | présentation | `test/features/update/presentation/update_cubit_test.dart` | AC-4 (`fake_async`), AC-7, AC-9 |
| `update_banner.dart` | présentation | `test/features/update/presentation/update_banner_test.dart` | AC-5, AC-6, AC-7 |
| `update_root.dart` | racine | `test/features/update/update_platform_test.dart` | AC-8, lien = `windowsDownloadUrl` |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|------------|---------------|-----------------|------|---------|
| 1 | — | AC-1 × 2 | `app_version_test`, `update_checker_test` | `app_version.dart` | `flutter test` |
| 2 | — | AC-2 × 2 | `update_checker_test` | `update_checker.dart` | `flutter test` |
| 3 | — | AC-3 × 3 | `github_release_source_test` | `github_release_source.dart` | `flutter test` |
| 4 | — | AC-4 | `update_cubit_test` | `update_cubit.dart` | `flutter test` |
| 5 | Message, Absence | AC-5 × 2 | `update_banner_test` | `update_banner.dart` | `flutter test`, capture |
| 6 | Clic « Télécharger » | AC-6 | `update_banner_test`, `process_url_opener_test`, `update_platform_test` | `process_url_opener.dart` | `flutter test`, essai réel |
| 7 | Croix | AC-7 | `update_cubit_test`, `json_dismissed_version_store_test`, `update_banner_test` | `update_cubit.dart`, magasin | `flutter test`, essai réel |
| 8 | — | AC-8 | `update_platform_test` | `update_root.dart` | `flutter test` |
| 9 | — | AC-9 | `update_cubit_test` | `main.dart`, `update_root.dart` | `flutter test`, essai réel |
| 10 | Tout | — | — | — | Capture `refs/recherche-maj/qa/` |
| 11 | — | — | — | — | Sorties collées |

## Arbitrages de l'agent (validés par Matéo le 2026-12-10, « Oui, valide »)

1. **Bandeau posé dans `home`**, pas dans `MaterialApp.builder` : une seule
   ligne changée dans `main.dart`, `app.dart` (partagé avec le web et le
   mobile) n'est pas touché. Les dialogues passent par-dessus le bandeau.
2. **Icône alerte en `wa`** : c'est l'icône de `InlineNotice`, gardée telle
   quelle faute de maquette.
3. **Lien = l'installeur direct** (pas la page de la Release) : c'est le
   défaut du brief.
4. **Ouverture du lien sous Windows par
   `rundll32 url.dll,FileProtocolHandler <lien>`** : ouvre le navigateur
   par défaut sans dépendance (`url_launcher` écarté).
5. **Fichier `update.json` à part** plutôt qu'un champ de `settings.json` :
   aucun fichier existant de `forge` n'est modifié.
6. **Option d'essai `PROXYFORGE_FORCE_UPDATE_CHECK`** : sans elle, l'essai
   réel est impossible depuis le Mac puisque macOS ne cherche rien.
7. **Pas de nouvelle tentative rapprochée après un échec** : la suivante
   est celle des 24 h ou du prochain lancement.

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-12-10 | Clé `UpdateKeys.download` sur le lien | `UpdateKeys.notice` sur la ligne : `InlineNotice` ne prend pas de clé pour son lien, réutilisé tel quel ; les tests touchent « Télécharger » par son texte | Contrat UI, `update_keys.dart`, `update_banner_test` |
| 2026-12-10 | Marge gauche de 24 partout | Retour de Matéo sur l'app 0.1.0 : sous macOS le message passait sous les pastilles de la fenêtre ; marge gauche de 80 sous macOS | Contrat UI, `update_banner.dart`, `update_banner_test`, capture `bandeau-1280-macos-light.png` |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Essai sous Windows réel (ouverture du lien par `rundll32`) | Test de la commande + essai sur macOS avec l'option d'essai | Essai par un testeur Windows avec la prochaine version | |
| Capture de la fenêtre de l'app native : refusée (`screencapture -l` : « could not create image from window », pas d'autorisation d'enregistrement d'écran pour le shell) ; pas de contrôle de l'écran dans la session de l'agent | Captures du bandeau au-dessus de la vraie `ForgePage` (`tool/qa/ft115_bandeau_captures_test.dart`) + recherche réelle contre GitHub (`tool/qa/ft115_live_check.dart`) | Matéo regarde l'app 0.1.0 lancée : bandeau, clic « Télécharger », croix, relancement | |

## Validation finale / preuves

- [x] `dart format` (fichiers du chantier)
- [x] `flutter analyze` : 158 points, aucune erreur ni avertissement ; les fichiers FT-115 n'ont que l'info `material.dart` déprécié, présente dans tout le dépôt
- [x] `flutter test` : 1974 verts, 1 rouge (`process_upscale_runner_test.dart: AC-7 - Kill`, déjà rouge sur `main`) ; `test/features/update` : 78 verts
- [x] Design : interprétation `InlineNotice` validée par Matéo sur l'app 0.1.0 (après le correctif des pastilles macOS)
- [x] QA exécutée ; verdict GO de Matéo le 2026-12-10

### Preuves

Recherche réelle (`dart run tool/qa/ft115_live_check.dart <version>`, 2026-12-10) :

```
GET https://api.github.com/repos/MateoTh/proxyForge/releases/latest
tag publié : v0.1.2
version locale : 0.1.0
bandeau : « proxyforge 0.1.2 est disponible »

tag publié : v0.1.2 / version locale : 0.1.2 → pas de bandeau
tag publié : v0.1.2 / version locale : 0.2.0 → pas de bandeau
```

App réelle : `flutter build macos --debug --build-name=0.1.0
--dart-define=PROXYFORGE_FORCE_UPDATE_CHECK=true` → `CFBundleShortVersionString`
= `0.1.0`, lancée ; capture de fenêtre impossible (voir dettes).

Captures du bandeau au-dessus de la page desktop :
`refs/recherche-maj/qa/bandeau-{1280,960,720}-{light,dark}.png`.

### Point signalé (hors périmètre, accueil en chantier FT-114)

Sous Windows, la phrase de l'accueil « seul Scryfall est contacté » n'est
plus tout à fait exacte (GitHub est interrogé pour la version). À trancher
par Matéo, sans toucher l'accueil pendant FT-114.

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-12-10 | NO GO (Matéo) | Sous macOS, le message passait sous les pastilles de la fenêtre | 2a140ca |
| 2026-12-10 | **GO** (Matéo, « GO, clôture ») | — ; la croix a tenu au relancement de l'app réelle (`update.json` = `{"dismissed":"0.1.2"}`) | e90cdb6 |

## Hors scope

Téléchargement et installation automatiques ; réglage pour désactiver la
recherche ; notes de version ; macOS ; fusion, push, tag et mise en ligne
(sur le mot de Matéo seulement).

## Artefacts temporaires

- `refs/recherche-maj/qa/` : captures du bandeau, **gardées** — elles tiennent lieu de référence visuelle (pas de maquette).
