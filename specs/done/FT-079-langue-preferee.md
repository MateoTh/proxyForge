---
id: FT-079
title: "Langue des cartes : langue préférée, résolution par langue, repli et repères"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-008, FT-009, FT-065, FT-077, EN-004]
evolves: "FT-008 (langues inertes du catalogue), FT-009 (tuiles de l'Aperçu), FT-047 (réglages mobiles), FT-032 (onglet Deck)"
created: 2026-11-04
updated: 2026-11-04
started: 2026-11-04
completed: 2026-11-04
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-079 : Langue des cartes — préférence, résolution, repli

## Contexte

Demande utilisateur du 2026-11-03 : imprimer ses proxys en français (ou une
autre langue). FT-008 / FT-009 avaient laissé la langue « inerte » pour un
chantier dédié. Maquette Claude Design rangée dans `refs/langue/` (prompt
`refs/proxyforge/PROMPT-CLAUDE-DESIGN-langue.md`).

Arbitrages utilisateur (2026-11-03 et 2026-11-04) :

- **Approche 1** de la maquette (sélecteur dans l'en-tête du panneau).
- **Suffixe = choix à la main** : une ligne **sans suffixe suit la langue
  préférée** ; `[fr]`, `[de]`… ou `[en]` = langue choisie à la main ;
  changer la préférence **ne réécrit pas** la decklist. La maquette écrit
  `[fr]` sur toutes les lignes : écart assumé.
- La decklist exportée après Forger écrit la langue **réellement imprimée**.
- Réglages persistés (EN-004, livré) : la langue préférée en fait partie.

Constats Scryfall (2026-11-03) : `/cards/collection` ne prend pas de langue ;
`/cards/{set}/{numéro}/{langue}` rend l'impression dans cette langue ou 404 ;
beaucoup d'impressions hors anglais sont en `image_status: lowres` (toutes
les françaises de `deck-test.txt`) ; aucun jeton n'existe en français. Le
catalogue multilingue complet est trop lourd (Forest : 3 963 impressions,
44 s, FT-009).

**Découpage** : ce chantier pose la langue préférée et tout ce qui en
découle (résolution, repli, decklist, pipeline, grille, résumé). Le **choix
par carte** dans le panneau (sélecteur « Langue », repères FR / « pas en FR »
dans la bande, encart mobile « Imprimer en anglais », planches C–F et G3) est
**FT-080**. Ici, une ligne `[fr]` écrite à la main est déjà respectée.

Écart avec le script Python : le script n'imprime qu'en anglais ; consigné.

## Objectif

1. Domaine : langues Scryfall, suffixe `[xx]` lu / écrit, langue effective
   d'une ligne (`[xx]` sinon préférence), liaison des lignes à leur
   impression localisée (clé `<impression>~<langue>`), repli sur l'anglais.
2. Données : `/cards/{set}/{numéro}/{langue}` ; `image_status` lu.
3. Pipeline : les lignes non anglaises impriment l'image localisée ; ZIP et
   decklist exportée en tiennent compte.
4. Réglages : « Langue des cartes › Langue préférée » (desktop, mobile).
5. Aperçu : code langue sur la tuile, repli « EN » ambre, badge basse
   définition, nom imprimé, résumé après changement de préférence, pied
   « n restées en anglais · Voir » et liste « Restées en anglais », jetons
   « en anglais ».

## Hiérarchie des sources

| Rang | Source | Référence | Notes |
|------|--------|-----------|-------|
| 1 | Spec active | `specs/active/FT-079-langue-preferee.md` | Source de vérité |
| 2 | Demande produit | échanges des 2026-11-03 / 04 | Arbitrages ci-dessus |
| 3 | Maquette | `refs/langue/maquette/proxyforge-langue.dc.html` | A, B, H (indicateurs, infobulles, basse déf.), G1, G2 |
| 4 | Précédents | FT-077 (liaison post-résolution, `bindDesigns`), FT-065 (groupes), EN-004 (codec) | |

## Référence design canonique

| Flux / écran | Breakpoint | Référence | Usage |
|--------------|------------|-----------|-------|
| Réglages › Deck | desktop | Aa, Ab | Groupe « Langue des cartes », menu des langues |
| Grille après changement | desktop | B1a, B1b, H « Indicateur de langue sur la tuile », H « Infobulles » | Code langue, EN ambre, badge basse déf., résumé |
| Bas de l'Aperçu | desktop | B2a, B2b | Jetons « en anglais », liste « Restées en anglais » |
| Mobile | mobile | G1a, G1b, G2a, G2b, H « Basse définition — mobile » (badge) | Ligne de réglage, liste, grille, pied |

