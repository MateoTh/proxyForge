---
id: FT-130
title: "Langue d'affichage : l'anglais en plus du français, sur toutes les plateformes, en cinq lots"
status: approved
priority: high
assigned_to: "Matéo"
assigned_agent: "claude"
depends_on: [FT-079, FT-080, FT-100, FT-103, FT-106, FT-114]
evolves: "FT-100 (onglet Installation), FT-106 (onglet Ce navigateur), FT-103 (Réglages du téléphone) : une ligne « Langue de l’app » ajoutée"
created: 2026-12-20
updated: 2026-12-20
started: 2026-12-20
completed:
sdd_pipeline: proxyforge-sdd
phase: P5
---

# FT-130 : Langue d'affichage (français et anglais)

> **Spec validée par Matéo le 2026-12-20** (« Je valide tout »), avec les
> huit arbitrages A1 à A8 et les propositions des questions Q1 à Q3
> (planches traduites, `meta description` du web en anglais, libellé
> « Langue de l’app »).
>
> Branche `ft/langue-affichage` (worktree `../proxyforge-langue-affichage`,
> depuis `main` d5085b1). Une spec pour cinq lots (L0 à L4), livrés l'un
> après l'autre : chaque lot a sa boucle tests rouges → code → QA →
> captures. Rebase sur `main` avant la QA finale (l'icône cliquable,
> `ft/icone-accueil`, FT-129, est fusionnée dans `main` en 84a75ef ; branche
> rebasée dessus après L0). Pas de fusion dans
> `main`, pas de push, pas de tag, pas de mise en ligne sans le mot de
> Matéo.

## Contexte

Matéo veut présenter le site sur un Discord anglophone (demande du
2026-12-14). L'app n'existe qu'en français : les textes sont écrits en dur
dans le code. Constat sur `main` d5085b1 (2026-12-20) :

- aucun mécanisme de traduction : ni `flutter_localizations`, ni `intl`, ni
  `l10n.yaml`, ni `lib/l10n` ;
- au moins **533 chaînes accentuées dans 129 fichiers** de `lib/` (un
  minimum : les textes sans accent ne sont pas comptés). Elles sont
  surtout dans `formats.dart` (143), `deck_transfer_formats.dart` (53),
  `token_print_formats.dart` (43), `web_formats.dart` (20),
  `game_copy.dart` (19) et `mobile_formats.dart` (17) ; le reste est
  dispersé dans les widgets, le cubit et quelques libellés du domaine
  (`CardLanguage`, `BackPreset`, `CardFormat.label`, textes du PDF de
  `print_planner.dart`) ;
- les textes de Flutter lui-même (menu « Paste » d'un champ, page des
  licences) sont **déjà en anglais**, faute de `flutter_localizations` ;
- les réglages sont enregistrés sans dépendance (`ForgeSettings`, codec
  JSON sur disque, `web_settings_store` dans le navigateur) ;
- les tests vérifient **742 textes français** (`find.text('…')`, 70
  fichiers) ; ils montent souvent un `MaterialApp` nu, et l'environnement
  de test est en `en_US`.

À ne pas confondre avec la **langue des cartes** (FT-079, FT-080,
`CardLanguage`, « Langue des cartes » dans les Réglages) : c'est un autre
réglage, qui ne change pas.

## Décisions de Matéo (à ne pas rouvrir)

| Date | Décision |
|------|----------|
| 2026-12-14 | Toutes les plateformes d'un coup : web, desktop, mobile. |
| 2026-12-14 | Langue par défaut : celle du navigateur ou du système, repli sur l'anglais. |
| 2026-12-14 | Changement de langue dans les Réglages seulement. |
| 2026-12-20 | Partir de `main` sans attendre l'icône cliquable ; rebaser avant la QA. |
| 2026-12-20 | FT-128 close. Rangée d'abord sur cette branche (21b9c78), puis par `ft/icone-accueil` (6b4ed6b), fusionnée dans `main` (84a75ef) : au rebase, le commit de cette branche est retiré (double emploi). |
| 2026-12-20 | **A1** Mécanisme sans dépendance : une interface Dart, une version française, une version anglaise. Les textes de Flutter restent en anglais, comme aujourd'hui. |
| 2026-12-20 | **A2** Réglage minimal avec les composants existants : desktop et web, une ligne « Langue de l’app » à sélecteur « Français \| English » en tête de l'onglet Installation (Ce navigateur sur le web) ; téléphone et web étroit, une ligne qui ouvre une feuille à deux choix. Pas de choix « Automatique ». Pas de maquette Claude Design : captures avant / après sous `refs/langue-affichage/maquette/`. |
| 2026-12-20 | **A3** Lots dans l'ordre L0 socle, L1 accueil et textes des jeux, L2 flux, L3 Réglages et écrans secondaires, L4 erreurs et avertissements. Pas de mise en ligne avant L4. |
| 2026-12-20 | **A4** Claude traduit, Matéo relit sur les captures de chaque lot ; glossaire ci-dessous validé. |
| 2026-12-20 | **A5** Hors périmètre : noms de cartes, de jeux, de marques et de sources, licences, noms de fichiers, textes des sources d'images. Les phrases de crédit et de marque des jeux sont traduites. `// Jetons` reste écrit tel quel. |
| 2026-12-20 | **A6** Débordements : chaque écran rendu en anglais à 360 et 390 de large, en 1280 × 720 et en web étroit ; test de mesure des cases à largeur fixe ; captures. |
| 2026-12-20 | **A7** La mention « usage personnel, pas pour la revente » est traduite mot pour mot et signalée comme sujet ouvert. |
| 2026-12-20 | **Mention** : nouvelle formulation dans les deux langues (« Proxies pour jouer et tester un deck. Ils ne doivent pas être vendus comme des cartes authentiques. » / courte « Proxies, à ne pas vendre comme cartes authentiques. ») ; remplace A7 ; crédits et marques inchangés. |
| 2026-12-20 | **Q1** Les textes des planches couleur et de calibrage suivent la langue de l'app (L3). |
| 2026-12-20 | **Q2** La `meta description` de `web/index.html` passe en anglais : « Printable proxies from a decklist — Magic, Pokémon, Lorcana, Yu-Gi-Oh!, Riftbound » (L1). |
| 2026-12-20 | **Q3** Libellé « Langue de l’app » / « App language » partout ; groupe « Application » / « App » sur le téléphone. |
| 2026-12-20 | **A8** Formats : virgule → point, Mo / Go / Ko → MB / GB / KB, plus d'espace insécable, « » → “ ”, pluriels anglais ; mm, A4 / A3 / Letter et papier par défaut A4 inchangés. |

### Correction de l'agent (2026-12-20)

En présentant A5, l'agent a écrit « le PDF ne contient pas de texte ».
**C'est faux** : la planche de proxies n'en a pas, mais la **planche
couleur** et la **planche de calibrage** portent du texte français
(`print_planner.dart` : « proxyforge — Planche couleur · … », « imprimer
à 100 %, sans mise à l’échelle · … », « Gris (% d’encre) · CMJN purs ·
RVB », « Vibrance +20 % »…). Voir Q1.

## Questions pour Matéo (tranchées le 2026-12-20 : propositions retenues)

| # | Question | Proposition de l'agent |
|---|----------|------------------------|
| Q1 | Les textes imprimés sur la planche couleur et la planche de calibrage suivent-ils la langue de l'app ? | **Oui** : ce sont des consignes que l'utilisateur lit pour imprimer. Fait en L3. **Pivot du 2026-12-21** (décision de Matéo, « Suivre la langue ») : la planche de proxies aussi (« Verso », ligne de gabarit Silhouette). |
| Q2 | La balise `<meta name="description">` de `web/index.html` (aperçu d'un lien collé sur Discord) est en français et ne peut pas suivre la langue (elle est lue avant que l'app démarre). | **L'écrire en anglais** : « Printable proxies from a decklist — Magic, Pokémon, Lorcana, Yu-Gi-Oh!, Riftbound ». Le titre `proxyforge` ne change pas. Fait en L1. Le 2026-12-21, sur décision de Matéo (« En anglais »), la `description` de `web/manifest.json` prend la même phrase. |
| Q3 | Le libellé du réglage : « Langue de l’app » / « App language » partout (web compris), pour ne pas le confondre avec « Langue des cartes » ? | **Oui**, et le groupe du téléphone s'appelle « Application » / « App ». |

## Objectif

Toute l'app (desktop macOS et Windows, web large et étroit, iOS et
Android) s'affiche en français ou en anglais :

1. au premier lancement, dans la langue du système ou du navigateur si
   c'est le français ou l'anglais, sinon en anglais ;
2. l'utilisateur change de langue dans les Réglages ; le changement est
   immédiat et retenu d'un lancement à l'autre ;
