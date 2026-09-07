---
id: FT-002
title: "Écran proxyforge — repos, en cours, terminé, erreur, réglages (maquette Claude Design)"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [EN-000, FT-001]
evolves: ""
created: 2026-09-07
updated: 2026-09-07
started: 2026-09-07
completed: 2026-09-07
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-002 : Écran proxyforge — repos, en cours, terminé, erreur, réglages

## Contexte

La maquette Claude Design est figée (`refs/forge-ui/maquette/proxyforge.dc.html`,
export du 2026-09-07). Elle couvre l'écran unique de l'app dans ses cinq états
et un panneau Réglages, en clair et en sombre, avec des variantes macOS /
Windows. Le pipeline réel (Scryfall, cache, Upscayl, ZIP) n'existe pas encore :
l'écran est donc construit **au-dessus de ports abstraits** que les chantiers
suivants implémenteront. Renumérotation : les chantiers pipeline annoncés en
hors-scope de FT-001 deviennent FT-003 (Scryfall), FT-004 (cache), FT-005
(Upscayl), FT-006 (ZIP + nommage), FT-007 (orchestrateur réel).

## Objectif

`ForgePage` + `ForgeCubit` fidèles à la maquette, pilotés par un modèle d'état
unique, testés par `bloc_test` et widget tests, sans dépendre d'une
implémentation réelle du pipeline.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-002-forge-ui.md` | Source de vérité exécutable |
| 2 | Demande produit | brief `refs/proxyforge/PORTAGE.md` § Interface | formulaire, pas assistant |
| 3 | UX / maquette | `refs/forge-ui/maquette/proxyforge.dc.html` | figée ci-dessous |
| 4 | Script de référence | `refs/proxyforge/proxyforge.py` | `build_zip` pour la règle de nommage de l'aperçu |

## Référence design canonique

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| 1 Repos | 960×680 (min 800×600) | `proxyforge.dc.html` `#repos-light` / `#repos-dark`, props `decklistPasted`, `upscaylDetected`, `platform` | copy, tokens, dimensions, ordre des blocs |
| 2 En cours | idem | `#encours-*` (clair = étape 3 déterminée, sombre = étape 4 indéterminée) | idem |
| 3 Terminé | idem | `#termine-*` | idem |
| 4 Erreur bloquante | idem | `#erreur-*` (clair = Scryfall injoignable, sombre = Aucune carte reconnue) | idem |
| 5 Réglages | idem | `#reglages-*` : scrim + panneau droit 400 px | idem |
| 6 Composants | — | `#composants-*` : étape (4 états), indicateur Upscayl (2), ligne d'avertissement, boutons | gabarits |

**Barre de titre** : celle dessinée dans la maquette (feux macOS / boutons
Windows, 38 px) est un cadre de présentation ; l'app utilise la **barre
native de l'OS** (décision utilisateur 2026-09-07). Le contenu commence donc
directement par le `padding 24/28`.

## Contrat UI / copy / responsive

### Tokens (ThemeExtension `ForgeColors`, un jeu par thème)

| Token | Clair | Sombre | Rôle |
|-------|-------|--------|------|
| `bg` | `#f8f9fc` | `#161a2b` | fond fenêtre |
| `sf` | `#ffffff` | `#1c1d24` | surfaces, cartes, champs |
| `sf2` | `#f8f9fc` | `#303441` | fond des puces |
| `hl` | `#e1e7f2` | `#303441` | séparateurs, fond bouton désactivé, rail de progression |
| `bd` | `#c5cddd` | `#434b5d` | bordures de contrôles, icône « à faire » |
| `fg1` | `#303441` | `#f8f9fc` | texte principal |
| `fg2` | `#303441` | `#e1e7f2` | texte secondaire fort |
| `fg3` | `#57617a` | `#aeb9cf` | libellés, sous-textes |
| `fg4` | `#7a879e` | `#96a4c1` | placeholders, numéros d'étape, texte désactivé |
| `pr` | `#3660f4` | `#3660f4` | fond bouton primaire, barre de progression, bordure focus |
| `prt` | `#3660f4` | `#94b5fc` | texte / icône primaire sur surface, lien |
| `prbg` | `#eff3ff` | `rgba(54,96,244,.22)` | segment sélectionné, bouton Réglages actif |
| `ok` / `okbg` | `#2ba198` / `#eef7f5` | `#64d3c5` / `rgba(43,161,152,.14)` | succès |
| `wa` / `wabg` | `#f59e0b` / `#fffbeb` | `#fed173` / `rgba(245,158,11,.14)` | avertissement |
| `er` / `erbg` | `#ff334c` / `#fff3f5` | `#ff9da9` / `rgba(255,51,76,.14)` | erreur |
| `scrim` | `rgba(22,26,43,.4)` | `rgba(0,0,0,.55)` | voile sous le panneau Réglages |