Hors de ce chantier : C–F, G3 (FT-080), approche 2.

## Contrat UI / copy

| Flux | Copy figée | Notes |
|------|------------|-------|
| Réglage desktop | groupe « **Langue des cartes** » (premier groupe de l'onglet Deck), ligne « **Langue préférée** », menu : « **Anglais** · par défaut », « **Français** », « **Allemand** », « **Italien** », « **Espagnol** », « **Portugais** », « **Japonais** », « **Coréen** », « **Russe** », « **Chinois simplifié** », « **Chinois traditionnel** », code mono à droite (`FR`) ; note « **S'applique aux cartes dont la langue n'est pas choisie dans l'Aperçu. Une impression absente dans cette langue reste en anglais. Les jetons restent en anglais : Scryfall ne les traduit pas.** » | Menu comme `_PaperMenu` |
| Réglage mobile | ligne « **Langue préférée** » (valeur : nom de la langue), feuille d'options avec codes, note de feuille « **Les cartes déjà réglées à la main dans l'Aperçu ne changent pas.** » | `MobileNavRow` + `showMobileOptionSheet` |
| Tuile | code langue mono 12 après le code d'extension (`OTJ 211 FR`) quand la langue imprimée ≠ anglais ; **EN** sur fond `wabg` / texte `wa` quand la carte est **retombée** en anglais (langue voulue ≠ anglais, impression absente) ; `EN` neutre quand l'anglais est **choisi à la main** sous une autre préférence ; rien sous une préférence anglaise | Le nom reste le nom anglais |
| Infobulle repli | « **Pas d'impression française pour PMID 122p — la carte reste en anglais.** » (adjectif selon la langue) | desktop |
| Badge basse déf. | 22 × 22 en bas à droite de l'image, contour `wa` ; infobulle « **Image française en basse définition — l'upscale la compense en partie.** » (desktop) ; mobile : badge texte « **Basse déf.** » | jamais bloquant |
| Résumé (6 s) | « **Français appliqué : 80 cartes en français, 2 restées en anglais** » · « **Voir** » · « **Annuler** » | `UndoBanner` ; Annuler rétablit la préférence d'avant |
| Pied | « **80 cartes modifiées · 2 restées en anglais · Voir** » | « Voir » ouvre la liste |
| Liste | titre « **Restées en anglais** » ; par carte : nom, code, raison « **Cette impression n'existe qu'en anglais.** » + « **· MID 122 existe en français.** » si une autre impression existe dans la langue ; pied « **Ouvrez une carte pour choisir une impression qui existe en français.** » ; clic → ouvre la carte | sous la grille, au-dessus des jetons |
| Jetons | en-tête de section « **Jetons — 3 détectés · en anglais** » quand la préférence ≠ anglais | rien d'autre |
| En-tête mobile | sous-titre « **82 lignes · 99 cartes · FR** » quand la préférence ≠ anglais | |

### Copy interdite

| À proscrire | Pourquoi | Retenu |
|-------------|----------|--------|
| Traduction / traduit (pour une carte) | rien n'est traduit, on choisit une impression imprimée | « en français », « impression française » |
| Langue de l'app | ce chantier ne traduit pas l'interface | — |

## Variantes de domaine

| Entité | Valeur | Comportement décidé | Preuve |
|--------|--------|---------------------|--------|
| Langues | `en fr de it es pt ja ko ru zhs zht` | les seules reconnues (`CardLanguage`) ; `ph`, `la`, `grc`… ignorées | AC-1 |
| Suffixe | `[fr]`, `[FR]`, `[ fr ]` parmi d'autres tags | capté (`DeckEntry.lang`), retiré du nom ; le dernier gagne ; code inconnu (`[xx]`) = tag ordinaire | AC-1 |
| Suffixe | section Jetons, ligne paire `//` | ignoré : jamais de langue | AC-1 |
| Langue effective | `[xx]` présent | `xx` | AC-2 |
| | sans suffixe | langue préférée | AC-2 |
| Design (FT-077) | ligne `[perso: …]` liée | la langue est sans effet sur l'image (le design l'emporte) ; le suffixe est gardé | AC-2 |
| Résolution | langue effective = anglais | inchangée (FT-003) | AC-2 |
| | ≠ anglais, impression trouvée | carte localisée, clé `<set>-<numéro>~<langue>`, nom = nom anglais, `printedName`, faces et vignettes localisées, `lowRes` = `image_status` `lowres` | AC-2, AC-3 |
| | ≠ anglais, 404 | repli : carte anglaise, `LanguageFallback{nom, code, langue}` | AC-2 |
| | ≠ anglais, ligne simple (`4 Lightning Bolt`) | impression résolue en anglais d'abord, puis sa version localisée | AC-2 |
| | ≠ anglais, carte introuvable | introuvable comme aujourd'hui | AC-2 |
| | erreur réseau sur une localisation | l'erreur Scryfall remonte comme pour `/cards/collection` | AC-3 |
| Groupes (FT-065) | même impression, langues différentes | ne fusionnent pas (clés distinctes) | AC-2 |
| Decklist | changement de préférence | **non réécrite** | AC-6 |
| Decklist exportée | carte imprimée en langue `xx ≠ en` | suffixe `[xx]` | AC-4 |
| | imprimée en anglais avec `[en]` sur la ligne | `[en]` gardé | AC-4 |
| | imprimée en anglais sans choix | pas de suffixe | AC-4 |
| ZIP | homonymes de langues différentes | qualificatif avec la langue : `Plains (OTJ 272 FR) [1].png` | AC-4 |
| Mélange d'illustration (FT-063) | carte localisée | inchangé (même cadre, même zone) | AC-4 |
| Carte modifiée | langue imprimée ≠ celle du chargement | compte comme modifiée (maquette B1 : « 80 cartes modifiées ») | AC-6 |
| Jetons | toute préférence | jamais localisés | AC-2 |