3. **le français reste identique à aujourd'hui, au caractère près** ;
4. aucune mise en page ne change, hors la ligne du réglage.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-130-langue-affichage.md` | Source de vérité exécutable |
| 2 | Demande produit | Décisions de Matéo ci-dessus | Intention |
| 3 | Maquette | `refs/langue-affichage/maquette/` | Captures avant / après du réglage, figées ici |
| 4 | Écrans existants | Code de `main` d5085b1 et maquettes canoniques déjà en place (`refs/maquette/`, `refs/web-accueil/`, etc.) | Mise en page inchangée |
| 5 | Copy française | Le code de `main` d5085b1 | Reprise **au caractère près** |

## Référence design canonique

Seul élément nouveau : la ligne du réglage. Captures rendues par le
moteur Flutter (`tool/qa/ft130_reglage_langue_captures_test.dart`,
polices embarquées). Les captures « après » viennent d'un **prototype
jetable** posé dans `lib/`, capturé puis effacé (`git checkout -- lib`) :
rien de ce prototype n'est commité, le code est réécrit en TDD en L0.

| Flux / écran | Breakpoint | Avant | Après | Usage autorisé |
|--------------|------------|-------|-------|----------------|
| Réglages desktop, onglet Installation | 960 × 680, sombre et clair | `maquette/avant/d1-installation-*.png` | `maquette/apres/d1-installation-*.png` | Position, composants, espacements |
| Réglages web large, onglet Ce navigateur | 960 × 680, sombre et clair | `maquette/avant/w1-ce-navigateur-*.png` | `maquette/apres/w1-ce-navigateur-*.png` | idem |
| Réglages du téléphone (bas de liste) | 390 × 844, sombre et clair | `maquette/avant/m1-reglages-bas-*.png` | `maquette/apres/m1-reglages-bas-*.png`, `m1-reglages-feuille-*.png` | idem |
| Réglages du web étroit (bas de liste) | 390 × 844, sombre et clair | `maquette/avant/n1-web-etroit-reglages-bas-*.png` | `maquette/apres/n1-web-etroit-reglages-bas-*.png`, `n1-web-etroit-reglages-feuille-*.png` | idem |

Tous les autres écrans : **mise en page inchangée**, seule la langue des
textes change. Leur référence reste la maquette canonique de leur spec
d'origine.

## Contrat UI / copy / responsive

### Le réglage

| Flux / écran | Copy (fr / en) | Blocs / ordre | Composants partagés | Variantes | Notes |
|--------------|----------------|---------------|---------------------|-----------|-------|
| Desktop, onglet Installation | « Langue de l’app » / « App language » ; options « Français », « English » | **1re ligne** de l'onglet, puis un filet, puis « Dossier de sortie » (inchangé) | `_Row` (libellé `body` `fg3` à gauche) + `ForgeSegmented<DisplayLanguage>` (hauteur 32, padding 10), `_Divider` | sombre, clair | Option cochée = langue affichée |
| Web large, onglet Ce navigateur | idem | **1re ligne**, filet, puis « Images » (inchangé) | idem | idem | — |
| Téléphone et web étroit, écran Réglages | Titre de groupe « Application » / « App » ; ligne « Langue de l’app » / « App language », valeur = nom de la langue affichée ; feuille titrée « Langue de l’app » / « App language » | **Nouveau groupe en dernier**, après « Fichiers » et avant la ligne « Upscale indisponible… » (inchangée) | `_Title`, `_Row` avec chevron, `showMobileOptionSheet<DisplayLanguage>` | sombre, clair | Choisir ferme la feuille (comportement existant) |

Règles du réglage :

- les options s'écrivent **toujours dans leur propre langue** : « Français »
  et « English », jamais « Anglais » ni « French » ;
- l'option cochée est la langue **affichée** (celle du système tant que
  l'utilisateur n'a rien choisi) ;
- la ligne a une clé de test (`ForgeKeys.displayLanguage…`,
  `MobileKeys.rowDisplayLanguage`, `MobileKeys.displayLanguageOption(l)`).

### Glossaire validé (A4)

| Français | Anglais |
|----------|---------|
| proxy / proxies | proxy / proxies |
| planche | sheet |
| Forger (bouton) | Forge |
| jeton | token |
| traits de coupe | cut marks |
| repères d'angle / traits aux cartes | corner marks |
| massicot | paper trimmer |
| fond perdu | bleed |
| recto-verso | double-sided |
| dos de carte | card back |
| impressions (les versions d'une carte) | printings |
| Impression (le papier) | Print |
| exemplaires | copies |
| designs perso | custom designs |
| Aperçu / En cours / Terminé | Preview / Forging / Done |
| Réglages | Settings |
| decklist | decklist |
| upscale | upscale |
| planche de calibrage / planche couleur | calibration sheet / color sheet |
| Langue des cartes | Card language |
| Langue de l’app | App language |

Un terme absent du glossaire est proposé par l'agent dans la QA du lot où
il apparaît, et relu par Matéo sur les captures.

### Mention de l'accueil (A7)

Nouvelle formulation, décision de Matéo du 2026-12-20 (voir le journal de
pivot) ; crédits et marque inchangés à la suite.

| | Français | Anglais |
|---|----------|---------|
| Longue (ordinateur) | « Proxies pour jouer et tester un deck. Ils ne doivent pas être vendus comme des cartes authentiques. » | “Proxies for playing and testing a deck. They must not be sold as genuine cards.” |
| Courte (téléphone) | « Proxies, à ne pas vendre comme cartes authentiques. » | “Proxies, not to be sold as genuine cards.” |

### Typographie et formats (A8)

| Sujet | Français (inchangé) | Anglais |
|-------|---------------------|---------|
| Décimale | `1,3 Go`, `63,5 × 88 mm` | `1.3 GB`, `63.5 × 88 mm` |
| Unités d'octets | `Ko`, `Mo`, `Go` | `KB`, `MB`, `GB` |
| Espace avant unité et ponctuation haute | insécable (`412 Mo`, ` :`) | espace normal avant l'unité (`412 MB`), aucune avant `:` `;` `!` `?` |
| Guillemets | « … » | “…” |
| Apostrophe | ’ (typographique, comme aujourd'hui) | ’ |
| Pluriel à 0 | « 0 carte » | « 0 cards » |
| Pourcentage | `100 %` | `100%` |
| mm, A4, A3, Letter, Tabloid, ×2, ×4 | inchangés | inchangés |
| Papier par défaut | A4 | A4 (indépendant de la langue) |
| Dates | l'app n'en affiche aucune | — |

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| « Langue » seul | se confond avec « Langue des cartes » | « Langue de l’app » |
| « Anglais » / « French » dans le sélecteur | une langue se nomme dans sa langue | « English » / « Français » |
| Toute reformulation du français | non-régression au caractère près | le texte de `main` d5085b1 |
| Une reformulation de la mention | sujet ouvert de Matéo | la traduction mot pour mot |

## Invariants de cohérence

- **I1** Le français affiché est identique à celui de `main` d5085b1, au
  caractère près, sur tous les écrans.
- **I2** Aucun widget ne change de taille, de place ni de style, hors
  l'ajout du réglage.
- **I3** Une seule source de textes par langue : aucun texte d'interface
  écrit en dur hors de `lib/l10n/` (liste d'exceptions tenue à jour, voir
  AC-7).
- **I4** Changer de langue ne réinitialise rien : panneau des Réglages
  ouvert, défilement, decklist saisie, Aperçu, forge en cours restent
  tels quels.
- **I5** La langue d'affichage ne touche ni la langue des cartes, ni les
  requêtes aux sources, ni les fichiers produits (noms, ZIP, decklist
  copiée).
- **I6** Les tests ne touchent pas au réseau.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| `DisplayLanguage` | enum | `fr` | textes français de `main` | `display_language_test` |
| `DisplayLanguage` | enum | `en` | textes anglais | idem |
| `ForgeSettings.displayLanguage` | `DisplayLanguage?` | `null` | suivre le système / le navigateur (défaut, et ancien fichier de réglages) | `settings_codec_test` |
| `ForgeSettings.displayLanguage` | | `fr` / `en` | choix de l'utilisateur, prioritaire sur le système | idem |
| Langues du système | `List<Locale>` | première dont `languageCode` est `fr` | `fr` (fr_FR, fr_CA, fr_BE, fr_CH…) | `resolve_display_language_test` |
| | | première dont `languageCode` est `en` | `en` (en_US, en_GB…) | idem |
| | | ordre `[de, fr, en]` | `fr` (la première **connue** l'emporte) | idem |
| | | aucune connue (`de`, `ja`), liste vide | `en` (repli) | idem |
| Valeur enregistrée inconnue (`"de"`, nombre, absente) | | | `null` → suivre le système | `settings_codec_test` |
| Sans portée de langue dans l'arbre (tests qui montent un `MaterialApp` nu) | | | **français** (repli de l'outillage, jamais atteint dans l'app : la racine pose toujours la portée, AC-5) | `app_strings_scope_test` |

Variantes **exclues** : toute langue autre que `fr` et `en` ; un choix
« Automatique » (A2) ; la langue par jeu.

## Persistance

| Flux | Stockage | Succès | Échec | Notes |
|------|----------|--------|-------|-------|
| Choisir une langue (desktop, mobile) | `ForgeSettings` → codec JSON → fichier de réglages existant | relu au lancement suivant | écriture ratée : comportement existant des réglages (la langue reste choisie pour la session) | clé `displayLanguage` : `"fr"`, `"en"`, ou absente |
| Choisir une langue (web) | `web_settings_store` existant | relu à la visite suivante dans le même navigateur | idem | idem |
| Ancien fichier sans la clé | — | `null` : on suit le système | — | compatibilité ascendante |

## Critères d'acceptation

### L0 — Socle

- [ ] **AC-1** Résolution : sans choix enregistré, la langue est celle de
      la première langue du système (desktop, mobile) ou du navigateur
      (web) qui est `fr` ou `en`, sinon `en` (tableau des variantes).
      Preuve : tests purs de `resolveDisplayLanguage`.
- [ ] **AC-2** Choix retenu : `ForgeSettings.displayLanguage` est écrit et
      relu par les deux stores ; ancien fichier et valeur inconnue →
      `null`. Preuve : tests du codec et des stores (fakes, sans disque
      réel ni navigateur).
- [ ] **AC-3** Réglage desktop et web large : la ligne « Langue de l’app »
      est la première de l'onglet Installation (desktop) et Ce navigateur
      (web), conforme aux captures `apres/d1-*` et `apres/w1-*` ; l'option
      cochée est la langue affichée ; toucher l'autre option appelle
      `ForgeCubit.setDisplayLanguage`. Preuve : tests de widget.
- [ ] **AC-4** Réglage téléphone et web étroit : groupe « Application » en
      dernier, ligne « Langue de l’app » avec la langue affichée en
      valeur, feuille à deux choix conforme aux captures `apres/m1-*` et
      `apres/n1-*` ; choisir ferme la feuille et appelle le cubit. Preuve :
      tests de widget.
- [ ] **AC-5** Bascule immédiate, partout : après le choix, tout l'arbre
      (dialogues et feuilles compris) s'affiche dans la nouvelle langue,
      sans relance et sans perdre l'état (I4) ; `MaterialApp.locale` suit ;
      sur le web, l'attribut `lang` de `<html>` vaut `fr` ou `en` (port
      injecté, fake en test). Preuve : test de widget sur
      `ProxyforgeApp` (Réglages ouverts, bascule, panneau toujours ouvert),
      test du port web.
- [ ] **AC-6** Complétude : `AppStrings` est une interface abstraite ; ses
      deux implémentations (`AppStringsFr`, `AppStringsEn`) doivent tout
      définir, sinon le code ne compile pas. Un test lit la source de
      `app_strings_en.dart` et échoue s'il y trouve un texte français
      (accents, « », mots-outils français), hors une liste nommée (noms
      propres : « Pokémon », « Français »…). Preuve : compilation +
      `app_strings_en_source_test`.
- [x] **AC-7** Rien d'oublié : un test parcourt `lib/` et échoue sur toute
      chaîne d'interface française hors de `lib/l10n/`. Exceptions
      nommées et justifiées dans le test (expressions régulières des
      analyseurs de decklist, tables de translittération du ticket, noms
      de fichiers, `// Jetons`, journaux techniques). La liste des
      fichiers encore à traduire **se vide lot après lot** ; à la fin de
      L4 elle est vide. Preuve : `no_hardcoded_copy_test`.
