---
id: FT-135
title: "Desktop Windows : mise à jour en un clic (l'app télécharge l'installeur, le vérifie, le lance en silencieux et redémarre)"
status: draft
priority: high
assigned_to: "Matéo"
assigned_agent: "claude"
depends_on: [FT-083, FT-110, FT-115, FT-130]
evolves: "FT-115 (bandeau de mise à jour : le lien « Télécharger » devient une mise à jour faite par l'app)"
created: 2026-12-21
updated: 2026-12-21
started: 2026-12-21
completed:
sdd_pipeline: proxyforge-sdd
phase: P1
---

# FT-135 — Desktop Windows : mise à jour en un clic

> **Brouillon.** Huit questions attendent Matéo (§ Questions). Le contrat UI
> attend une maquette Claude Design (Q1, prompt prêt dans
> `refs/maj-windows/PROMPT-CLAUDE-DESIGN-maj-windows.md`). Aucun test,
> aucun code tant que la spec n'est pas figée.

## Contexte

Depuis FT-115 (v0.1.3), l'app Windows cherche une nouvelle version au
lancement puis toutes les 24 h, et affiche un bandeau « proxyforge X.Y.Z est
disponible · Télécharger ». Le lien ouvre l'installeur dans le navigateur ;
l'utilisateur doit l'enregistrer, le lancer, passer l'alerte SmartScreen,
suivre l'assistant, puis relancer l'app. Matéo (2026-12-21) : « ça n'est pas
une mise à jour, on se contente d'écraser ». Il veut un bouton, et l'app se
met à jour puis redémarre.

### Existant lu sur `main` (9e5a787, 2026-12-21)

- `lib/features/update/` (FT-115) : `UpdateChecker` compare le `tag_name` de
  `releases/latest` (API GitHub, sans clé) à `appVersion` ; `UpdateCubit`
  (état : la version à annoncer ou `null`), minuterie 24 h, version ignorée
  dans `update.json` (dossier de support) ; `UpdateBanner` (h 40,
  `InlineNotice`, croix « Ignorer cette version ») ; `ProcessUrlOpener`
  (`rundll32 url.dll,FileProtocolHandler`). Actif sous Windows seulement
  (FT-115, décision 5 : rien sur macOS, ni web ni mobile — **gardé**).
- Textes du bandeau en français et en anglais depuis FT-130
  (`SettingsStrings.updateAvailableLabel`, `updateDownloadLabel`,
  `updateDismissLabel`).