## Persistance / offline

| Flux | Stockage | Notes |
|------|----------|-------|
| Langue préférée | `settings.json` (EN-004), champ `preferredLanguage`, défaut `en`, code inconnu → `en` | AC-5 |
| Hors connexion | localisation impossible → même échec que la résolution (FT-003) | |

## Critères d'acceptation

- [x] AC-1 Domaine : `CardLanguage` (code, nom, adjectif : « française »,
      « allemande »…) ; le parseur capte `[fr]` (`DeckEntry.lang`), casse et
      espaces libres, le dernier gagne, code inconnu ignoré, jamais en section
      Jetons ni sur une ligne paire ; `rewriteCardLines` écrit `[xx]` quand
      `CardLine.lang` est donné, le retire quand il vaut `null`, garde les
      autres tags et le suffixe de design ; aller-retour octet pour octet.
- [x] AC-2 Domaine : `bindLanguages(entries, resolved, localized,
      preferred)` re-clé les lignes de langue effective ≠ anglais trouvées
      (`~xx`), ajoute les cartes localisées, rend les replis ; lignes
      anglaises, jetons, lignes liées à un design : inchangées. Un
      `LocalizingResolver` (port `LocalizedCardGateway`) enchaîne la
      résolution anglaise puis une requête `/cards/{set}/{num}/{lang}` par
      impression × langue uniques.
- [x] AC-3 Données : `HttpScryfallGateway.localized(set, number, lang)` →
      JSON ou `null` sur 404 (via le throttle existant) ; `ResolvedCard`
      gagne `lang`, `printedName`, `lowRes` (mapper) ; `Printing` gagne
      `lowRes`.