- [ ] **AC-8** Non-régression française : la suite existante passe **sans
      qu'aucune vérification ne change** ; ses 742 `find.text` français
      restent tels quels. Seuls changements permis dans `test/` :
      l'outillage (`flutter_test_config.dart` fixe les langues du système
      à `fr_FR` pour la suite, les fakes reçoivent le champ
      `displayLanguage`), listés dans la QA. Preuve : `flutter test` collé.

### L1 — Accueil et textes des jeux

- [x] **AC-9** Accueil desktop, accueil web (large, étroit, grand
      écran), accueil du téléphone, barre web, mention, sélecteur de jeu
      et bulle « Nouveau », ainsi que les textes `GameCopy` des six jeux
      (Magic, Pokémon, Lorcana, Yu-Gi-Oh!, Riftbound, One Piece) :
      rendus en anglais sans texte français, en français à l'identique.
      Q2 appliquée si Matéo l'accepte. Preuve : tests de rendu dans les
      deux langues, captures en anglais.

### L2 — Flux

- [x] **AC-10** En cours, Terminé, Aperçu (grille, jetons, designs perso,
      zoom), choix des arts (éventail, panneau des impressions, filtres,
      catégories), choix du dos, export et import du deck, sur desktop, web
      et téléphone : mêmes preuves qu'AC-9.

### L3 — Réglages et écrans secondaires

- [x] **AC-11** Réglages (les trois onglets, le téléphone, le web),
      dialogues, impression thermique des jetons (téléphone), bandeau de
      mise à jour (Windows), à propos ; textes des planches couleur et de
      calibrage si Q1 est acceptée : mêmes preuves qu'AC-9 (et test du
      texte du `PrintPlan` dans les deux langues).

### L4 — Erreurs et avertissements

- [x] **AC-12** Messages d'erreur (`failureTitle`, cartes introuvables,
      erreurs de source), avertissements, notices de decklist, messages
      brefs (copié, annuler) : mêmes preuves qu'AC-9 ; `no_hardcoded_copy_test`
      sans fichier restant.

### Transverses

- [x] **AC-13** Formats : les fonctions de format (octets, mm, nombres,
      pluriels, typographie) donnent le tableau « Typographie et formats »
      dans les deux langues. Preuve : tests purs, cas par cas.
- [ ] **AC-14** Longueurs : chaque écran des lots, rendu en anglais à
      360 × 780, 390 × 844, 1280 × 720 et en web étroit (390), ne déborde
      pas (Flutter fait échouer le test au premier débordement) ; un test
      mesure, pour chaque texte placé dans une case à largeur fixe
      (boutons, sélecteurs, puces, onglets), que l'anglais tient dans la
      case. Preuve : tests collés, captures.
- [x] **AC-15** Hors périmètre tenu (A5, I5) : en anglais, la decklist
      copiée écrit toujours `// Jetons`, les noms de fichiers et du ZIP sont
      inchangés, les noms de cartes et de jeux ne sont pas traduits, les
      requêtes aux sources sont les mêmes. Preuve : tests.
- [ ] **AC-16** Captures en anglais de chaque écran : desktop (1280 × 720),
      web large et étroit, téléphone (390 × 844), sombre et clair, sous
      `refs/langue-affichage/qa/`. Preuve : fichiers, relus par Matéo.
- [ ] **AC-17** Qualité : `dart format .` sans changement ; `flutter
      analyze` sans erreur ni avertissement nouveau ; suite verte (hors
      dette connue « AC-7 Kill » de `process_upscale_runner`, instable).
- [ ] **AC-18** Essai réel de Matéo : app macOS, web (Chrome en anglais et
      en français), iPhone ou simulateur ; Windows après le premier push
      autorisé.

## Cible de convergence

### Architecture cible

```
lib/l10n/
  display_language.dart        enum DisplayLanguage { fr, en } + resolveDisplayLanguage(List<Locale>)
  app_strings.dart             abstract interface class AppStrings (textes et fonctions de format)
  app_strings_fr.dart          AppStringsFr : le français de main, recopié au caractère près
  app_strings_en.dart          AppStringsEn : l'anglais
  app_strings_scope.dart       InheritedWidget ; AppStrings.of(context) (repli français sans portée)
```

- **Accès** : `AppStrings.of(context)` (ou `context.strings`). La portée
  est posée dans `MaterialApp.builder` de `ProxyforgeApp`, au-dessus du
  navigateur : dialogues et feuilles l'ont aussi. Les widgets qui
  l'utilisent se reconstruisent quand la langue change, sans perdre leur
  état (I4).
- **Fonctions de format** : celles de `formats.dart`, `web_formats.dart`,
  `mobile_formats.dart`, `deck_transfer_formats.dart`,
  `token_print_formats.dart` deviennent des membres de `AppStrings` ; le
  corps français est recopié tel quel dans `AppStringsFr`.
- **Textes des jeux** : `GameCopy` prend la langue (une instance par jeu
  et par langue, ou des membres qui reçoivent `AppStrings`), même
  principe.
- **Domaine** : plus de texte d'interface dans le domaine. Les libellés de
  `CardLanguage`, `BackPreset` et `CardFormat.label` passent en
  présentation (`strings.cardLanguageName(l)`…) ; `PrintPlanner` reçoit
  les textes des planches (Q1) au lieu de les écrire en dur ; le cubit
  émet des états, jamais du texte.
- **Langue** : `ForgeCubit.setDisplayLanguage(DisplayLanguage)` écrit le
  réglage ; `ProxyforgeApp` calcule la langue affichée =
  `settings.displayLanguage ?? resolveDisplayLanguage(langues du système)`
  et suit le changement des langues du système
  (`didChangeLocales`) tant que rien n'est choisi.
- **Web** : un port `DocumentLanguage` (implémentation web : attribut
  `lang` de `<html>` ; ailleurs : rien), injecté par la racine.

Alternative écartée : un objet global `S.current` lu par les fonctions de
format sans contexte. Moins de changements, mais l'arbre ne se
reconstruirait pas tout seul à la bascule (il faudrait tout marquer à
reconstruire ou tout réinitialiser, contraire à I4) et l'état global
fuirait d'un test à l'autre.

### Reliquats / dépréciations

- Les constantes `const String …` des fichiers de formats disparaissent
  au fil des lots ; leurs appelants passent par `AppStrings`.
- `const Text(settingsTitle)` et semblables perdent leur `const`.

## Spécification technique

### Fichiers impactés (prévision)

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| 1, 6 | l10n | `lib/l10n/*.dart` | créer |
| 2 | domaine / data | `forge_settings.dart`, `settings_codec.dart`, `json_settings_store.dart`, `web/web_settings_store.dart` | étendre |
| 3, 4 | présentation | `widgets/settings_panel.dart`, `mobile/screens/mobile_settings_screen.dart`, `forge_keys.dart`, `mobile/mobile_keys.dart`, `forge_page.dart`, `mobile/mobile_forge_page.dart` | étendre |
| 3, 4, 5 | cubit | `cubit/forge_cubit.dart` | `setDisplayLanguage` |
| 5 | app | `app/app.dart`, `main.dart`, racines de composition, port `DocumentLanguage` (web) | étendre |
| 9–12 | présentation | `formats.dart`, `web/web_formats.dart`, `mobile/mobile_formats.dart`, `deck_transfer_formats.dart`, `game_copy.dart`, `games/*.dart`, `token_print_formats.dart`, widgets et écrans appelants | migrer lot par lot |
| 11 | domaine | `print_planner.dart` (si Q1) | textes injectés |
| 11 | domaine | `card_language.dart`, `print_settings.dart` (`BackPreset`), `card_format.dart` | libellés vers la présentation |
| 1 (Q2) | web | `web/index.html` | `meta description` en anglais |
| 8 | tests | `test/flutter_test_config.dart` | langues du système `fr_FR` |

## Précédents réutilisés

| Mécanisme | Précédent | Réutilisé |
|-----------|-----------|-----------|
| Portée posée dans `MaterialApp.builder` pour toutes les routes | `GameScope`, `CardFormatScope`, `MotionScope` (`app/app.dart`) | étendu (même place) |
| Réglage retenu | `ForgeSettings.game`, `preferredLanguage` + `settings_codec.dart` | étendu |
| Ligne libellé + sélecteur | « Recto-verso » (`settings_panel.dart`, `_Row` + `ForgeSegmented`) | tel quel |
| Ligne + feuille d'options | « Papier », « Langue des cartes » (`mobile_settings_screen.dart`, `showMobileOptionSheet`) | tel quel |
| Lecture d'un réglage du système suivie en direct | « moins de mouvement » (FT-128, `SystemMotion`, `didChange…`) | même principe |
| Captures hors suite | `tool/qa/ft100_*`, `ft103_*` | repris dans `ft130_*` |

## Scénarios BDD de cadrage

### Couche domaine