- Installeur `windows/installer/proxyforge.iss` (Inno Setup 6) : par
  utilisateur (`PrivilegesRequired=lowest`, `{autopf}` =
  `%LOCALAPPDATA%\Programs\proxyforge`, pas d'invite UAC), `AppId` fixe
  (remplacement sur place), `CloseApplications=yes`, **non signé**. Il
  efface `{app}\data\flutter_assets` et `{app}\engine` avant de copier.
  L'entrée `[Run]` qui relance l'app porte `postinstall skipifsilent` :
  **aucune relance après une installation silencieuse.**
- Publication : `.github/workflows/windows-release.yml` sur tag
  `v<version>` = version de `pubspec.yaml` ; la Release porte
  `proxyforge-<v>-windows-setup.exe`, la même sous le nom fixe
  `proxyforge-windows-setup.exe` (FT-110) et `proxyforge-<v>-windows.zip`.
- **Empreinte déjà publiée par GitHub** (lu le 2026-12-21 sur l'API publique,
  Release `v0.1.8`) : chaque fichier de `releases/latest` porte un champ
  `digest` (`sha256:b11e959b…6097f` pour l'installeur de 57 096 719 octets),
  calculé par GitHub au dépôt du fichier. La réponse que FT-115 lit déjà le
  contient : aucune requête de plus pour l'obtenir.
- Réglages (`settings.json`), version ignorée (`update.json`), Mes designs et
  caches sont dans les dossiers utilisateur (`path_provider`), hors du
  dossier du programme ; la place de la fenêtre est dans
  `HKCU\Software\proxyforge` (FT-120), gardée par une mise à jour.
  **Déduction** : l'installeur ne les touche pas. **À prouver sous Windows.**
- Le deck en cours (decklist, choix de l'Aperçu) n'est écrit nulle part
  entre deux lancements (lu dans `lib/features/forge/data/`, **déduction** :
  aucun magasin de session). Redémarrer l'app le perd, sauf export `.zip`
  (FT-121). D'où Q4.
- La forge a cinq phases (`ForgePhase.idle`, `running`, `done`, `failed`,
  `preview`) : l'app sait si une planche est en génération.

## Décision de Matéo (2026-12-21, à ne pas rouvrir)

**Installeur silencieux.** L'app télécharge elle-même l'installeur, vérifie
le fichier, le lance en silencieux, se ferme, et l'installeur la relance.
Écartés : bibliothèque de mise à jour (`auto_updater` / WinSparkle),
Microsoft Store.

## Questions pour Matéo

Chaque question porte une recommandation. Rien n'est codé avant les
réponses.

### Q1 — Les états du bandeau (maquette)

Le bandeau passe de un état (« disponible ») à cinq ou six. C'est un
changement d'écran : design-freeze exige une maquette figée avant le code.
**Ce qu'il faut demander à Claude Design** : le prompt est prêt dans
`refs/maj-windows/PROMPT-CLAUDE-DESIGN-maj-windows.md`, à envoyer dans le
projet Claude Design de la maquette Forge (`refs/maquette`). Il demande, en
clair et en sombre, à 1280 × 720 et à la largeur minimale 800, en français
et en anglais :

| État | Quand | Ce qu'il montre (proposé) |
|------|-------|---------------------------|
| E1 Disponible | Version trouvée (FT-115) | « proxyforge 0.1.9 est disponible · **Mettre à jour** », croix « Ignorer cette version » |
| E2 Téléchargement | Après le clic | « Téléchargement de proxyforge 0.1.9… 42 % » + barre fine, « Annuler » |
| E3 Prêt | Fichier téléchargé et vérifié | « proxyforge 0.1.9 est prêt · **Redémarrer** » (et la variante bloquée de Q4) |
| E4 Échec | Téléchargement coupé, empreinte fausse, installeur non lancé | « La mise à jour n'a pas abouti · Réessayer · Télécharger l'installeur » |
| E5 Échec constaté au lancement | L'app redémarre encore dans l'ancienne version | « La mise à jour vers 0.1.9 n'a pas abouti · Réessayer · Télécharger l'installeur » |
| E6 Faite (optionnel) | Premier lancement de la nouvelle version | « proxyforge est à jour (0.1.9) », se ferme seul ou à la croix |
| E0 Portable | Version `.zip` (Q5) | Inchangé : bandeau FT-115 avec « Télécharger » |

**Recommandation** : envoyer le prompt tel quel ; garder E6 (sinon
l'utilisateur ne sait pas si la mise à jour a eu lieu) ; pas de fenêtre ni de
dialogue, tout tient dans le bandeau de 40.

### Q2 — Vérification du fichier téléchargé

**Recommandation** : empreinte **SHA-256 lue dans le champ `digest`** de
l'installeur versionné `proxyforge-<v>-windows-setup.exe`, dans la même
réponse `releases/latest` que la recherche, plus la taille (`size`). L'app
télécharge l'URL de ce fichier (pas le lien `latest/download`, qui peut
changer entre la recherche et le téléchargement), calcule le SHA-256 en
écrivant, et compare.

- Empreinte ou taille fausse : le fichier est effacé, **jamais lancé** ;
  état E4 ; « Réessayer » retélécharge ; le lien manuel reste proposé.
- Champ `digest` absent ou illisible (ancienne Release, API changée) :
  **pas de mise à jour automatique**, le bandeau reste celui de FT-115
  (« Télécharger » ouvre le navigateur). On ne lance jamais un fichier non
  vérifié.
- Variante écartée sauf avis contraire : publier en plus un fichier
  `…-setup.exe.sha256` par le workflow. Même niveau de confiance (même
  compte GitHub), une modification de workflow de plus.
- Limite à dire : l'empreinte protège d'un fichier coupé ou abîmé, pas d'un
  compte GitHub compromis. Seule une signature de code le ferait (hors
  périmètre, l'installeur reste non signé).

### Q3 — Les échecs

L'ancienne version doit rester utilisable et le lien manuel toujours
proposé. **Recommandation** :

| Échec | Ce qui se passe |
|-------|-----------------|
| Hors ligne, coupure, délai dépassé, disque plein | Fichier partiel effacé ; E4 ; l'app continue normalement |
| Empreinte ou taille fausse | Fichier effacé, non lancé ; E4 |
| L'installeur ne démarre pas (`Process.start` échoue) | L'app **ne se ferme pas** ; E4 |
| L'installeur échoue après la fermeture de l'app | Inno Setup annule ses copies (retour arrière documenté, **à prouver**) ; l'app n'est pas relancée ; au lancement suivant par l'utilisateur, l'app voit qu'elle est encore dans l'ancienne version alors qu'une mise à jour était en cours → E5 |
| L'app ne se relance pas après une installation réussie | L'utilisateur la relance depuis le menu Démarrer ; elle voit la nouvelle version → E6, fichiers de mise à jour effacés |
| Deux échecs de suite pour la même version | Plus de « Réessayer » pour cette version, seul le lien manuel (pas de boucle) |

Un journal Inno Setup (`/LOG=…`) est écrit à côté du fichier téléchargé, dans
le dossier de support de l'app, pour comprendre un échec ; il n'est jamais
affiché, effacé après une mise à jour réussie.

### Q4 — Le moment, et le travail en cours

**Recommandation (A)** : le clic sur « Mettre à jour » lance le
téléchargement **en arrière-plan** ; l'app reste utilisable. Quand le
fichier est prêt et vérifié (E3), c'est l'utilisateur qui clique
« Redémarrer ». Pendant une forge (`running`) et dans l'Aperçu (`preview`,
choix non enregistrés), « Redémarrer » est **indisponible** avec la raison
(« après la forge » / « exporte ou termine ton deck »), à dessiner dans la
maquette. Rien ne redémarre jamais tout seul.

Autres choix possibles :
- (B) Installation **au prochain lancement** : téléchargé maintenant,
  installé au démarrage suivant avant l'accueil. Rien n'est perdu, mais le
  démarrage est plus long et l'app « se ferme » sans qu'on l'ait demandé.
- (C) Installation **à la fermeture** : quand l'utilisateur ferme l'app,
  l'installeur part en silencieux, sans relance. Demande d'intercepter la
  fermeture de la fenêtre (non fait aujourd'hui).

Sous-question : dans l'Aperçu, bloquer (recommandé) ou permettre avec un
avertissement « tes choix seront perdus » ?

### Q5 — La version `.zip` portable

Elle n'a pas d'installeur ; l'installer à sa place mettrait une deuxième
copie dans `%LOCALAPPDATA%\Programs`. **Recommandation** : l'app se sait
portable quand `unins000.exe` (désinstalleur d'Inno Setup) est absent à côté
de `proxyforge.exe` ; elle garde alors **le bandeau FT-115 tel quel** (E0,
« Télécharger » ouvre le navigateur). Alternative : pour un portable, le
lien ouvre la page de la Release (installeur et `.zip`) plutôt que
l'installeur.

### Q6 — Exception réseau (confirmation)

AGENTS.md demande un accord pour tout service réseau autre que Scryfall.
FT-115 a ouvert `api.github.com` (lecture de la version). Le téléchargement
ajoute `github.com` et l'hôte où GitHub redirige les fichiers
(`release-assets.githubusercontent.com` ou `objects.githubusercontent.com`),
**pour le seul installeur, sur clic**. La décision du 2026-12-21 l'implique ;
**à confirmer** pour l'écrire dans AGENTS.md.

Même chose pour une dépendance : le SHA-256 se calcule avec `package:crypto`
(Dart), déjà dans `pubspec.lock` comme dépendance transitive (3.0.7, lu le
2026-12-21), à déclarer en direct dans `pubspec.yaml`. Aucune nouvelle
bibliothèque téléchargée. **Recommandation** : accepter les deux.

### Q7 — Copy

FT-115 interdisait « Mettre à jour » (l'app n'installait rien). Ce
n'est plus vrai : le libellé passe à **« Mettre à jour » / « Update »** pour
la version installée. Propositions (à ajuster sur la maquette) :

| Clé | Français | Anglais |
|-----|----------|---------|
| E1 action | Mettre à jour | Update |
| E2 | Téléchargement de proxyforge {v}… {p} % | Downloading proxyforge {v}… {p}% |
| E2 action | Annuler | Cancel |
| E3 | proxyforge {v} est prêt | proxyforge {v} is ready |
| E3 action | Redémarrer | Restart |
| E3 bloqué (forge) | Redémarrage possible à la fin de la forge | You can restart when the forge is done |
| E3 bloqué (Aperçu) | Exporte ou termine ton deck pour redémarrer | Export or finish your deck to restart |
| E4 | La mise à jour n'a pas abouti | The update didn't go through |
| E5 | La mise à jour vers {v} n'a pas abouti | The update to {v} didn't go through |
| E4/E5 actions | Réessayer · Télécharger l'installeur | Try again · Download the installer |
| E6 | proxyforge est à jour ({v}) | proxyforge is up to date ({v}) |

### Q8 — L'essai réel sous Windows, et comment ne rien publier de cassé

Trois points ne se prouvent que sous Windows : fermeture et relance après
une installation silencieuse ; pas d'alerte SmartScreen sur un installeur
téléchargé par l'app (**déduction** : un fichier écrit par l'app n'a pas la
« marque du Web » qu'un navigateur pose, que SmartScreen contrôle ; Smart
App Control, s'il est actif, bloquerait de toute façon un installeur non
signé) ; réglages, designs et cache intacts.

Une mise à jour ne se prouve qu'entre deux versions qui ont toutes deux le
code. **Proposition** :

1. **Essai automatique sur un vrai Windows de GitHub (sans publier)** : un
   job de workflow lancé à la main sur la branche installe en silencieux un
   installeur « N », écrit un `settings.json` témoin, lance l'installeur
   « N+1 » comme le ferait l'app (`/VERYSILENT … /RELAUNCH=1`), puis vérifie
   que `proxyforge.exe` tourne de nouveau, dans la nouvelle version, et que
   le témoin est intact. Prouve la relance et la survie des données, pas
   SmartScreen (pas de session interactive). Demande un push de
   `ft/maj-windows` (mot de Matéo).
2. **Essai à la main sur un PC Windows** : deux installeurs d'essai
   (versions 0.1.98 et 0.1.99, jamais taguées `v*`, donc jamais en Release
   « latest ») et une option d'essai
   `--dart-define=PROXYFORGE_UPDATE_FEED=<url>` qui remplace
   `releases/latest` par une réponse au même format (fichier servi en local
   sur le PC, ou pré-version GitHub). Prouve tout, SmartScreen compris.
3. Ensuite seulement, mise en ligne normale de la première version qui a le
   code ; la **première vraie mise à jour** sera celle d'après. Les
   utilisateurs actuels (≤ 0.1.8) installeront cette version à la main une
   fois (bandeau FT-115).

**Question à Matéo** : as-tu un PC Windows (le tien, un prêt, une machine
virtuelle) pour l'essai 2, et quand ? Sans PC, seul l'essai 1 est possible
et SmartScreen restera une déduction.

### Hors questions : specs actives

`specs/active/` de `main` contient encore FT-130 et FT-131 (fusionnées et
poussées, non closes). FT-135 s'y ajoute : à accepter comme exception
(précédent FT-115, décision 6) ou à régler en rangeant d'abord FT-130 et
FT-131 sur décision de Matéo. Rien n'a été déplacé.

## Objectif

Sous Windows, version installée : un clic télécharge l'installeur de la
version trouvée, le vérifie, et, sur un second clic au moment choisi par
l'utilisateur, l'app lance l'installeur en silencieux, se ferme, et
l'installeur la relance dans la nouvelle version. Tout échec laisse
l'ancienne version utilisable et propose le lien manuel.

## Périmètre

- **Dedans** : `lib/features/update/` (source étendue aux fichiers de la
  Release, téléchargeur, lanceur d'installeur, état du cubit, bandeau) ;
  textes FR / EN dans `lib/l10n/` ; `windows/installer/proxyforge.iss`
  (relance sur paramètre `/RELAUNCH=1`) ; éventuellement
  `.github/workflows/windows-release.yml` (essai automatique de Q8) ;
  `AGENTS.md` (exception réseau) ; `agents/architecture/overview.md`.
- **Dehors** : macOS, Linux, web, mobile (FT-115, décision 5) ; signature de
  code ; Microsoft Store ; bibliothèque de mise à jour ; notes de version
  dans l'app ; mise à jour sans clic ; retour à une version précédente.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-135-maj-windows.md` | Source de vérité |
| 2 | Demande produit | Décision de Matéo du 2026-12-21 (installeur silencieux) et réponses à Q1–Q8 | Intention |
| 3 | UX | Maquette Claude Design à venir (`refs/maj-windows/`), charte `refs/maquette` | Après Q1 |
| 4 | Précédent | `specs/done/FT-115-recherche-maj.md` | Bandeau, source, version ignorée |

## Référence design canonique

**Manquante** — attend la maquette de Q1. Tant qu'elle manque, aucun widget
n'est modifié (design-freeze).

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Bandeau, états E0 à E6 | 800 à 1280+ | À venir | — |

## Contrat UI / copy / responsive

À écrire sur la maquette. Contraintes déjà connues : bandeau de FT-115
(h 40, fond `sf`, filet `bd`, marges 24), au-dessus de la page, sans la
recouvrir ; textes de Q7 ; clés `UpdateKeys.*` étendues ; aucune nouvelle
couleur ni typo.

### Copy interdite (proposée)

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| « Télécharger » pour la version installée | L'app fait la mise à jour | « Mettre à jour » |
| Message technique (code de sortie, empreinte, chemin du journal) | Illisible | E4 / E5 |
| « Redémarrage automatique », compte à rebours | Rien ne redémarre seul | « Redémarrer » sur clic |

## Invariants de cohérence

- Le démarrage n'attend jamais GitHub (FT-115, AC-9).
- Aucun fichier n'est lancé sans empreinte SHA-256 et taille vérifiées.
- L'app ne se ferme qu'après le démarrage réussi de l'installeur.
- Rien ne redémarre sans un clic de l'utilisateur.
- Tout état d'échec garde le lien manuel.
- macOS, Linux, web et mobile : inchangés, aucune requête.
- Dépendances : voir Q6 (`package:crypto`, déjà dans le lock en
  transitif, à passer en direct sur accord).

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| Installation | type | Installée (`unins000.exe` à côté de l'exe) | Mise à jour en un clic | `install_kind_test` |
| Installation | type | Portable (pas de `unins000.exe`) | Bandeau FT-115 (Q5) | `install_kind_test` |
| Release | fichier | `proxyforge-<v>-windows-setup.exe` présent avec `digest` `sha256:` et `size` | Téléchargeable | `github_release_source_test` |
| Release | fichier | absent, `digest` absent ou d'un autre algorithme | Pas de mise à jour auto : FT-115 | `github_release_source_test` |
| Téléchargement | issue | complet, empreinte et taille justes | E3 | `installer_downloader_test` |
| Téléchargement | issue | coupé, délai, statut ≠ 200, disque | E4, fichier effacé | `installer_downloader_test` |
| Téléchargement | issue | empreinte ou taille fausse | E4, fichier effacé, jamais lancé | `installer_downloader_test` |
| Téléchargement | issue | annulé | E1, fichier effacé | `update_cubit_test` |
| Lancement | issue | installeur démarré | L'app se ferme | `update_cubit_test` |
| Lancement | issue | `Process.start` échoue | E4, l'app reste | `update_cubit_test` |
| Lancement suivant | version | = version en cours de mise à jour | E6, fichiers effacés | `update_cubit_test` |
| Lancement suivant | version | < version en cours de mise à jour | E5 | `update_cubit_test` |
| Forge | phase | `running`, `preview` | « Redémarrer » indisponible (Q4) | `update_banner_test` |
| Forge | phase | `idle`, `done`, `failed` | « Redémarrer » disponible | `update_banner_test` |

## Persistance / offline

| Flux | Stockage | Succès | Échec | Notes |
|------|----------|--------|-------|-------|
| Mise à jour en cours | `update.json` (FT-115) étendu : `{"dismissed":…, "pending":"0.1.9", "attempts":1}` | Écrit avant de lancer l'installeur ; lu au lancement suivant | Illisible : aucune mise à jour en cours | Relecture d'un fichier FT-115 sans `pending` |
| Installeur téléchargé | `<support>/updates/proxyforge-<v>-windows-setup.exe` (`.part` pendant l'écriture, renommé une fois vérifié) | Effacé au lancement de la nouvelle version | Effacé sur toute erreur | Jamais dans le dossier du programme |
| Journal | `<support>/updates/install-<v>.log` (`/LOG=`) | Effacé après succès | Gardé après échec | Jamais affiché |
| Hors ligne | — | — | E4 sur clic ; la recherche reste silencieuse (FT-115) | — |

## Ligne de commande de l'installeur (proposée, à prouver)

```
proxyforge-<v>-windows-setup.exe /VERYSILENT /SUPPRESSMSGBOXES /NORESTART
  /CLOSEAPPLICATIONS /RELAUNCH=1 /LOG="<support>\updates\install-<v>.log"
```

Lancé détaché (`ProcessStartMode.detached`), puis l'app se ferme. Dans
`proxyforge.iss`, une seconde entrée `[Run]` relance l'app seulement quand
`{param:RELAUNCH|0}` vaut `1` (fonction `[Code]`), pour ne pas relancer une
installation silencieuse faite par un administrateur. L'entrée
`postinstall skipifsilent` actuelle reste pour l'assistant normal. Options
tirées de la documentation d'Inno Setup, **non essayées**.

## Critères d'acceptation (provisoires, figés après Q1–Q8)

- [ ] AC-1 Source : la recherche renvoie la version, l'URL, la taille et le
      SHA-256 de `proxyforge-<v>-windows-setup.exe` ; sans fichier ou sans
      `digest` `sha256:` valable, pas de mise à jour automatique.
- [ ] AC-2 Type d'installation : installée si `unins000.exe` est à côté de
      l'exe, portable sinon ; portable → bandeau FT-115 inchangé.
- [ ] AC-3 Téléchargement : écrit en `.part`, SHA-256 et taille vérifiés,
      renommé seulement si justes ; progression émise ; annulable.
- [ ] AC-4 Échecs du téléchargement (coupure, délai, statut, disque,
      empreinte, taille) : fichier effacé, jamais lancé, E4, lien manuel.
- [ ] AC-5 Lancement : installeur démarré détaché avec la ligne de commande
      ci-dessus, `pending` écrit avant ; l'app se ferme seulement si le
      démarrage a réussi, sinon E4.
- [ ] AC-6 Moment (selon Q4) : rien ne redémarre sans clic ; « Redémarrer »
      indisponible pendant `running` (et `preview`).
- [ ] AC-7 Lancement suivant : nouvelle version → E6 et ménage ; même
      version qu'avant → E5 ; deux échecs → lien manuel seul.
- [ ] AC-8 Installeur : relance de l'app sur `/RELAUNCH=1` seulement ;
      assistant normal inchangé.
- [ ] AC-9 Bandeau : états E0 à E6 conformes à la maquette, en français et
      en anglais, clair et sombre, 800 à 1280+.
- [ ] AC-10 Plateformes : macOS, Linux, web, mobile inchangés.
- [ ] AC-11 Essai automatique sous Windows (Q8.1) : relance et données
      intactes, preuve du run.
- [ ] AC-12 Essai réel sous Windows (Q8.2) : mise à jour 0.1.98 → 0.1.99
      par le bouton, relance, pas d'alerte SmartScreen, réglages, designs et
      cache intacts ; captures dans `refs/maj-windows/qa/`.
- [ ] AC-13 Qualité : format ; analyse sans erreur ni avertissement ; suite
      verte (hors « AC-7 Kill », rouge connu sur `main`).

## Cible de convergence

```
lib/features/update/
├── domain/
│   ├── app_version.dart                 # inchangé
│   ├── release_info.dart                # version + installeur (url, taille, sha256)
│   ├── install_kind.dart                # installée / portable
│   ├── update_checker.dart              # renvoie ReleaseInfo
│   └── ports/
│       ├── release_source.dart          # Future<ReleaseInfo?> latest()
│       ├── installer_downloader.dart    # Stream<progression> + fichier vérifié
│       ├── installer_launcher.dart      # démarre l'installeur détaché
│       ├── app_exit.dart                # ferme l'app
│       ├── dismissed_version_store.dart # étendu : pending, attempts
│       └── url_opener.dart              # inchangé (lien manuel)
├── data/
│   ├── github_release_source.dart       # lit assets[].digest / size / browser_download_url
│   ├── http_installer_downloader.dart   # http.Client injecté, .part, SHA-256
│   ├── process_installer_launcher.dart  # Process.start injecté
│   └── …
├── presentation/
│   ├── update_cubit.dart                # état E0–E6
│   ├── update_state.dart
│   └── update_banner.dart
└── update_root.dart
```

## Précédents réutilisés

| Mécanisme | Précédent | Réutilisé tel quel / étendu / aucun |
|-----------|-----------|--------------------------------------|
| Recherche, version ignorée, bandeau | FT-115 (`lib/features/update/`) | Étendu |
| Écriture `.part` puis renommage | `json_dismissed_version_store.dart`, `json_settings_store.dart` | Même forme |
| Processus injecté | `process_url_opener.dart`, `process_upscale_runner.dart` | Même forme |
| Client HTTP injecté | `github_release_source.dart` | Étendu |
| Installeur | `windows/installer/proxyforge.iss` (FT-083) | Étendu (relance sur paramètre) |
| Script de référence | `proxyforge.py` | Aucun : pas de mise à jour dans le script (ajout, pas un écart) |

## Scénarios BDD de cadrage

Domaine seulement à ce stade ; la présentation suit la maquette.

```gherkin
Feature: Mise à jour Windows en un clic

  Scenario: AC-1 - Installeur de la Release avec son empreinte
    Given releases/latest « v0.1.9 » avec proxyforge-0.1.9-windows-setup.exe, size 57096719, digest « sha256:b11e… »
    When la recherche tourne dans l'app 0.1.8
    Then elle renvoie 0.1.9, l'URL du fichier, la taille et l'empreinte

  Scenario: AC-1 - Sans empreinte, pas de mise à jour automatique
    Given le fichier de l'installeur sans champ digest
    When la recherche tourne
    Then la version est annoncée sans mise à jour automatique (bandeau FT-115)

  Scenario: AC-4 - Empreinte fausse
    Given un téléchargement complet dont le SHA-256 diffère du digest
    When la vérification se termine
    Then le fichier est effacé, l'installeur n'est jamais lancé, l'état est « échec »

  Scenario: AC-5 - L'installeur ne démarre pas
    Given un installeur vérifié et un lanceur qui échoue
    When l'utilisateur clique « Redémarrer »
    Then l'app ne se ferme pas et l'état est « échec »

  Scenario: AC-7 - Échec constaté au lancement
    Given update.json avec pending 0.1.9 et l'app en 0.1.8
    When l'app démarre
    Then l'état est « la mise à jour vers 0.1.9 n'a pas abouti »
```

## Tests requis

À détailler à la figeaison : `release_info` / `github_release_source_test`,
`install_kind_test`, `http_installer_downloader_test` (client simulé,
coupure, empreinte), `process_installer_launcher_test` (arguments exacts),
`update_cubit_test` (`bloc_test`, E0–E6), `update_banner_test` (maquette),
`update_platform_test` (inchangé).

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-12-21 | FT-115 : « l'app ne télécharge et n'installe rien », « Mettre à jour » interdit | L'app télécharge, vérifie et lance l'installeur (décision de Matéo) | Copy, périmètre réseau, installeur |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Installeur non signé | Empreinte SHA-256 de GitHub | Signature de code (hors périmètre) | — |

## Validation finale / preuves

- [ ] `dart format .`
- [ ] `flutter analyze`
- [ ] `flutter test`
- [ ] Design canonique figé
- [ ] Essai automatique Windows (AC-11)
- [ ] Essai réel Windows (AC-12)
- [ ] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| | | | |

## Hors scope

macOS (le `.dmg` n'a aucune recherche de mise à jour), web, mobile,
signature, Store, bibliothèque de mise à jour, mise à jour sans clic,
retour arrière vers une version précédente, notes de version.

## Artefacts temporaires

- `refs/maj-windows/` : prompt de maquette, puis maquette importée et
  captures de QA.