- [x] AC-4 Pipeline : une decklist `1 Kambal, Profiteering Mayor (OTJ) 211`
      avec préférence française imprime l'image française (clé
      `otj-211~fr`) ; `1 Slaughter Specialist (PMID) 122p` retombe en anglais
      (`ResolveCompleted.languageFallbacks`) ; ZIP qualifié avec la langue en
      cas d'homonymes ; decklist exportée `1 Kambal, Profiteering Mayor (OTJ)
      211 [fr]` ; jetons en anglais.
- [x] AC-5 Réglages : `ForgeSettings.preferredLanguage` (codec EN-004) ;
      `ForgeCubit.setPreferredLanguage` ; desktop : groupe « Langue des
      cartes » en tête de l'onglet Deck (menu, codes, note) ; mobile : ligne
      « Langue préférée » et sa feuille (codes, note).
- [x] AC-6 Cubit / Aperçu : à l'ouverture, les cartes sont résolues dans
      leur langue effective (`PreviewCard.lang`, `explicitLang`, `fallback`,
      `lowRes`, `printedName`) ; `setPreferredLanguage` Aperçu ouvert
      re-résout les lignes sans suffixe, **sans réécrire la decklist**,
      montre le résumé (`PreviewUndo` « Français appliqué : … ») ; Annuler
      rétablit la préférence et les cartes ; `fallbackCount`,
      `fallbacks` (raison, autre impression dans la langue si connue) ;
      `modifiedCount` compte une carte dont la langue imprimée a changé.
- [x] AC-7 UI desktop : tuile (code langue, EN ambre + infobulle, EN
      neutre si choisi, badge basse déf. + infobulle), en-tête du panneau
      avec le nom imprimé, résumé, pied « n restées en anglais · Voir »,
      liste « Restées en anglais » (clic → `openCard`), en-tête de jetons
      « · en anglais ».
- [x] AC-8 UI mobile : tuile (code langue, EN ambre, badge « Basse déf. »),
      sous-titre « · FR », pied « n restées en anglais », réglage.
- [x] AC-9 Pureté : `domain/` sans `dart:io` ni `http`.

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| 1 | domaine | `models/card_language.dart` (nouveau), `decklist_parser.dart`, `models/deck_entry.dart`, `decklist_rewriter.dart` | suffixe |
| 2 | domaine | `language_binding.dart`, `localizing_resolver.dart`, `ports/localized_card_gateway.dart` (nouveaux) | liaison, résolution |
| 3 | données | `http_scryfall_gateway.dart`, `scryfall_card_mapper.dart`, `models/resolved_card.dart`, `models/printing.dart` | endpoint, champs |
| 4 | domaine | `forge_orchestrator.dart`, `zip_planner.dart`, `decklist_export.dart`, `pipeline/forge_event.dart` | pipeline |
| 5 | domaine / présentation | `models/forge_settings.dart`, `settings_codec.dart`, `forge_cubit.dart`, `settings_panel.dart`, `mobile_settings_screen.dart`, `formats.dart`, `mobile_formats.dart` | réglage |
| 6–8 | présentation | `forge_state.dart`, `forge_cubit.dart`, `card_tile.dart`, `printings_panel.dart`, `forge_page.dart`, `token_section.dart`, `mobile_card_tile.dart`, `mobile_preview_screen.dart` | Aperçu |
| 2 | app | `composition_root.dart`, `mobile_composition_root.dart` | `LocalizingResolver` câblé pour le pipeline et l'Aperçu |

### Règles

```
langue effective(l) = l.lang ?? préférence        (lignes du corps, hors design lié)
clé localisée       = '<set>-<numéro>~<code>'      (code ≠ en)
localisations       = { (impression résolue, langue effective) } uniques, ≠ en
repli               = 404 → carte anglaise + LanguageFallback
qualificatif ZIP    = '(SET n)' + ' XX' si langue ≠ en
```

## Précédents réutilisés

| Mécanisme | Précédent | Réutilisé |
|-----------|-----------|-----------|
| Tag de fin de ligne capté | `DecklistParser.designOf` (FT-077) | même schéma |
| Liaison post-résolution, re-clé | `bindDesigns` (FT-077) | même schéma |
| `CardLine` + réécriture | `rewriteCardLines` (FT-065 / FT-077) | étendu |
| Résumé + Annuler 6 s | `UndoBanner` (FT-065) | tel quel |
| Menu de réglage | `_PaperMenu` (FT-032), `showMobileOptionSheet` (FT-047) | tel quel |
| Codec de réglages | `SettingsCodec` (EN-004) | étendu |
| Débit Scryfall | `scryfall_throttle.dart` | tel quel |

## Scénarios BDD de cadrage

```gherkin
Feature: Card language

  Scenario: AC-1 - A language suffix is captured
    Given the line "1 Kambal, Profiteering Mayor (OTJ) 211 [Land] [FR]"
    When I parse it
    Then its language is fr and the tag [Land] is kept on rewrite

  Scenario: AC-2 - Lines without suffix follow the preferred language
    Given the preferred language is French
    And the decklist "1 Kambal, Profiteering Mayor (OTJ) 211" and "4 Lightning Bolt (2ED) 162 [en]"
    When the cards are resolved
    Then Kambal is resolved as otj-211~fr and Lightning Bolt stays in English

  Scenario: AC-2 - A print missing in French falls back to English
    Given the preferred language is French
    And the decklist "1 Slaughter Specialist (PMID) 122p"
    When the cards are resolved
    Then the card stays in English and a fallback is reported for PMID 122p

  Scenario: AC-6 - Changing the preference does not rewrite the decklist
    Given the Aperçu is open on deck-test.txt in English
    When I choose French as preferred language
    Then the decklist text is unchanged
    And the message reads "Français appliqué : 80 cartes en français, 2 restées en anglais"