```gherkin
Feature: Langue d'affichage

  Scenario: AC-1 - langue du système connue
    Given les langues du système sont [fr_CA]
    When la langue affichée est résolue sans choix enregistré
    Then elle vaut fr

  Scenario: AC-1 - première langue connue
    Given les langues du système sont [de_DE, en_GB, fr_FR]
    Then la langue affichée vaut en

  Scenario: AC-1 - repli sur l'anglais
    Given les langues du système sont [ja_JP] (ou aucune)
    Then la langue affichée vaut en

  Scenario: AC-2 - choix retenu
    Given le réglage displayLanguage vaut en
    When les réglages sont écrits puis relus
    Then displayLanguage vaut en

  Scenario: AC-2 - ancien fichier
    Given un fichier de réglages sans la clé displayLanguage
    When il est relu
    Then displayLanguage vaut null et la langue suit le système

  Scenario: AC-13 - octets
    Then 412 000 000 octets s'écrivent « 412 Mo » en fr et « 412 MB » en en
    And 1 300 000 000 octets s'écrivent « 1,3 Go » en fr et « 1.3 GB » en en
```

### Couche présentation

```gherkin
Feature: Réglage de la langue

  Scenario: AC-3 - desktop
    Given les Réglages ouverts sur l'onglet Installation, langue affichée fr
    Then la première ligne est « Langue de l’app » avec « Français » coché
    When je touche « English »
    Then le cubit reçoit setDisplayLanguage(en)

  Scenario: AC-4 - téléphone
    Given l'écran Réglages du téléphone, langue affichée en
    Then le dernier groupe « App » a la ligne « App language » valant « English »
    When je touche la ligne puis « Français »
    Then la feuille se ferme et le cubit reçoit setDisplayLanguage(fr)

  Scenario: AC-5 - bascule sans perte d'état
    Given l'app en fr, Réglages ouverts, une decklist saisie
    When la langue passe à en
    Then le titre du panneau est « Settings », le panneau est toujours ouvert
    And la decklist saisie est toujours là

  Scenario: AC-9 à AC-12 - chaque écran dans les deux langues
    Given un écran du lot rendu en en à 360, 390, 1280 × 720 et web étroit
    Then aucun débordement et aucun texte français
    When il est rendu en fr
    Then ses textes sont ceux de main d5085b1

  Scenario: AC-15 - decklist copiée en anglais
    Given l'app en en et un deck avec des jetons
    When je copie la decklist
    Then la section des jetons s'intitule « // Jetons »
```

## Tests requis

| Fichier lib | Couche de test | Fichier de test | Cas minimum |
|-------------|----------------|-----------------|-------------|
| `l10n/display_language.dart` | unitaire | `test/l10n/display_language_test.dart` | variantes AC-1 |
| `l10n/app_strings_en.dart` | source | `test/l10n/app_strings_en_source_test.dart` | AC-6 |
| `lib/**` | source | `test/l10n/no_hardcoded_copy_test.dart` | AC-7, liste par lot |
| `l10n/app_strings_scope.dart` | widget | `test/l10n/app_strings_scope_test.dart` | portée, repli fr sans portée, reconstruction |
| `settings_codec.dart`, stores | unitaire | tests existants du codec et des stores, étendus | AC-2 |
| `forge_cubit.dart` | bloc_test | `test/features/forge/presentation/cubit/display_language_cubit_test.dart` | `setDisplayLanguage` écrit et émet |
| `settings_panel.dart`, `mobile_settings_screen.dart` | widget | `test/features/forge/presentation/display_language_setting_test.dart` | AC-3, AC-4 |
| `app/app.dart` | widget | `test/app/display_language_app_test.dart` | AC-5, `lang` web (fake) |
| fonctions de format | unitaire | `test/l10n/formats_by_language_test.dart` | AC-13 |
| écrans des lots | widget | `test/l10n/screens_in_english_test.dart` (un groupe par lot) | AC-9 à AC-12, AC-14 |
| cases à largeur fixe | widget | `test/l10n/fixed_width_fit_test.dart` | AC-14 |
| export decklist, noms de fichiers | unitaire | `test/l10n/out_of_scope_test.dart` | AC-15 |

Les tests n'utilisent ni réseau ni disque réel (fakes de `test/support/`).

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios | Tests | Code | Preuves |
|----|------------|-----------|-------|------|---------|
| 1 | — | AC-1 ×3 | `display_language_test` | `display_language.dart` | suite collée |
| 2 | — | AC-2 ×2 | codec, stores | settings, codec, stores | idem |
| 3 | Réglage desktop | AC-3 | `display_language_setting_test` | `settings_panel.dart` | idem + captures |
| 4 | Réglage téléphone | AC-4 | idem | `mobile_settings_screen.dart` | idem |
| 5 | — | AC-5 | `display_language_app_test` | `app.dart`, port web | idem |
| 6 | — | — | compilation, `app_strings_en_source_test` | `lib/l10n/` | idem |
| 7 | — | — | `no_hardcoded_copy_test` | tous les lots | idem |
| 8 | Copy fr | — | suite existante | — | suite collée |
| 9–12 | Glossaire, mention | AC-9…12 | `screens_in_english_test` | lots L1–L4 | idem + captures |
| 13 | Typographie | AC-13 | `formats_by_language_test` | `AppStrings*` | idem |
| 14 | — | AC-9…12 | `screens_in_english_test`, `fixed_width_fit_test` | — | idem + captures |
| 15 | — | AC-15 | `out_of_scope_test` | — | idem |
| 16 | — | — | `tool/qa/ft130_*` | — | captures |
| 17 | — | — | — | — | format, analyze, test collés |
| 18 | — | — | — | — | GO de Matéo |

## Relecture adversariale (2026-12-20)