Thème suivi : `ThemeMode.system`. Polices : **Inter** (assets, 400/500/600,
variable) pour le texte ; mono = `Menlo` puis `Consolas` puis `monospace`
(polices système, pile de repli de la maquette — décision utilisateur
2026-09-07, pas de JetBrains Mono embarqué). Corps 14 px / 1.4 ; libellés 13 ;
mono 12.5 (chemins et sous-textes d'étape : 12).

### Gabarits

| Élément | Gabarit |
|---------|---------|
| Zone de contenu | `padding 24 28`, colonne, `gap 16` ; pied collé en bas (`margin-top:auto`, `padding-top 16`, trait `hl` 1 px) |
| Zone de dépôt (repos) | h 124, bordure `bd` 1 px **tirets**, radius 12, fond `sf`, icône `fileUp` 28 `fg4`, titre 14/500 `fg1`, bouton secondaire h 32 |
| Zone de dépôt (compacte, erreur) | h 56, même style, disposition en ligne, icône 20, texte 13 `fg3`, bouton h 30 |
| Séparateur « ou » | trait `hl` 1 px de part et d'autre, texte 12 `fg4` |
| Champ decklist | h 118, radius 8, fond `sf`, `padding 10 12`, mono 12.5 / 1.55 ; vide : bordure `bd` + placeholder `fg4` ; rempli / focus : bordure `pr` + anneau intérieur 1 px `pr`, texte `fg2` ; compact (erreur) h 132 |
| Rangée réglages | `gap 20` : « Échelle » 13 `fg3` + segmenté ; « Modèle » 13 `fg3` + menu ; espace flexible ; bouton « Réglages… » |
| Segmenté | h 32, bordure `bd`, radius 8, 13/500 ; segment sélectionné `prbg`/`prt` avec coche 14 et `padding 0 12` ; autres `fg2`, `padding 0 14`, séparateur gauche `bd` |
| Menu Modèle | h 32, min-w 210, bordure `bd`, radius 8, fond `sf`, mono 12.5 `fg1`, chevron 16 `fg4` à droite |
| Bouton secondaire | h 32 (36 dans le pied et le bandeau), `padding 0 12` (14/16 selon la maquette), bordure `bd`, radius 8, fond `sf`, 13/500 `fg1`, icône 16 `fg3` optionnelle |
| Bouton primaire | h 36, `padding 0 18` (16 dans le bandeau), radius 8, fond `pr`, texte blanc 13/500, icône 16 ; **désactivé** : fond `hl`, texte `fg4` |
| Bouton Réglages actif (panneau ouvert) | fond `prbg`, texte et icône `prt` |
| Indicateur Upscayl | ligne 13 `fg2` : icône 16 (`ok` `checkCircle` / `wa` `alert`) + texte + séparateur `fg4` (« — » / « · ») + chemin mono 12 `fg3` ou lien `prt` souligné |
| Résumé de run | h 44, bordure `hl`, radius 8, fond `sf`, `padding 0 14`, `gap 10` : icône `fileText` 16 `fg3`, nom mono 13/500 `fg1`, « — N lignes, M cartes » 13 `fg3`, espace, « ×S · modèle » mono 12 `fg4`, chevron 16 `fg4` |
| Liste d'étapes | conteneur bordure `hl` radius 12 fond `sf` ; ligne = grille `20px 1fr` `gap 14`, `padding 14 18`, trait haut `hl` ; icône 20 : `checkCircle` `ok` (terminée) / `loader` `prt` animé (en cours) / `circle` `bd` (à faire) ; titre 14/500 `fg1` (ou `fg4` si à faire) précédé du numéro `fg4` tabulaire + 10 px ; sous-texte mono 12 `fg3` à droite ; barre uniquement si en cours : h 4, rail `hl`, remplissage `pr`, radius 9999 ; indéterminée = segment 30 % qui balaie |
| Bandeau succès | bordure `ok` 1 px, radius 12, fond `okbg`, `padding 16 20`, `gap 16` : icône `pkg` 24 `ok` ; nom du ZIP mono 15/500 `fg1` + « — N fichiers, T » 13 `fg3` ; chemin mono 12 `fg3` ; à droite bouton primaire h 36 (icône `folder`) + secondaire h 36 |
| Panneau Avertissements | bordure `hl` radius 12 fond `sf` ; en-tête h 44 `padding 0 18` : icône `alert` 16 `wa`, « Avertissements » 14/500, compteur mono 12 `fg4` entre parenthèses, chevron ; sections séparées par `hl`, `padding 14 18`, `gap 8` : titre 13/500 `fg1` + compteur mono 400 `fg4` ; puces mono 12.5 `fg2`, fond `sf2`, bordure `hl`, radius 6, `padding 3 8`, `gap 6`, retour à la ligne |
| Carte erreur | bordure `er`, radius 12, fond `erbg`, `padding 14 16`, `gap 14` : icône `circleX` 20 `er` ; titre 14/**600** `fg1` ; corps 13 `fg3` / 1.5 ; boutons h 32 alignés en haut à droite |
| Panneau Réglages | scrim plein écran `scrim` ; panneau ancré à droite, l 400, fond `sf`, bordure gauche `hl`, ombre ; en-tête h 52 `padding 0 16 0 24` : « Réglages » 16/600 + bouton `x` 18 `fg3` 32×32 radius 8 ; corps `padding 20 24`, `gap 22`, séparateurs `hl` 1 px ; titres de section 13/600 `fg1` |
| Champ Suffixe | h 32, bordure + anneau `pr` (focus), mono 12.5 `fg1`, `white-space: pre` (les espaces comptent) |
| Aperçu | libellé 12 `fg4` « Aperçu » ; boîte mono 12.5 `fg2`, fond `sf2`, bordure `hl`, radius 6, `padding 6 10`, ellipse |
| Icônes | traits Lucide 1.5 px, `currentColor`, coins ronds — jeu : check, checkCircle, circle, loader, alert, x, chevDown, chevUp, gear, fileText, fileUp, pkg, info, trash, circleX, folder, hammer |

### Copy figée

| Écran | Libellé | Notes |
|-------|---------|-------|
| Repos | « Déposez une decklist `.txt` ici » | `.txt` en mono 13 |
| Repos | « Choisir un fichier… » | secondaire, icône `folder` |
| Repos | « ou coller la decklist » | séparateur |
| Repos | placeholder `1 Kambal, Profiteering Mayor (OTJ) 211⏎4 Lightning Bolt (2ED) 162⏎…` | champ vide |
| Repos | « Échelle » · « ×2 » « ×3 » « ×4 » · « Modèle » · « Réglages… » | |
| Repos | « Upscayl détecté — `<chemin>` » | `ok` |
| Repos | « Upscayl introuvable · Continuer sans upscale » | `wa`, lien |
| Repos | « Forger » | primaire, icône `hammer` ; désactivé sans decklist |
| En cours | « `<nom>` — N lignes, M cartes » | N = lignes reconnues, M = Σ qty |
| En cours | « ×S · `<modèle>` » | à droite du résumé |
| En cours | « 1 Parsing de la decklist » « 2 Résolution Scryfall » « 3 Téléchargement » « 4 Upscale » « 5 Construction du ZIP » | |
| En cours | sous-textes : « N lignes, M cartes » · « U cartes uniques, lot i/n » · « d / t images (c depuis le cache) » · « `<modèle>`, ×S » · (vide) | mono 12 |
| En cours | « Annuler » | secondaire h 36 |
| Terminé | « `<zip>` — N fichiers, T » · `<chemin>` | T formaté (cf. formats) |
| Terminé | « Révéler dans le Finder » / « Révéler dans l'Explorateur » | selon plateforme |
| Terminé | « Nouvelle decklist » | |
| Terminé | « Avertissements » (n) · « Lignes non reconnues » (n) · « Introuvables sur Scryfall » (n) · « Upscale ignoré » | |
| Terminé | « `<Nom>` — carte ignorée dans le ZIP » | à côté de la puce introuvable |
| Terminé | « upscayl a échoué, le ZIP contient les images brutes `745×1040`. » | |
| Erreur | « Scryfall injoignable » / « api.scryfall.com n'a pas répondu après N tentatives (délai T s). Vérifiez la connexion réseau, puis relancez. » | `retry` |
| Erreur | « Aucune carte reconnue » / « Aucune des N lignes lues ne correspond au format attendu « 1 Nom de la carte (EXT) 123 ». Rien n'a été envoyé à Scryfall. » | sans `retry` |
| Erreur | « Réessayer » (si `retry`) · « Modifier la decklist » | |
| Réglages | « Réglages » · « Format de la face arrière » · « Suffixe » · « Aperçu » · « Convention attendue par Proxxied non confirmée » | icône `info` 14 |
| Réglages | « Fond perdu (bleed) » · « Les images Scryfall sont sans bleed ; utiliser le réglage de bleed côté Proxxied. » | |
| Réglages | « Cache » · « `<chemin>` » · « T · N images » · « Vider le cache » | icône `trash` |
| Réglages | « Upscayl » · « `<chemin>` » · « Détecté automatiquement » · « Choisir manuellement… » | coche `ok` 14 |
| Réglages | « Dossier de sortie » · « `<chemin>` » · « Modifier… » | |

### Formats

| Donnée | Format | Exemples |
|--------|--------|----------|
| Taille | `< 1 Go` : Mo entier ; sinon Go à 1 décimale, virgule décimale, espace insécable | `412 Mo`, `1,3 Go` |
| Puce introuvable | `(SET) numéro` (set en majuscules) ; identifiant par nom : le nom | `(PMID) 122p`, `Fire // Ice` |
| Aperçu suffixe | `slug(nom) + ' [2]' + suffixe + '.png'` sur « Kambal, Profiteering Mayor », exemplaire 2, verso | `Kambal, Profiteering Mayor [2] (back).png` |
| Nom d'un ZIP produit | `<nom-du-.txt>.zip` ; decklist collée : `decklist.zip` | |
| Compteur d'avertissements | lignes non reconnues + introuvables + (1 si upscale ignoré) | `(4)` |
| Chemins | mono, ellipse en fin | |

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| « Lancer », « Générer », « Go » | la maquette dit « Forger » | « Forger » |
| « Stop », « Arrêter » | | « Annuler » |
| « Ouvrir le dossier », « Afficher » | libellé plateforme figé | « Révéler dans le Finder » / « Révéler dans l'Explorateur » |
| « Erreur », « Oops », « Une erreur est survenue » | titres d'erreur figés par cause | « Scryfall injoignable », « Aucune carte reconnue » |
| Textes des `print()` du script Python | hors contrat | ceux du tableau |

### Variantes responsive

Une seule cible : fenêtre desktop ≥ 800×600, référence 960×680. Aucune variante
mobile. Le contenu ne défile pas sauf le panneau Avertissements (colonne
centrale) si les puces débordent. Le panneau Réglages défile verticalement si
< 680 px de haut.

## Invariants de cohérence

- Le pied de page (« Forger » / « Annuler ») est **toujours** collé en bas.
- Aucune étape n'affiche de barre si elle n'est pas en cours.
- « Forger » est actif si et seulement si une decklist non vide est chargée
  **et** qu'Upscayl est détecté ou que l'utilisateur a choisi « Continuer sans
  upscale ».
- Le panneau Réglages ne s'ouvre pas pendant un run.
- La copy plateforme (Finder / Explorateur, séparateurs de chemin) suit
  `Theme.of(context).platform`, jamais `dart:io` dans la présentation.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| `ForgeState` | `phase` | `idle` | écran 1 ; formulaire éditable | AC-1 |
| `ForgeState` | `phase` | `running` | écran 2 ; formulaire replié en résumé ; « Annuler » | AC-3 |
| `ForgeState` | `phase` | `done` | écran 3 | AC-4 |
| `ForgeState` | `phase` | `failed` | écran 4 ; formulaire compact **réaffiché** et éditable | AC-5 |
| `DecklistInput` | forme | `none` | « Forger » désactivé ; champ vide avec placeholder | AC-1 |
| `DecklistInput` | forme | `file(name, text)` | résumé affiche `name` ; ZIP `<name sans .txt>.zip` | AC-1, AC-3 |
| `DecklistInput` | forme | `pasted(text)` | résumé affiche « Decklist collée » (copy arbitrée : absente de la maquette) ; ZIP `decklist.zip` | AC-3 |
| `UpscaylStatus` | | `detected(path, models)` | ligne `ok` ; menu Modèle rempli, premier modèle sélectionné par défaut (ou `upscayl-standard-4x` s'il existe) | AC-2 |
| `UpscaylStatus` | | `missing` | ligne `wa` + lien « Continuer sans upscale » ; menu Modèle affiche « — » désactivé ; « Forger » **désactivé** tant que le lien n'a pas été cliqué (`skipUpscale = true`), puis actif — l'upscale sera ignoré | AC-2 |
| `UpscaylStatus` | | `unknown` (détection en cours) | ligne masquée ; « Forger » désactivé | AC-2 |
| `ForgeStep` | | `parse` `resolve` `download` `upscale` `zip` | ordre fixe, numérotés 1–5 | AC-3 |
| `StepStatus` | | `todo` / `active` / `done` | gabarits § Liste d'étapes | AC-3 |
| `StepStatus` | | `skipped` (upscale ignoré) | rendu comme `done`, sous-texte vide | AC-3 |
| `StepProgress.fraction` | | `null` | barre indéterminée | AC-3 |
| `StepProgress.fraction` | | `0..1` | barre déterminée | AC-3 |
| `ForgeFailure` | | `scryfallUnreachable(attempts, timeoutSeconds)` | titre/corps figés, `retry` | AC-5 |
| `ForgeFailure` | | `noCardRecognized(lineCount)` | titre/corps figés, pas de `retry` | AC-5 |
| `ForgeFailure` | | `pipelineUnavailable` | **provisoire** (voir Registre des dettes) : titre « Pipeline indisponible », corps « Cette version ne sait pas encore résoudre, télécharger ni zipper. », pas de `retry` | AC-5 |
| `Scale` | | `x2` (défaut) / `x3` / `x4` | segmenté | AC-1 |
| `ForgeSettings.backSuffix` | | défaut ` (back)` ; vide autorisé | aperçu live | AC-6 |
| `CacheStats?` | | `null` (inconnu) | « — » à la place de la taille | AC-6 |
| `TargetPlatform` | | `macOS` | Finder, `/` | AC-4 |
| `TargetPlatform` | | `windows` | Explorateur, `\` | AC-4 |
| `TargetPlatform` | | autre (linux, tests par défaut) | comme macOS | AC-4 |
| Annulation | | pendant `running` | retour à `idle`, decklist et réglages conservés | AC-3 |

## Persistance / offline

`N/A` dans ce chantier : réglages en mémoire pour la durée de la session.
Persistance des réglages = chantier ultérieur (hors scope).

## Critères d'acceptation

- [x] AC-1 **Repos** : zone de dépôt + champ collé + rangée Échelle/Modèle/Réglages + indicateur Upscayl + pied « Forger » ; « Forger » désactivé sans decklist, actif dès qu'un texte non vide ou un fichier est chargé ; le champ rempli prend la bordure `pr`.
- [x] AC-2 **Upscayl** : `detected` → ligne verte avec chemin + menu des modèles ; `missing` → ligne orange + lien « Continuer sans upscale » qui débloque « Forger », menu « — » ; `unknown` → rien et « Forger » désactivé.
- [x] AC-3 **En cours** : « Forger » lance le pipeline ; résumé « `<nom>` — N lignes, M cartes » et « ×S · modèle » ; 5 étapes avec statuts, sous-textes et barre (déterminée / indéterminée) projetés depuis les événements ; « Annuler » ramène en `idle` sans perdre la saisie.
- [x] AC-4 **Terminé** : bandeau succès (nom du ZIP, « N fichiers, T », chemin), « Révéler dans le Finder / l'Explorateur » selon plateforme appelle le port de révélation, « Nouvelle decklist » revient en `idle` vide ; panneau Avertissements avec compteur et les trois sections, masqué s'il n'y a aucun avertissement.
- [x] AC-5 **Erreur** : carte d'erreur avec titre/corps par cause, « Réessayer » seulement si `retry`, « Modifier la decklist » redonne le focus au champ ; le formulaire compact reste éditable et « Forger » actif.
- [x] AC-6 **Réglages** : bouton « Réglages… » ouvre scrim + panneau ; Suffixe avec aperçu live ; note bleed ; Cache (chemin, stats ou « — », « Vider le cache » appelle le port) ; Upscayl (chemin, « Détecté automatiquement », « Choisir manuellement… ») ; Dossier de sortie (« Modifier… » appelle `PathPicker.pickDirectory`) ; « Choisir manuellement… » appelle `PathPicker.pickFile` et renseigne `upscaylOverride` ; fermeture par `x` ou clic sur le scrim ; le bouton « Réglages… » passe en `prbg`/`prt` tant que le panneau est ouvert.
- [x] AC-7 **Thème** : `ForgeColors` porte exactement les tokens du tableau pour clair et sombre ; l'app suit `ThemeMode.system` ; Inter embarqué ; mono = Menlo/Consolas.
- [x] AC-8 **Formats** : tailles, puces introuvables, aperçu de suffixe, compteur d'avertissements conformes au § Formats.
- [x] AC-9 **Ports** : la présentation ne dépend que de `ForgePipeline`, `UpscaylLocator`, `CacheInspector`, `FileRevealer`, `DecklistPicker`, `PathPicker` (domaine) ; la garde de pureté du domaine (FT-001 AC-9) reste verte.

## Cible de convergence

### Architecture cible

```
lib/
├── app/
│   ├── app.dart                    # ProxyforgeApp : MaterialApp, ThemeMode.system, ForgeColors
│   └── composition_root.dart       # câblage des ports (provisoires : voir dettes)
└── features/forge/
    ├── domain/
    │   ├── models/forge_settings.dart      # Scale, ForgeSettings
    │   ├── models/forge_failure.dart       # sealed ForgeFailure
    │   ├── models/upscayl_status.dart      # sealed UpscaylStatus
    │   ├── models/cache_stats.dart
    │   ├── pipeline/forge_event.dart       # sealed ForgeEvent (contrat pipeline → UI)
    │   ├── pipeline/forge_request.dart     # texte + réglages
    │   ├── ports/forge_pipeline.dart       # Stream<ForgeEvent> run(ForgeRequest)
    │   ├── ports/upscayl_locator.dart
    │   ├── ports/cache_inspector.dart
    │   ├── ports/file_revealer.dart
    │   ├── ports/pickers.dart              # DecklistPicker, PathPicker (dossier / fichier)
    │   └── zip_naming.dart                 # zipFileName(...) — règle de build_zip, réutilisée par FT-006
    ├── data/
    │   ├── process_file_revealer.dart      # open -R / explorer /select,
    │   ├── file_picker_pickers.dart        # file_picker
    │   └── provisional/                    # stubs honnêtes, remplacés par FT-003…007
    │       ├── unavailable_pipeline.dart   # parse réel (FT-001) puis ForgeFailure.pipelineUnavailable
    │       ├── unavailable_upscayl_locator.dart  # UpscaylStatus.missing
    │       └── unavailable_cache_inspector.dart  # stats null, clear no-op
    └── presentation/
        ├── cubit/forge_cubit.dart, forge_state.dart
        ├── theme/forge_colors.dart, forge_text.dart, forge_icons.dart
        ├── forge_keys.dart                  # clés de widgets pour les tests
        ├── forge_page.dart
        ├── formats.dart                     # formatBytes, notFoundChip, warningsCount
        └── widgets/
            drop_zone.dart, decklist_field.dart, settings_row.dart,
            upscayl_indicator.dart, run_summary.dart, step_list.dart,
            success_banner.dart, warnings_panel.dart, error_card.dart,
            settings_panel.dart, forge_buttons.dart
```

### Reliquats / dépréciations

- `lib/main.dart` `MainApp` (placeholder EN-000) remplacé par `ProxyforgeApp`.

## Spécification technique

### Contrat `ForgeEvent` (émis par le pipeline, projeté par le Cubit)

| Événement | Champs | Projection |
|-----------|--------|------------|
| `ParseCompleted` | `lineCount`, `cardCount`, `unrecognized` | étape 1 `done`, sous-texte « N lignes, M cartes » ; résumé |
| `ResolveProgress` | `uniqueCount`, `batchIndex`, `batchCount` | étape 2 `active`, fraction `i/n`, « U cartes uniques, lot i/n » |
| `ResolveCompleted` | `notFound: List<NotFoundCard>` | étape 2 `done` |
| `DownloadProgress` | `done`, `total`, `cacheHits` | étape 3 `active`, fraction `done/total`, « d / t images (c depuis le cache) » ; `done == total` → `done` |
| `UpscaleStarted` | `model`, `scale` | étape 4 `active`, fraction `null`, « modèle, ×S » |
| `UpscaleCompleted` | — | étape 4 `done` |
| `UpscaleSkipped` | `reason: {notInstalled, failed}` | étape 4 `skipped` ; avertissement « Upscale ignoré » |
| `ZipStarted` | — | étape 5 `active`, fraction `null` |
| `ZipCompleted` | `path`, `fileCount`, `bytes` | phase `done` |
| `Failed` | `failure: ForgeFailure` | phase `failed` |

Annulation : le Cubit annule sa souscription ; l'implémentation du pipeline
doit arrêter le travail sur `onCancel`.

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| 3,9 | domaine | `domain/pipeline/forge_event.dart`, `forge_request.dart`, `ports/*.dart`, `models/forge_settings.dart`, `forge_failure.dart`, `upscayl_status.dart`, `cache_stats.dart` | créer |
| 6,8 | domaine | `domain/zip_naming.dart` | créer (règle `build_zip`) |
| 4,6 | données | `data/process_file_revealer.dart`, `data/file_picker_pickers.dart` | créer |
| 9 | données | `data/provisional/*.dart` | créer (dettes) |
| 1–6 | présentation | `presentation/cubit/forge_cubit.dart`, `forge_state.dart` | créer |
| 7 | présentation | `presentation/theme/*.dart` | créer |
| 1–6 | présentation | `presentation/forge_page.dart`, `presentation/widgets/*.dart` | créer |
| 8 | présentation | `presentation/formats.dart` | créer |
| 7 | app | `lib/app/app.dart`, `lib/app/composition_root.dart`, `lib/main.dart` | créer / remplacer |
| 7 | assets | `assets/fonts/Inter-Variable.ttf`, `OFL-Inter.txt`, `pubspec.yaml` (`fonts:`) | ajouter (copie depuis GameJam) |

## Précédents réutilisés

| Mécanisme | Précédent (fichier:lignes) | Réutilisé tel quel / étendu / aucun |
|-----------|----------------------------|--------------------------------------|
| Règle de nommage `<Nom> [n]<suffixe>.png` | `refs/proxyforge/proxyforge.py:313-326` (`build_zip`) | tel quel, suffixe paramétré |
| `slug` | `lib/features/forge/domain/file_name_slug.dart` (FT-001) | tel quel |
| `DecklistParser` pour le stub provisoire | FT-001 | tel quel |
| Cubit + états Equatable, `bloc_test` | convention maison (GameJam) | tel quel |
| ThemeExtension de tokens maquette | GameJam `presentation/theme/` | pattern |

## Scénarios BDD de cadrage

### Couche présentation — ForgeCubit

```gherkin
Feature: ForgeCubit

  Scenario: AC-1 - Pasting a decklist enables Forger
    Given an idle cubit with no decklist
    When the user pastes "1 Sol Ring (C21) 263"
    Then the state has input pasted and canForge is true

  Scenario: AC-1 - Clearing the text disables Forger again
    Given a pasted decklist
    When the text becomes blank
    Then canForge is false

  Scenario: AC-2 - Upscayl detection fills the model menu
    Given a locator that reports detected at "/Applications/Upscayl.app" with models [upscayl-lite-4x, upscayl-standard-4x]
    When the cubit starts
    Then upscayl is detected and the selected model is "upscayl-standard-4x"

  Scenario: AC-2 - Missing Upscayl blocks Forger until the user continues without upscale
    Given a locator that reports missing
    When the user pastes a decklist
    Then upscayl is missing, the model is null and canForge is false
    When the user continues without upscale
    Then settings.skipUpscale is true and canForge is true

  Scenario: AC-3 - Forger projects pipeline events onto the five steps
    Given a pasted decklist and a fake pipeline scripted with
      ParseCompleted(68, 71), ResolveProgress(64, 1, 1), ResolveCompleted([]),
      DownloadProgress(41, 64, 23)
    When the user forges
    Then the phase is running, the summary reads (68, 71)
    And step 1 is done "68 lignes, 71 cartes", step 2 is done "64 cartes uniques, lot 1/1"
    And step 3 is active with fraction 41/64 and detail "41 / 64 images (23 depuis le cache)"
    And steps 4 and 5 are todo

  Scenario: AC-3 - Upscale step is indeterminate
    Given a run that reaches UpscaleStarted("upscayl-standard-4x", x2)
    Then step 4 is active with a null fraction and detail "upscayl-standard-4x, ×2"

  Scenario: AC-3 - Cancel returns to idle keeping the input and settings
    Given a running pipeline
    When the user cancels
    Then the phase is idle, the pasted text is unchanged, the scale is unchanged
    And the pipeline subscription was cancelled

  Scenario: AC-4 - ZipCompleted ends the run with warnings
    Given a run with 2 unrecognized lines, 1 not-found card and UpscaleSkipped(failed)
    When ZipCompleted("/out/deck-test.zip", 71, 412_000_000) arrives
    Then the phase is done, the outcome has 71 files and 412000000 bytes
    And warnings count is 4

  Scenario: AC-4 - Reveal calls the revealer with the zip path
    Given a done state
    When the user reveals
    Then FileRevealer.reveal was called with "/out/deck-test.zip"

  Scenario: AC-4 - New decklist resets to an empty idle
    Given a done state
    When the user starts a new decklist
    Then the phase is idle and the input is none

  Scenario: AC-5 - A Failed event switches to failed with the failure
    Given a running pipeline
    When Failed(scryfallUnreachable(3, 30)) arrives
    Then the phase is failed and failure is scryfallUnreachable(3, 30)

  Scenario: AC-5 - Retry forges again with the same input
    Given a failed state after scryfallUnreachable
    When the user retries
    Then the pipeline is run a second time with the same request

  Scenario: AC-6 - Settings panel toggles and is refused while running
    Given an idle cubit
    When the user opens settings
    Then settingsOpen is true
    Given a running cubit
    When the user opens settings
    Then settingsOpen stays false

  Scenario: AC-6 - Changing the suffix updates settings
    When the user sets the back suffix to "_back"
    Then settings.backSuffix is "_back"

  Scenario: AC-6 - Clear cache calls the inspector and refreshes stats
    Given an inspector reporting 1.3 Go / 412 images then 0 / 0 after clear
    When the user clears the cache
    Then CacheInspector.clear was called and stats are refreshed
```

### Couche présentation — ForgePage (widget)

```gherkin
Feature: ForgePage

  Scenario: AC-1 - Idle screen shows the frozen copy
    Given the page in idle with no decklist and Upscayl detected
    Then it shows "Déposez une decklist", "Choisir un fichier…", "ou coller la decklist",
      "Échelle", "×2", "×3", "×4", "Modèle", "Réglages…", "Upscayl détecté", "Forger"
    And the Forger button is disabled

  Scenario: AC-2 - Missing Upscayl line
    Given the page in idle with Upscayl missing
    Then it shows "Upscayl introuvable" and "Continuer sans upscale"

  Scenario: AC-3 - Running screen shows summary, steps and Annuler
    Given the running state of the cubit scenario (step 3 active)
    Then it shows "deck-test.txt", "— 68 lignes, 71 cartes", "×2 · upscayl-standard-4x",
      the five step titles, "41 / 64 images (23 depuis le cache)", exactly one LinearProgressIndicator, "Annuler"
    And it does not show "Forger"

  Scenario: AC-4 - Done screen on macOS and Windows
    Given a done state with 71 files and 412 Mo at "/out/deck-test.zip"
    Then on macOS it shows "deck-test.zip", "— 71 fichiers, 412 Mo", "Révéler dans le Finder", "Nouvelle decklist"
    And on windows it shows "Révéler dans l'Explorateur"

  Scenario: AC-4 - Warnings panel lists the three sections and hides when empty
    Given a done state with unrecognized [Deck, Sideboard], not found [(PMID) 122p → Slaughter Specialist], upscale skipped
    Then it shows "Avertissements", "(4)", "Lignes non reconnues", "Deck", "Sideboard",
      "Introuvables sur Scryfall", "(PMID) 122p", "Slaughter Specialist — carte ignorée dans le ZIP",
      "Upscale ignoré"
    Given a done state with no warnings
    Then "Avertissements" is absent

  Scenario: AC-5 - Error card copy and retry visibility
    Given a failed state scryfallUnreachable(3, 30)
    Then it shows "Scryfall injoignable", the body with "3 tentatives" and "30 s", "Réessayer", "Modifier la decklist", and an enabled "Forger"
    Given a failed state noCardRecognized(6)
    Then it shows "Aucune carte reconnue", "6 lignes", "Modifier la decklist" and no "Réessayer"

  Scenario: AC-6 - Settings panel
    Given the idle page
    When the user taps "Réglages…"
    Then it shows "Réglages", "Format de la face arrière", "Suffixe", "Aperçu",
      "Kambal, Profiteering Mayor [2] (back).png", "Convention attendue par Proxxied non confirmée",
      "Fond perdu (bleed)", "Cache", "Vider le cache", "Upscayl", "Détecté automatiquement",
      "Choisir manuellement…", "Dossier de sortie", "Modifier…"
    When the user types "_back" in Suffixe
    Then the preview reads "Kambal, Profiteering Mayor [2]_back.png"
    When the user taps the close button
    Then "Format de la face arrière" is absent

  Scenario: AC-7 - Theme tokens
    Given the light theme
    Then ForgeColors.bg is #f8f9fc and pr is #3660f4
    Given the dark theme
    Then ForgeColors.bg is #161a2b and prt is #94b5fc
```

### Couche présentation — formats (unitaires)

```gherkin
Feature: Formats

  Scenario: AC-8 - Bytes
    Then formatBytes(412_000_000) is "412 Mo" and formatBytes(1_300_000_000) is "1,3 Go"

  Scenario: AC-8 - Not-found chip
    Then chip for set "pmid" number "122p" is "(PMID) 122p" and chip for name "Fire // Ice" is "Fire // Ice"

  Scenario: AC-8 - Zip naming preview
    Then zipFileName("Kambal, Profiteering Mayor", copy: 2, qty: 4, back: true, suffix: " (back)") is "Kambal, Profiteering Mayor [2] (back).png"
    And zipFileName("Sol Ring", copy: 1, qty: 1, back: false, suffix: " (back)") is "Sol Ring.png"
```

### Couche données — révélation

```gherkin
Feature: ProcessFileRevealer

  Scenario: AC-4 - macOS reveals with open -R, Windows with explorer /select
    Given a fake process runner
    When reveal("/out/deck-test.zip") runs on macOS
    Then the runner received ["open", "-R", "/out/deck-test.zip"]
    When reveal("C:\out\deck-test.zip") runs on Windows
    Then the runner received ["explorer", "/select,C:\out\deck-test.zip"]
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `forge_cubit.dart`, `forge_state.dart` | bloc_test | `test/features/forge/presentation/cubit/forge_cubit_test.dart` | 15 scénarios AC-1..6 |
| `forge_page.dart`, `widgets/*` | widget | `test/features/forge/presentation/forge_page_test.dart` | 8 scénarios AC-1..7 |
| `formats.dart`, `zip_naming.dart` | unitaire | `test/features/forge/presentation/formats_test.dart`, `test/features/forge/domain/zip_naming_test.dart` | AC-8 |
| `process_file_revealer.dart` | unitaire | `test/features/forge/data/process_file_revealer_test.dart` | AC-4 |
| `theme/forge_colors.dart` | unitaire | dans `forge_page_test.dart` | AC-7 |
| `domain/**` | garde | `domain_purity_test.dart` (FT-001) | AC-9 |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests | Code | Preuves |
|----|------------|---------------|-------|------|---------|
| 1 | Repos | Cubit ×2, Page ×1 | cubit, page | cubit, drop_zone, decklist_field, settings_row, forge_buttons | QA GO |
| 2 | Indicateur Upscayl | Cubit ×2, Page ×1 | cubit, page | upscayl_indicator | QA GO |
| 3 | En cours | Cubit ×3, Page ×1 | cubit, page | run_summary, step_list | QA GO |
| 4 | Terminé | Cubit ×3, Page ×2, Data ×1 | cubit, page, revealer | success_banner, warnings_panel, process_file_revealer | QA GO |
| 5 | Erreur | Cubit ×2, Page ×1 | cubit, page | error_card | QA GO |
| 6 | Réglages | Cubit ×3, Page ×1 | cubit, page | settings_panel | QA GO |
| 7 | Tokens | Page ×1 | page | theme/*, app.dart | QA GO |
| 8 | Formats | ×3 | formats, zip_naming | formats.dart, zip_naming.dart | QA GO |
| 9 | — | garde FT-001 | domain_purity | ports | QA GO |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-09-07 | Barre de titre dessinée (maquette) | Barre native de l'OS | § Référence design |
| 2026-09-07 | JetBrains Mono embarqué | Menlo / Consolas système | § Tokens |
| 2026-09-07 | Pipeline avant UI (ordre FT-001 hors scope) | UI d'abord sur ports abstraits, pipeline FT-003…007 | § Contexte, dettes |
| 2026-09-07 | Icônes Lucide (traits 1.5 px) de la maquette | Substitut **Material outlined** mappé dans `theme/forge_icons.dart` (un seul fichier à changer) ; seul le « loader » est redessiné (arc 3/4) — aucune dépendance icône hors EN-000 | § Gabarits, dette ci-dessous |
| 2026-09-07 | Entitlements macOS par défaut (`flutter create`) | `com.apple.security.files.user-selected.read-write` ajouté (Debug + Release) : sans lui, `file_picker` lève `ENTITLEMENT_NOT_FOUND` et le glisser-déposer ne peut pas lire le fichier — vu au premier `flutter run -d macos`, après QA | `[FIX]` post-QA ; l'entitlement réseau (`network.client`) viendra avec FT-003 |
| 2026-09-07 | Textes à largeur naturelle | Textes secondaires en `Flexible` + ellipse (bandeau succès, panneau Réglages, titres d'étape) : la fenêtre est redimensionnable (min 800×600) et les tests tournent en police Ahem | gabarits inchangés au 960×680 |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| `UnavailablePipeline` : parse réel puis `ForgeFailure.pipelineUnavailable` (copy provisoire « Pipeline indisponible ») | scénario AC-5 sur le `Failed` générique ; stub sous `data/provisional/` | FT-007 remplace le câblage dans `composition_root.dart` et supprime la variante `pipelineUnavailable` | partiellement 2026-09-07 : `PipelineUnavailable` et sa copy supprimés (FT-006) ; `ProvisionalPipeline` fait tout sauf l'upscale → reste FT-007 |
| `UnavailableUpscaylLocator` → `missing` | AC-2 `missing` | FT-005 | 2026-09-07 (FT-005, `UpscaylResolver`) |
| `UnavailableCacheInspector` → stats `null`, clear no-op | AC-6 « — » | FT-004 | 2026-09-07 (FT-004, `DiskImageCache`) |
| Réglages non persistés | AC-6 | chantier persistance | |
| Taille minimale de fenêtre non imposée (800×600) | — | si besoin, `window_manager` sur décision produit | |
| Icônes Material outlined à la place des traits Lucide | mapping isolé `forge_icons.dart` ; capture comparée à la maquette : lisibilité équivalente, épaisseur de trait légèrement supérieure | `lucide_icons` (dépendance à arbitrer) ou SVG inline si l'écart gêne | |
| Adaptateurs `file_picker_pickers.dart` et glisser-déposer non couverts par test | plugins natifs non exerçables en widget test ; build macOS debug vert (plugins compilés) ; vérification manuelle à faire au premier `flutter run -d macos` | test d'intégration si un bug apparaît | |

## Validation finale / preuves

- [x] `dart format .`
- [x] `flutter analyze`
- [x] `flutter test`
- [x] Design canonique figé (`refs/forge-ui/maquette/proxyforge.dc.html`)
- [x] QA exécutée (dont comparaison visuelle capture ↔ maquette, clair et sombre)

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-07 | GO | aucun — 9/9 ACs couverts par 60 tests sur SUT réel (dont 19 `bloc_test` Cubit, 10 widget page) ; matrice vérifiée ; captures 960×680 des 5 états × 2 thèmes comparées à la maquette (polices Inter + Menlo + MaterialIcons chargées) : gabarits, copy et tokens conformes ; un défaut corrigé (`[FIX]` champ Suffixe) ; `flutter build macos --debug` vert | `ce95a6e` |

### Preuves collées

```
$ dart format .
Formatted 57 files (0 changed) in 0.14 seconds.
$ flutter analyze
No issues found! (ran in 3.2s)
$ flutter test
00:01 +60: All tests passed!
$ flutter build macos --debug
✓ Built build/macos/Build/Products/Debug/proxyforge.app
```

Détail de la suite : 9 `decklist_parser`, 5 `card_key`, 8 `face_extractor`,
1 `domain_purity`, 3 `zip_naming`, 19 `forge_cubit`, 10 `forge_page`,
2 `formats`, 2 `process_file_revealer`, 1 smoke = 60.

Captures (scratchpad, non versionnées) : `1-repos`, `1b-repos-colle`,
`2-encours`, `3-termine`, `4-erreur`, `5-reglages` × clair / sombre.
Écarts visuels résiduels acceptés : icônes Material (journal), « Détecté
automatiquement » tronqué de quelques pixels dans le panneau à 400 px.

## Hors scope

- Toute implémentation réelle du pipeline (FT-003…FT-007).
- Persistance des réglages ; taille minimale de fenêtre ; barre de titre custom.
- Glisser-déposer natif via `desktop_drop` : **inclus** en câblage (`DropTarget`
  autour de la zone) mais non testé en widget test (limite de l'outil) —
  vérification manuelle en QA.

## Artefacts temporaires

- `refs/forge-ui/` : maquette **canonique**, reste après clôture.
- `plans/forge-ui/` : gitignored.