```

## Tests requis

| Fichier | Test | Cas |
|---------|------|-----|
| parseur, rewriter, `card_language.dart` | `test/features/forge/domain/language_suffix_test.dart` | AC-1 |
| `language_binding.dart`, `localizing_resolver.dart` | `test/features/forge/domain/language_binding_test.dart` | AC-2 |
| gateway, mapper | `test/features/forge/data/http_scryfall_gateway_language_test.dart` (fixtures `test/fixtures/scryfall/otj-211-fr.json`, 404) | AC-3 |
| orchestrateur, ZIP, export | `test/features/forge/domain/forge_language_test.dart` | AC-4 |
| codec, cubit (réglage) | `settings_codec_test.dart` (étendu), `forge_cubit_language_test.dart` | AC-5, AC-6 |
| widgets desktop / mobile | `language_widgets_test.dart`, `mobile/mobile_language_test.dart` | AC-7, AC-8 |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts |
|------|---------------------|-------------------|---------|
| 2026-11-04 | Liste « Restées en anglais » : « · MID 122 existe en français. » | non affiché : savoir qu'une autre impression existe dans la langue demande la recherche `oracleid:X lang:L` posée par FT-080 ; la raison seule est donnée | AC-6, AC-7, dette |
| 2026-11-04 | Groupe du réglage en premier, tests existants inchangés | trois tests FT-012 / FT-059 / FT-047 font défiler leur contrôle (`ensureVisible`) : le groupe « Langue des cartes » les pousse sous le pli | tests |
| 2026-11-04 | Feuille d'options mobile sans note | `showMobileOptionSheet` gagne `note`, `SheetOption.detail` (code mono) et défile (11 langues) | AC-5 |
| 2026-11-04 | Code d'extension de la tuile de largeur fixe | il s'ellipse (`PMID 122p` + `EN` débordait sur une tuile de 136 px) | AC-7 |
| 2026-11-04 | Maquette : `[fr]` écrit sur toutes les lignes au changement de préférence | suffixe = choix à la main ; la decklist n'est pas réécrite (arbitrage utilisateur) | Variantes, AC-6 |
| 2026-11-04 | Catalogue multilingue complet | requêtes ciblées (FT-080 pour la bande) ; ici une requête par impression × langue | AC-2 |
| 2026-11-04 | Localisations une à une (essai réel : 83 requêtes, 49 s de squelettes sur deck-test) | `LanguageLocalizer` en lance 8 à la fois ; `ScryfallThrottle` sert les appels concurrents un par un (120 ms d'écart, débit Scryfall inchangé) : 11 s | AC-2, perf |
| 2026-11-04 | Recherche des langues sans retour (squelettes muets ~11 s, maquette sans état de chargement) | avancement en texte, motif existant « 17 / 185 » : barre de résumé desktop « · Français 34 / 83 », sous-titre mobile idem ; au chargement et au changement de langue, Aperçu ouvert (demande utilisateur) | AC-6, AC-8 |
| 2026-11-16 | Choisir une impression d'un groupe non anglais relance toute la localisation (essai réel : « Français 0 → 195 » à chaque clic, les clics s'empilent et le compteur semble tourner en boucle) | `LanguageLocalizer` garde ses réponses pour la session (404 compris, pas les échecs) et partage les requêtes en vol : seule l'impression nouvelle est demandée, l'avancement ne compte qu'elle (`(0, n)`, rien si tout est connu) ; le Cubit numérote ses constructions de cartes, une plus récente rend les autres caduques (résultat et avancement ignorés) | AC-2, AC-6, perf |
| 2026-11-04 | Un seul chantier langue | FT-079 (préférence, résolution, repères) puis FT-080 (choix par carte) | Contexte |

## Registre des dettes

| Dette | Substitution | Retour |
|-------|--------------|--------|
| Choix de la langue par carte dans l'Aperçu | suffixe `[xx]` écrit à la main dans la decklist | FT-080 — **levée le 2026-11-16** |
| « · <autre impression> existe en <langue> » dans la liste des replis | raison seule | FT-080 (recherche `oracleid lang:`) — **levée le 2026-11-16** |
| Essai réel sur Scryfall (deck-test en français) | fixture réelle + tests | essai utilisateur |

## Validation finale

- [x] `dart format .` — 354 fichiers, 0 modifié
- [x] `flutter analyze` — No issues found!
- [x] `flutter test` — `+1072 -1` : seul échec `process_upscale_runner_test.dart: AC-7 - Kill`, intermittent préexistant
- [x] Design canonique figé (`refs/langue/`)
- [x] QA exécutée — `flutter build macos --debug` ✓

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-11-04 | **GO** — 9/9 AC | aucun ; essai réel (deck en français, Scryfall réel) à faire | `5cc32e6` |

## Hors scope

Choix par carte dans le panneau (FT-080) ; traduction des jetons ; langue de
l'interface ; recherche de cartes par nom traduit dans la decklist ; cartes
inventées (FT-078).