| # | Risque relevé | Règle ajoutée |
|---|---------------|---------------|
| R1 | L'environnement de test est en `en_US` : avec le repli sur l'anglais, les tests qui montent `ProxyforgeApp` passeraient en anglais et casseraient. | `flutter_test_config.dart` fixe `fr_FR` pour la suite (AC-8) ; les tests de l'anglais le demandent explicitement. |
| R2 | Beaucoup de tests montent un `MaterialApp` nu, sans la portée. | Repli **français** sans portée (outillage seulement) ; AC-5 prouve que l'app pose toujours la portée, dialogues compris. |
| R3 | Recopier le français à la main peut glisser un caractère (espace insécable, apostrophe ’, tiret —). | Les textes sont **déplacés** (couper-coller), pas retapés ; les 742 `find.text` et un test qui compare, pour chaque fonction de format, la sortie française avant et après sur des cas fixés (instantané pris en P3 sur `main`). |
| R4 | Le cubit et le domaine produisent du texte (« désactivé », `print_planner`, `UnsupportedError`). | Le texte d'interface sort du domaine (Architecture cible) ; les messages techniques jamais affichés (`UnsupportedError`, `ArgumentError`) restent tels quels et sont listés comme exceptions d'AC-7. |
| R5 | Un widget qui lit les textes dans `initState` ne suivrait pas la bascule. | Lecture dans `build` ou `didChangeDependencies` ; AC-5 bascule avec les Réglages ouverts et un dialogue. |
| R6 | La langue du système change pendant que l'app tourne. | Tant que rien n'est choisi, la langue suit (`didChangeLocales`) ; un choix l'emporte ensuite. |
| R7 | Le web étroit utilise l'écran Réglages du téléphone. | AC-4 couvre les deux (captures `n1-*`). |
| R8 | Les textes des jeux contiennent des noms propres et des marques. | Noms et marques jamais traduits (A5) ; seules les phrases autour le sont ; AC-15. |
| R9 | Une chaîne anglaise oubliée resterait en français. | Compilation (interface abstraite) + `app_strings_en_source_test` + `no_hardcoded_copy_test` + captures. |
| R10 | Le libellé « Langue » se confond avec la langue des cartes. | « Langue de l’app » (Q3). |
| R11 | L'icône cliquable arrivera sur `main` pendant le chantier, avec ses propres textes. | Rebase avant la QA ; ses textes migrés dans le lot concerné ; `no_hardcoded_copy_test` les attrape. |
| R12 | Un texte anglais plus long casse une case à largeur fixe que les tests de débordement ne voient pas (ellipse silencieuse). | `fixed_width_fit_test` mesure le texte entier contre la case (AC-14). |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-12-20 | Numéro FT-129 (pris le même jour par l'icône cliquable, `ft/icone-accueil`, spec commitée à 15 h 41, avant celle-ci à 15 h 52) | **FT-130**, décision de Matéo (« Langue passe en FT-130 »), transmise par la session de l'icône à 16 h 02 ; les commits c6d4509, 774aaaa et e6f9d16 disent encore FT-129 | spec, tests, `tool/qa/ft130_*` renommés |
| 2026-12-20 | `lib/l10n/display_language.dart` (Architecture cible) | L'enum `DisplayLanguage` et `resolveDisplayLanguage` vont dans le domaine (`domain/models/display_language.dart`) : `ForgeSettings` en dépend, et le domaine ne dépend pas de `lib/l10n`. La résolution prend des codes de langue (Dart pur) ; la racine lui passe `Locale.languageCode` | AC-1 |
| 2026-12-20 | « `MaterialApp.locale` suit » (AC-5) | **Non posé** : sans `flutter_localizations` (A1), Material ne connaît que l'anglais ; une `locale` française ferait chercher des textes Material absents. La langue passe par `AppStringsScope` seule | AC-5 |
| 2026-12-20 | Tests de longueur avec la police d'essai par défaut | Avec les **polices de l'app** (`loadBundledFonts`, comme les outils de captures et FT-091) : la police d'essai dessine chaque lettre en carré ; elle faisait déborder de 26 px, à 360 de large et en français sur `main`, la ligne « Enregistrer les PDF dans » qui tient avec la vraie police | AC-14 |
| 2026-12-20 | « Le PDF ne contient pas de texte » (présentation d'A5) | Les planches couleur et de calibrage en ont : Q1 | A5, AC-11 |
| 2026-12-20 | Comparer seulement les textes identiques en français et en anglais (tests d'écran) | Aussi : **aucun français dans le rendu anglais** (`showsFrench`) : une phrase à moitié traduite (« or drop a .txt ou un deck .zip ») diffère du français et passait | AC-9 à AC-12 |
| 2026-12-20 | Détails d'étape d'En cours écrits en français par `ForgeCubit` (formats) | `ForgeCubit.strings` (français par défaut, les tests du cubit ne changent pas), posé par la racine de l'app à chaque changement de langue : le cubit écrit « 68 lines, 71 cards » en anglais | AC-10 |
| 2026-12-20 | Le banc ne tenait pour neutres que des textes entiers (noms, lignes d'exemple) | Il retire aussi noms propres des scènes, codes (`CMM 641`), fichiers (`deck-test.pdf`), `p. 1` et chiffres : un texte sans lettre restante est neutre (« 2ED 162 », « 11 / 19 images » restent comparés s'il reste un mot) | AC-10 à AC-12 |
| 2026-12-20 | Mention de l'accueil traduite mot pour mot, français inchangé (A7) | Nouvelle mention de Matéo en français et en anglais (« pas comme des cartes authentiques » au lieu de « pas pour la revente ») : seule exception voulue à « le français reste identique » ; pivot de FT-089 et FT-105 | A7, contrat « Mention de l'accueil », Hors scope ; `game_copy_fr.dart`, `app_strings_en.dart`, `web_mention.dart` (commentaire) ; tests `web_formats_test`, `lorcana_presentation_test`, nouveau `test/l10n/mention_test.dart` |
| 2026-12-20 | FT-089 AC-2 « à 1280 × 800, le pied est visible » | La mention française fait trois lignes à 1280 × 800 et dépasse le pli ; elle n'y tenait déjà pas avant (boîte plafonnée par `SliverFillRemaining`, mesurée sur toute la largeur de la page : « affilié. » coupé, sans défilement possible). Décision de Matéo (« Corrige le défilement ») : le pied se mesure à la largeur de la colonne, la page défile jusqu'à la fin de la mention. Le test d'AC-2 garde la carte Decklist visible sans défiler, et un nouveau test vérifie qu'aucune ligne de la mention n'est coupée et qu'elle se lit entière en bas de page (1280 × 800, 1440 × 900) | `web_home_view.dart` ; `web_home_test.dart` |
| 2026-12-21 | Libellés de `BackPreset` déplacés du domaine vers la présentation (Architecture cible) | Le domaine garde `BackPreset.label` (le test `print_settings_test` le lit, AC-8) comme source du français : `AppStringsFr.backPresetLabel` lui délègue, l'anglais est dans `SettingsStringsEn` ; aucun écran ne lit plus `label`. Le domaine reste dans la liste d'attente d'AC-7 jusqu'à L4 | AC-7, AC-11 |
| 2026-12-21 | Avis de l'accueil desktop (upscale désactivé, moteur indisponible) en L4 | Traduit en L3 : visible derrière le panneau des Réglages | AC-11, AC-12 |
| 2026-12-21 | Le banc cherche le français dans le texte entier | Il le cherche après avoir retiré noms propres et noms de fichiers (`frenchLeft`) : les fichiers sont des exceptions d'AC-7 (`proxyforge-planche-couleur.pdf`) | AC-11, AC-12 |
| 2026-12-21 | Q1 : « la planche de proxies reste sans texte » ; puis, en L3, laissée en français en attendant | Décision de Matéo (« Suivre la langue ») : « Verso » / « Back » sous les pages verso et la ligne de gabarit Silhouette (« Silhouette template … · sheet 1 ») suivent la langue de l'app. `ForgeRequest.sheetTexts` (français par défaut, comme `PrintPlanner.texts`) : le cubit y met `strings.sheetTexts`, l'orchestrateur construit le plan avec. Les noms de fichiers (`deck-recto-verso.pdf`…) ne changent pas (exceptions d'AC-7) | Q1, AC-11 ; `forge_request.dart`, `forge_orchestrator.dart`, `forge_cubit.dart` ; tests `forge_orchestrator_test` (groupe FT-130), `sheet_texts_test` (groupe du cubit), outil `tool/qa/ft130_q1_proxies_test.dart` |
| 2026-12-21 | Libellés du domaine (`CardLanguage`, `BackPreset`) gardés tels quels dans le domaine jusqu'à L4 (pivot de L3) | Leur français va dans `lib/l10n/fr/domain_labels_fr.dart`, déplacé tel quel ; le domaine garde les getters `label`, `adjective`, `inLabel` qui y délèguent (ses tests les lisent, aucun n'est adapté), comme il délègue déjà à `SheetTextsFr` ; aucun écran ne les lit | AC-7, AC-8 ; `card_language.dart`, `print_settings.dart` |
| 2026-12-21 | AC-7 : exceptions par fichier entier pour les messages techniques | Exceptions par fichier seulement pour ce qui est du français par nature (expressions régulières des analyseurs, table du ticket, `// Jetons`) ; ailleurs, **textes exacts tolérés** un par un (`technical` : en-tête envoyé à Scryfall, nom de la planche couleur, messages jamais affichés) ; un test vérifie que chacun existe encore. Toute nouvelle chaîne française de ces fichiers reste repérée | AC-7 ; `no_hardcoded_copy_test.dart` |
| 2026-12-21 | Carte d'erreur : textes propres à L4 | « Réessayer » et « Modifier la decklist » reprennent `retryLabel` et `doneEditDecklistLabel` (« Retry », « Edit the decklist »), déjà traduits, même français | AC-12 |
| 2026-12-23 | Relecture du site en ligne en anglais, à la demande de Matéo : le titre « Your proxies Magic, ready to print. » était du mot à mot → « Proxies for Magic, ready to print. » ; l'écran de chargement et son message d'échec, restés en français, suivent la langue du navigateur (anglais par défaut ; un choix fait dans les Réglages n'est pas lu à ce stade). Suite 3 655 verts, build web regardé en anglais, français et allemand | aucun | 9ba1fe08 |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Textes de Flutter en anglais même en français (A1, état actuel conservé) | — | hors chantier : `flutter_localizations` si Matéo le veut un jour | — |

## Réalisation

### L0 — Socle (2026-12-20)

- **Domaine** : `DisplayLanguage` (`fr`, `en`, code, nom dans sa langue),
  `resolveDisplayLanguage` ; `ForgeSettings.displayLanguage` (`null` :
  suivre le système), écrit et relu par `SettingsCodec` (absent → valeur
  initiale ; inconnu ou mal formé → `null`) ; les deux stores passent par
  le codec.
- **Cubit** : `setDisplayLanguage` (rien si la langue ne change pas ; le
  reste de l'état ne bouge pas).
- **`lib/l10n/`** : `AppStrings` (interface abstraite), `AppStringsFr`,
  `AppStringsEn`, `AppStringsScope` (InheritedWidget, notifie au
  changement de langue). Textes de L0 : titre des Réglages, « Langue de
  l’app » / « App language », « Application » / « App ».
- **Racine** : `ProxyforgeApp` devient un `StatefulWidget` observateur
  (`didChangeLocales`) ; langue affichée = choix, sinon système, sinon
  anglais ; portée posée dans `MaterialApp.builder` ; sur le web,
  `writeDocumentLanguage` écrit `<html lang>` (`dart:js_interop`, import
  conditionnel, rien hors navigateur), seulement quand la langue change.
- **Réglages** : desktop et web large, ligne en tête de l'onglet
  (`ForgeKeys.displayLanguageRow`, segments `ForgeKeys.segment(langue)`) ;
  téléphone et web étroit, groupe « Application » en dernier
  (`MobileKeys.rowDisplayLanguage`, `MobileKeys.displayLanguageOption`).
  La constante `settingsTitle` de `mobile_formats.dart` disparaît.
- **Tests adaptés (AC-8)** : un seul,
  `mobile/mobile_language_test.dart` (FT-079 AC-8) : il exigeait **un**
  « Français » à l'écran ; la nouvelle ligne affiche aussi « Français ».
  La recherche est restreinte à la ligne « Langue des cartes » : même
  vérification, rien d'affaibli. Outillage : `test/flutter_test_config.dart`.
- **Captures** : `refs/langue-affichage/qa/l0/fr/` et `…/en/` (12 chacune).
  Les 12 captures françaises sont **identiques octet pour octet** aux
  captures « après » de la maquette (`cmp`).
- **Essai dans un navigateur** (build web de la branche, Chrome du
  volet, langues `fr`, `fr-FR`) : `<html lang="fr">` au chargement ;
  « English » dans Ce navigateur → titre « Settings », « App language »,
  panneau resté ouvert, `lang="en"` ; après rechargement : toujours `en`.
- **Vu au passage, hors chantier** : `dart format --set-exit-if-changed .`
  reformate `tool/qa/ft128_l2_frames_test.dart` et
  `tool/qa/ft128_l3_frames_test.dart`, déjà sur `main` (non touchés ici).

### L1 — Accueil et textes des jeux (2026-12-20)

- **Migration** : le français de l'accueil est **déplacé tel quel** sous
  `lib/l10n/fr/` (`game_copy_fr`, `formats_fr`, `web_formats_fr`,
  `mobile_formats_fr`, `token_print_formats_fr`,
  `deck_transfer_formats_fr`, `game_texts_fr`) et ré-exporté depuis les
  fichiers d'origine (les tests existants compilent sans changement) ;
  comparaison ligne à ligne du retiré et du déplacé : identiques.
  `AppStringsFr` délègue à ce code ; `AppStringsEn` traduit.
- **Textes des jeux** : `GameCopy` porte une langue ; crédit, source
  contactée, mention, étape de résolution, retour à la source et
  introuvables viennent d'`AppStrings`. Chaque jeu a ses phrases
  anglaises (`lib/l10n/en/game_texts_en.dart`) ; `GamePresentation.copyFor`
  donne la langue voulue ; `GameScope.copyOf` suit la langue affichée.
- **Écrans branchés** : accueil desktop et web (titre, accroche, carte
  Decklist, dépôt `.zip`, exemple, ligne d'état, étapes, slug de la
  planche, boutons), barre web (Version Windows, bulle d'aide, Réglages,
  libellé de la marque), sélecteur de jeu et bulle « Nouveau », avis de
  jeu, avis des lignes non reconnues, accueil et Repos du téléphone,
  accueil Jetons (cartes d'entrée, imprimante).
- **Q2** : `meta description` de `web/index.html` en anglais. Le
  `description` de `web/manifest.json` (même phrase française) n'était
  pas dans Q2 : inchangé, à trancher par Matéo.
  **Tranché le 2026-12-21** (« En anglais ») : même phrase que la balise
  de la page (2da3fbb, 21976ea ; test `web_metadata_test`).
- **Termes hors glossaire proposés** (à relire sur les captures) :
  « Deck proxies » (Proxies d'un deck), « Thermal tokens » (Jetons
  thermiques), « Mini Bluetooth printer », « No paired printer » (Aucune
  imprimante associée), « · last used », « Scryfall lookup » (Résolution
  Scryfall), « Got it » (Compris), « Back to home » (Revenir à
  l'accueil), « Windows version », « Clear the field » (Vider le champ),
  « Try with an example » / « Try an example ».
- **État intermédiaire connu (anglais seulement)** : les écrans de L2 à
  L4 sont encore en français, mais les morceaux tirés des textes du jeu y
  sont déjà en anglais (« Rien n'est envoyé ailleurs : only Scryfall is
  contacted. » dans Ce navigateur, « Scryfall lookup » dans En cours). En
  français, rien ne change. Pas de mise en ligne avant L4 (A3).
- **Tests adaptés** : EN-005 AC-1 (`test/app/platform_files_test.dart`)
  attend la description anglaise décidée en Q2 ; FT-130 AC-3
  (`display_language_setting_test.dart`, test de L0) cherche « Settings »
  dans le panneau, car la barre web le dit aussi depuis L1.
- **Captures** : `refs/langue-affichage/qa/l1/fr/` et `…/en/` (17
  chacune, dont 3 en sombre). Les 17 françaises sont **identiques octet
  pour octet** à celles produites par le même outil au commit des tests
  (1f38099, code de L0, sans le code de L1).
- **Essai dans un navigateur** (build web release de la branche, langues
  du navigateur `fr`, `fr-FR`, choix « English » gardé depuis L0) :
  accueil en anglais, `description` anglaise, exemple chargé (« Example
  loaded — … », « Clear ») ; « Français » dans Ce navigateur → accueil en
  français aussitôt, `<html lang="fr">`.

### L2 — Flux (2026-12-20)

- **Migration** : 273 déclarations françaises du flux (formats,
  `deck_transfer_formats`, `mobile_formats`, `web_formats`,
  `token_print_formats`, avec leurs aides privées) **déplacées telles
  quelles** sous `lib/l10n/fr/` ; lignes retirées = lignes ajoutées
  (814). Interface `FlowStrings` (que `AppStrings` étend), mixin
  `FlowStringsFr` qui délègue au français, mixins `FlowStringsEn` et
  `DeckTransferStringsEn` écrits à la main. Les noms des langues des
  cartes (`CardLanguage.label`, domaine) passent par
  `cardLanguageLabel` : « English », « French »… en anglais.
- **Écrans branchés** : En cours (desktop, web, téléphone), Terminé et
  ses avertissements, Aperçu (grille, éventail, tuiles, bande des
  impressions, filtres et catégories, sélecteur « Langue » et sa bulle,
  langue de repli, jetons et « Au dos de », choix du dos), zoom, designs
  perso (import, cadrage, renommage, suppression, Mes designs), bandeau
  d'annulation, menu Exporter, lecture et refus d'un deck `.zip`,
  dialogue de conflits, feuilles du téléphone.
- **Cubit** : `ForgeCubit.strings` (voir le journal de pivot) ; preuve
  dans le navigateur : « 8 lines, 25 cards », « 11 found »,
  « 12 / 12 images » pendant une vraie forge.
- **Termes hors glossaire proposés** (à relire sur les captures) :
  « Show in Finder » (Révéler dans le Finder), « Copy 2 of 2 »
  (Exemplaire 2 sur 2), « Apply to all 2 copies », « This copy » (Cet
  exemplaire), « Full art » (Pleine illustration), « Inverted frame »
  (Cadre inversé), « Custom » (puce Perso), « My designs » (Mes designs),
  « Card preview » (Aperçu des cartes, téléphone), « tap a copy to
  choose it », « EN only » (pas en FR), « Last sheet not full » (Dernière
  feuille incomplète), « Edit the decklist », « Cancel the import »,
  « Mine » / « The imported deck’s » (Le mien / Celui du deck importé),
  « Export the deck (.zip) ». Dates du dialogue de conflits au format ISO
  en anglais (« created 2026-12-09 »), comme A8 le prévoit pour les
  nombres.
- **Tests adaptés** : FT-095 AC-7 (`test/features/forge/zip_removed_test.dart`,
  garde « aucun zip hors du deck en ZIP ») accepte
  `lib/l10n/fr/deck_transfer_formats_fr.dart` et
  `lib/l10n/en/deck_transfer_strings_en.dart` : ce sont les textes du
  deck en ZIP déjà autorisés (FT-121), déplacés et traduits ; l'anglais du
  deck en ZIP est rangé à part pour que le reste de l'anglais reste sous
  la garde. Liste d'attente d'AC-7 : 38 → 28 fichiers.
- **Hors L2, encore en français** (L3, L4) : Réglages, avertissements de
  l'écran d'erreur, cartes d'erreur, impression thermique, mise à jour,
  échantillon de rendu des Réglages (« désactivé », « indisponible »).
- **Captures** : `refs/langue-affichage/qa/l2/fr/` et `…/en/` (30
  chacune, dont 3 en sombre). Les 30 françaises sont **identiques octet
  pour octet** à celles du même outil au commit des tests (6aac349, sans
  le code de L2) ; les 17 de L1 (français et anglais) sont inchangées.
- **Essai dans un navigateur** (build web release de la branche) :
  « English » dans Ce navigateur, exemple chargé, Aperçu, panneau des
  impressions de Sol Ring (« Copy », « 144 printings », « Selected »),
  forge réelle (En cours puis Terminé « 4 sheets »), menu Exporter,
  avertissements dépliés : tout en anglais, console sans erreur ;
  « Français » → Terminé en français aussitôt (« 4 planches »).

### Mention d'usage (2026-12-20, décision de Matéo)

- Nouvelle mention, longue et courte, en français et en anglais (voir
  « Mention de l'accueil » et le journal de pivot) ; crédits et marques
  inchangés. Plus aucune copie de l'ancienne dans `lib` ni dans les tests
  (restent les maquettes HTML et prompts de `refs/`, et la spec FT-121,
  documents d'époque non modifiés).
- Accueil web large : le pied se mesure à la largeur de la colonne ; à
  1280 × 800 la mention française (trois lignes) se lit en entier en bas
  de page (vérifié dans le navigateur, avant : « affilié. » coupé).
- Tests adaptés : `web_formats_test` (mentions de Magic),
  `lorcana_presentation_test` (mention courte de Lorcana), FT-089 AC-2
  dans `web_home_test` (la mention n'est plus exigée sous le pli, test
  ajouté pour la mention entière) ; nouveau `test/l10n/mention_test.dart`.
- Captures : `refs/langue-affichage/qa/mention/fr|en/` (accueil web
  1280 × 800, grand écran, web étroit 390 et 360) ; celles de L1 qui
  montrent la mention sont refaites, celles de L2 inchangées.
- Preuves : `dart format` 704 fichiers (0 changé), `flutter analyze`
  0 error 0 warning, `flutter test` +3158 −1 (AC-7 Kill, instable connu),
  build web OK.

### L3 — Réglages et écrans secondaires (2026-12-21)

- **Migration** : 147 déclarations françaises (formats, `mobile_formats`,
  `web_formats`, `token_print_formats`, avec leurs aides privées) et le
  français du bandeau de mise à jour (`update_keys.dart`) **déplacés tels
  quels** sous `lib/l10n/fr/`. Interfaces `SettingsStrings` et
  `TokenPrintStrings` (qu'`AppStrings` étend), mixins français qui
  délèguent au français déplacé, mixins anglais `SettingsStringsEn` et
  `TokenPrintStringsEn` écrits à la main. Ajoutés à la main : titres et
  libellés écrits en dur dans le panneau desktop (Impression, Papier, Fond
  perdu, Recto-verso, Traits de coupe, Dos de carte, Vider le cache, À
  propos, Licences, Dossier de sortie, Modifier…, Moteur d’upscale et ses
  deux lignes de crédit), libellés des dos intégrés
  (`backPresetLabel`), noms des langues des cartes du sélecteur
  (`cardLanguageLabel`, déjà là depuis L2).
- **Planches (Q1)** : `SheetTexts` (domaine, interface) que
  `PrintPlanner` reçoit (`texts`, `SheetTextsFr` par défaut, donc tous les
  tests du planificateur inchangés) ; `SheetTextsFr` reprend tel quel le
  français du planificateur, `SheetTextsEn` l'anglais (« Color sheet »,
  « print at 100%, no scaling », « Midtones », « Gray (% ink) · pure CMYK ·
  RGB », pastilles C M Y K R G B, « Back », « Silhouette template … ·
  calibration »). Le cubit passe `strings.sheetTexts` à la planche couleur
  et à la planche de calibrage, et écrit dans la langue affichée la raison
  d'une ligne absente (« turned off », « unavailable », « failed »).
  PDF des deux planches dans les deux langues :
  `refs/langue-affichage/qa/l3/planches/`.
- **Écrans branchés** : Réglages desktop (Deck, Rendu, Installation : notes
  de recto-verso et de Silhouette, planche de calibrage et ses états,
  échantillon Avant / Après, upscale de l'illustration, couleur
  d'impression, planche couleur et ses états, moteur, dossier, cache, à
  propos), onglet Ce navigateur du web, Réglages du téléphone et du web
  étroit avec leurs feuilles (papier, fond perdu, recto-verso, découpe,
  traits, dos, langue des cartes, couleur), bandeau de mise à jour
  (Windows), impression thermique (recherche et ses messages, série,
  aperçu d'un ticket, choix de l'imprimante dans ses six états, impression
  en cours, en pause, terminée et ses quatre échecs, bande, réglages
  d'impression).
- **Avancé de L4** : l'avis de l'accueil desktop sous la carte Decklist
  (« Upscale désactivé » / « Réactiver », « Moteur d’upscale
  indisponible » / « Continuer sans upscale ») : il est visible derrière le
  panneau des Réglages dans les scènes de L3.
- **Termes hors glossaire proposés** (à relire sur les captures) :
  « Setup » (onglet Installation), « Render » (Rendu), « This browser »
  (Ce navigateur), « Cutting » (Découpe), « Paper trimmer » / « Press »
  (Massicot / Presse, depuis L1), « Straight » / « Rounded » (Droits /
  Arrondis), « Print color » (Couleur d’impression), « Midtones » (Tons
  moyens), « Official » / « Plain classic » (Officiel / Classique uni),
  « Built into the app » (Intégré à l’application), « Turn back on »
  (Réactiver), « Skip this version » (Ignorer cette version),
  « Supported » (Compatible), « Medium » (Normal, noirceur), « DARKNESS »
  (NOIRCEUR), « PAIRED PRINTER » (IMPRIMANTE ASSOCIÉE), « 2 artworks »
  (2 illustrations), « Search again » (Relancer).
- **Tests adaptés** : `test/features/forge/presentation/display_language_setting_test.dart`
  (test FT-130 d'AC-3, écrit en L0) : sur le web, l'onglet Ce navigateur a
  son bloc « Settings » (« Réglages » en français, deux fois aussi), le
  test attend donc deux « Settings » sur le web et un sur le desktop.
  Banc d'écran (`screen_harness.dart`) : noms neutres des scènes de L3
  (jetons, imprimantes, modèle, auteur, codes de langue, papiers, chemins,
  mots identiques dans les deux langues : « Silhouette », « Proxy »,
  « Vibrance », « Images », « tickets ») et `frenchLeft`, qui cherche le
  français après avoir retiré noms et fichiers (exceptions d'AC-7 :
  « Sheet written: proxyforge-planche-couleur.pdf »). Liste d'attente
  d'AC-7 : 28 → 23 fichiers ; la table de translittération du ticket
  (`ticket_text.dart`) passe en exception nommée, comme AC-7 le prévoit.
- **Point à trancher (Matéo)** : Q1 partait de « la planche de proxies n'a
  pas de texte ». Elle en a deux : « Verso » sous la première colonne des
  pages verso, et, en Silhouette, « Gabarit Silhouette a4-… · feuille 1 »
  sur chaque recto. L3 traduit les planches couleur et de calibrage comme
  décidé ; la planche de proxies reste en français tant que tu n'as pas
  tranché.
  **Tranché le 2026-12-21** (« Suivre la langue ») : la planche de proxies
  suit la langue de l'app (voir le journal de pivot) ; PDF de relecture
  `refs/langue-affichage/qa/l3/planches/planche-proxies-{fr,en}.pdf`.
- **Hors L3, encore en français** (L4) : messages d'erreur
  (`failureTitle`, `failureBody`, cartes d'erreur, « Réessayer »,
  « Modifier la decklist »), erreurs des sources, notices de decklist,
  avertissements de l'écran d'erreur, raison d'un échec de planche
  (« Planche impossible : <raison> » affiche la raison brute).
- **Captures** : `refs/langue-affichage/qa/l3/fr/` et `…/en/` (30
  chacune, dont 3 en sombre). Les 30 françaises sont **identiques octet
  pour octet** à celles du même outil au commit des tests (db9f929, sans
  le code de L3) ; celles de L1 (17) et de L2 (30) en français sont
  inchangées.

### L4 — Erreurs et avertissements (2026-12-21)

- **Erreurs bloquantes** : `failureTitle` et `failureBody` sur
  `AppStrings` (français délégué à `formats_fr.dart`, déplacé tel quel) ;
  cartes d'erreur desktop et mobile branchées dessus, avec `retryLabel` et
  `doneEditDecklistLabel`. En anglais : « Can’t reach Scryfall »,
  « No card recognized », « Couldn’t write the file » ; « api.scryfall.com
  didn’t answer after 3 attempts (30 s timeout). Check your network
  connection, then try again. » ; guillemets “1 Card name (SET) 123” ;
  « The file … could not be written: … ».
- **Avertissements de Terminé, avis de decklist illisible, moteur
  absent** : déjà en anglais depuis L2 et L3 ; les scènes de L4 le
  prouvent (desktop, web, téléphone et web étroit à 390 et 360).
- **AC-7** : liste d'attente vide. Le français restant de `formats.dart`
  et `mobile_formats.dart` (39 déclarations, plus lues par aucun écran)
  passe tel quel dans `lib/l10n/fr` ; libellés du domaine dans
  `domain_labels_fr.dart` (journal de pivot). Exceptions nommées : les
  deux analyseurs de decklist, `// Jetons`, la table du ticket ; textes
  exacts tolérés : l'en-tête `User-Agent` envoyé à Scryfall (AC-15), le
  nom de la planche couleur, et treize messages techniques jamais
  affichés (`StateError`, `UnsupportedError`, `ArgumentError`, `assert`,
  détails d'un rejet de source, raison d'un échec du moteur, raison d'un
  aperçu de rendu impossible).
- **AC-13** : `formats_by_language_test` (octets, pourcentage, pluriel à
  0, guillemets, deux-points) ; les formats étaient déjà conformes depuis
  L2 et L3, le test en est la preuve.
- **AC-15** : `out_of_scope_test` (« // Jetons », noms des planches et du
  ZIP, noms de jeux et de sources, demande de forge identique hors textes
  des planches) et, dans `forge_orchestrator_test`, noms des PDF du run et
  « // Jetons » du `.decklist.txt` en anglais. Déjà tenu : aucun code
  changé pour AC-15.
- **Reste brut, à savoir** : une raison technique peut apparaître telle
  quelle à la fin de « Couldn’t write the file » ou de « Planche
  impossible : <raison> » (texte de l'exception, souvent du système, en
  anglais) ; les messages techniques en français ne sont jamais censés
  y arriver. `CardFormat.label` écrit une décimale avec une virgule ;
  aucun jeu actuel n'a de dimension décimale (63 × 88, 59 × 86).
- **Rebase** sur `main` 8ae1868 (FT-129 rangée dans `specs/done`) :
  sans conflit ; `specs/active` ne contient plus que FT-130.
- **Captures** : `refs/langue-affichage/qa/l4/fr/` et `…/en/` (22
  chacune, dont 3 en sombre). Les 22 françaises sont **identiques octet
  pour octet** à celles du commit des tests (41606e7 avant rebase) ;
  celles de L1 (17), L2 (30) et L3 (30) refaites après le code de L4 :
  inchangées.

## Validation finale / preuves

- [ ] `dart format .`
- [ ] `flutter analyze`
- [ ] `flutter test`
- [x] Design canonique figé : `refs/langue-affichage/maquette/`
- [ ] QA exécutée, lot par lot

### Preuves L0 (2026-12-20, branche rebasée sur `main` 84a75ef)

```
$ dart format .            → Formatted 721 files (0 changed)
$ flutter analyze          → 214 issues found (infos de dépréciation seules ; 0 error, 0 warning)
$ flutter test (L0 seuls)  → 00:02 +49: All tests passed!
$ flutter test             → 01:15 +3040 -1 (AC-7 Kill de process_upscale_runner, instable, connu sur main)
$ flutter build web --release → ✓ Built build/web
$ flutter test tool/qa/ft130_reglage_langue_captures_test.dart --dart-define=LANG=fr|en → +8 ×2
$ cmp maquette/apres/*.png qa/l0/fr/*.png → 12 identiques
```

Avant le rebase (HEAD 171cb2e) : suite +3003 −1 (même échec).

### Preuves L1 (2026-12-20)

```
$ dart format --set-exit-if-changed lib test tool/qa/ft130_l1_captures_test.dart → 697 files (0 changed)
$ flutter analyze          → 218 issues found (infos seules ; 0 error, 0 warning)
$ flutter test test/l10n   → +37 (dont 29 scènes L1 rendues en français et en anglais)
$ flutter test             → +3070 -1 (AC-7 Kill de process_upscale_runner, instable, connu sur main)
$ flutter build web --release → ✓ Built build/web
$ flutter test tool/qa/ft130_l1_captures_test.dart --dart-define=LANG=fr|en → +17 ×2
$ cmp (1f38099, LANG=fr) qa/l1/fr/*.png → 17 comparées, 0 différente
```

Rouge d'abord : au commit des tests (1f38099), 54 textes identiques en
français et en anglais sur les scènes de L1, Q2 et la liste d'attente
d'AC-7 en échec.

### Preuves L2 (2026-12-20)

```
$ dart format --set-exit-if-changed lib test tool/qa/ft130_l1_captures_test.dart tool/qa/ft130_l2_captures_test.dart → 705 files (0 changed)
$ flutter analyze          → 219 issues found (infos seules ; 0 error, 0 warning ; aucune nouvelle par rapport à 6aac349)
$ flutter test test/l10n   → +122 (81 scènes du flux, 29 de L1, détails d'étape du cubit)
$ flutter test             → 02:00 +3151 -1 (AC-7 Kill de process_upscale_runner, instable, connu sur main)
$ flutter build web --release → ✓ Built build/web
$ flutter test tool/qa/ft130_l2_captures_test.dart --dart-define=LANG=fr|en → +30 ×2
$ cmp (6aac349, LANG=fr) qa/l2/fr/*.png → 30 comparées, 0 différente
$ cmp (HEAD, LANG=fr|en) qa/l1/*/*.png → 17 + 17 comparées, 0 différente
```

Rouge d'abord : au commit des tests (6aac349), les 81 scènes du flux en
échec, 174 textes distincts identiques ou encore en français.

### Preuves L3 (2026-12-21)

```
$ dart format --set-exit-if-changed lib test tool/qa/ft130_l1_captures_test.dart tool/qa/ft130_l2_captures_test.dart tool/qa/ft130_l3_captures_test.dart tool/qa/ft130_l3_planches_test.dart → 721 files (0 changed)
$ flutter analyze          → 223 issues found (infos seules : 219 dépréciations de material.dart, 4 prefer_initializing_formals déjà là à be739cb ; 0 error, 0 warning)
$ flutter test test/l10n   → +264 (119 scènes de L3, 81 de L2, 29 de L1, 20 tests des planches)
$ flutter test             → 01:43 +3298 (tout vert ; AC-7 Kill, instable, est passé cette fois)
$ flutter build web --release → ✓ Built build/web
$ flutter test tool/qa/ft130_l3_captures_test.dart --dart-define=LANG=fr|en → +30 ×2
$ cmp (db9f929, LANG=fr) qa/l3/fr/*.png → 30 comparées, 0 différente
$ cmp (HEAD, LANG=fr) qa/l1/fr, qa/l2/fr → 17 + 30 comparées, 0 différente
$ flutter test tool/qa/ft130_l3_planches_test.dart → 4 PDF (planche couleur A4, planche de calibrage A4 Silhouette, fr et en)
```

Rouge d'abord : au commit des tests (db9f929), les 119 scènes de L3 en
échec sur du français restant en anglais, et le test des planches ne
compilait pas (`SheetTextsFr`, `SheetTextsEn`, `PrintPlanner.texts`
absents).

Essai dans un navigateur (build web release de la branche, 1211 × 908) :
Réglages ouverts, « English » dans This browser → panneau, barre et
accueil en anglais aussitôt ; onglets Deck (« Paper trimmer », « Double-
sided », « Corner marks », « Card back », « Card language ») et Render
(« Print color », « Neutral », « 0 · 0% », « Load a deck: the sheet uses
its first card. ») ; retour à « Français » immédiat ; console sans
erreur ; navigateur laissé en français.

### Preuves du pivot Q1 — planche de proxies (2026-12-21)

```
$ flutter test (ed81f02, tests seuls) → forge_orchestrator_test et sheet_texts_test ne compilent pas (ForgeRequest.sheetTexts absent)
$ flutter test test/features/forge/domain/forge_orchestrator_test.dart test/l10n/sheet_texts_test.dart → +60 (tout vert)
$ dart format --set-exit-if-changed lib test tool/qa/ft130_q1_proxies_test.dart → 718 files (0 changed)
$ flutter analyze → 223 issues found (infos seules, comme à 8c14a44 ; 0 error, 0 warning)
$ flutter test → 01:12 +3301 -1 : seul échec AC-7 Kill (process_upscale_runner_test, délai de 30 s dépassé) ; fichiers jamais touchés par la branche, même échec sur main 8ae1868 (worktree temporaire, deux essais) : instable, hors FT-130
$ flutter test tool/qa/ft130_q1_proxies_test.dart → planche-proxies-fr.pdf : « Gabarit Silhouette a4-standard-v5.studio3 · feuille 1 » / « Verso » ; planche-proxies-en.pdf : « Silhouette template a4-standard-v5.studio3 · sheet 1 » / « Back » (texte lu avec PDFKit)
```

### Preuves L4 (2026-12-21, branche rebasée sur `main` 8ae1868)

```
$ flutter test (41606e7, tests seuls) → screens_errors_test : les 26 scènes à carte d'erreur en échec (« Réessayer », « Modifier la decklist », « Scryfall injoignable », « Aucune carte reconnue », « Écriture impossible » et leurs textes restés en français) ; formats_by_language_test ne compile pas (failureTitle, failureBody absents d'AppStrings) ; no_hardcoded_copy_test : card_language, print_settings, formats, mobile_formats, error_card encore en français
$ flutter test test/l10n   → +323 (tout vert ; dont 43 scènes de L4, AC-7 liste vide, AC-13, AC-15)
$ dart format --set-exit-if-changed lib test tool/qa/ft130_*.dart → 729 files (0 changed)
$ flutter analyze          → 224 issues found (infos seules : 220 dépréciations de material.dart, dont 1 de plus pour l'outil de captures L4, 4 prefer_initializing_formals déjà là ; 0 error, 0 warning)
$ flutter test             → 01:28 +3359 -1 : seul échec AC-7 Kill (process_upscale_runner_test, délai de 30 s), en échec aussi sur main 8ae1868 ; relancé : même résultat
$ flutter build web --release → ✓ Built build/web
$ flutter test tool/qa/ft130_l4_captures_test.dart --dart-define=LANG=fr|en → +22 ×2
$ cmp (41606e7, LANG=fr) qa/l4/fr/*.png → 22 comparées, 0 différente
$ cmp (après le code de L4, LANG=fr) qa/l1/fr, qa/l2/fr, qa/l3/fr → 17 + 30 + 30 comparées, 0 différente
```

Essai dans un navigateur (build web release de la branche rebasée,
1211 × 908) : Réglages, « English » dans This browser → accueil, barre et
panneau en anglais ; une adresse Moxfield collée → « No card
recognized » sous le champ ; retour à « Français » immédiat ; console
sans erreur ; navigateur laissé en français, champ vidé.

### Tableau des verdicts QA

| Date | Lot | Verdict | Points bloquants | HEAD attesté |
|------|-----|---------|------------------|--------------|
| 2026-12-20 | L0 | **en attente de l'essai réel** : AC-1 à AC-8 verts pour le socle (49 tests FT-130) ; AC-14 vert pour le réglage ; AC-7 : 45 fichiers encore à traduire (L1 à L4) | essai réel de Matéo (macOS, web, iPhone) ; Windows non compilé avant un push autorisé | f6a52e5 |
| 2026-12-20 | L1 | **en attente de l'essai réel** : AC-9 vert (29 scènes, six jeux), Q2 appliquée, AC-14 vert sur ces écrans ; AC-7 : 38 fichiers encore à traduire (L2 à L4) | relecture des termes proposés sur les captures ; essai réel de Matéo | 05c43ec |
| 2026-12-20 | L2 | **en attente de l'essai réel** : AC-10 vert (81 scènes : desktop, web large, téléphone et web étroit à 390 et 360), détails d'étape du cubit dans la langue affichée, AC-14 vert sur ces écrans ; AC-7 : 28 fichiers encore à traduire (L3, L4) | relecture des termes proposés sur les captures ; essai réel de Matéo | 36929e7 |
| 2026-12-21 | L3 | **en attente de l'essai réel** : AC-11 vert (119 scènes : Réglages desktop, web, téléphone et web étroit à 390 et 360 avec leurs feuilles, bandeau de mise à jour, impression thermique), planches couleur et de calibrage dans la langue de l'app (Q1), AC-14 vert sur ces écrans ; AC-7 : 23 fichiers encore à traduire (L4) | relecture des termes proposés sur les captures ; planche de proxies (« Verso », gabarit Silhouette) à trancher ; essai réel de Matéo | 2672758 |
| 2026-12-21 | Pivot Q1 | **en attente de l'essai réel** : la planche de proxies suit la langue de l'app (« Back », « Silhouette template … · sheet n »), français inchangé ; suite verte hors AC-7 Kill, instable aussi sur main | essai réel de Matéo (un PDF de proxies en anglais) | ded6015 |
| 2026-12-21 | L4 | **en attente de l'essai réel** : AC-12 vert (43 scènes : erreurs bloquantes, decklist illisible, avertissements de Terminé, moteur absent, desktop, web, téléphone et web étroit à 390 et 360), AC-7 vert (liste d'attente vide), AC-13 et AC-15 verts ; branche rebasée sur main 8ae1868 | relecture des termes proposés sur les captures ; essai réel de Matéo (macOS, web, iPhone) ; Windows après un push autorisé | e604c31 |
| 2026-12-21 | Essai réel macOS | **macOS : bon d'après Matéo** (« ça parait bien ») : app release de la branche (9570f0d, moteur embarqué) lancée avec le système en anglais | essais web et iPhone (AC-18) ; Windows après un push autorisé ; relecture des termes | 9570f0d |
| 2026-12-21 | Essai réel web | **web : bon d'après Matéo** (« ça parait bon ») : build web release de la branche servi en local, app passée en anglais | essai iPhone (AC-18) ; Windows après un push autorisé ; relecture des termes | 0c0ed77 |
| 2026-12-21 | Essai réel iPhone | **iPhone (simulateur) : bon d'après Matéo** (« ça parait bon ») : build debug de la branche sur iPhone 17 Pro, passée en anglais dans les Réglages. AC-18 : macOS, web et iPhone faits ; reste Windows après un push autorisé | Windows (AC-18) ; relecture des termes ; fusion, push et mise en ligne sur le mot de Matéo | 4383d6c |
| 2026-12-21 | Fusion | **Fusionné dans main** (8c23ef3, commit de fusion, sur le mot de Matéo « Fusionne dans main ») ; arbre identique à `ft/langue-affichage` 0eca085, preuves de QA valables telles quelles ; **non poussé** (main 31 commits devant origin/main) | Windows après un push autorisé ; push, tag et mise en ligne sur le mot de Matéo ; clôture (P7) sur sa décision | 8c23ef3 |
| 2026-12-21 | Push | **main poussée sur origin** (8ae1868..e7fa1d3) sur le mot de Matéo (« Pousse main ») ; aucun workflow déclenché (packaging Windows inchangé, site publié seulement sur un tag `v…`) | essai Windows : installeur à construire (tag de version ou lancement manuel du workflow « Windows release ») ; mise en ligne (tag) sur le mot de Matéo ; clôture (P7) sur sa décision | e7fa1d3 |

## Hors scope

- Toute langue autre que le français et l'anglais.
- La refonte des Réglages (sujet à part de Matéo) : seule la ligne du
  réglage est ajoutée.
- Les textes de Flutter lui-même (A1).
- Noms de cartes, de jeux, de marques et de sources ; licences ; noms de
  fichiers ; textes renvoyés par les sources ; `// Jetons` écrit dans la
  decklist copiée.
- Toute conversion en pouces ; un papier par défaut qui dépendrait de la
  langue.
- La mise en ligne (sur le mot de Matéo, après L4).

## Artefacts temporaires

- `refs/langue-affichage/maquette/` : **canonique** (référence du réglage),
  gardée à la clôture.
- `refs/langue-affichage/qa/` : captures de QA, purgées ou gardées à la
  clôture sur décision de Matéo.
- `tool/qa/ft130_*` : outils de capture hors suite.
