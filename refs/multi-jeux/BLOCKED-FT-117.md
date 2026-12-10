# BLOCKED — FT-117 One Piece (2026-12-10)

## Ce qui bloque

**Les images TCGplayer portent, pour la plupart, le filigrane « SAMPLE ».**

La spec repose sur la décision n° 2 de Matéo : « anglais **sans filigrane**
par défaut (CDN TCGplayer) ». L'essai de fumée sur les vrais services montre
que c'est faux pour la plupart des cartes :

| Lot regardé | Images | Avec « SAMPLE » |
|-------------|-------:|----------------:|
| Deck Limitless n° 1 (Smoker) | 16 | **16** |
| Deck Limitless n° 6272 (Nami) | 16 | **16** |
| `OP01-016` et ses 5 variantes appariées, `OP09-061` (3), `OP14-087`, `OP09-006` | 11 | **11** |
| `OP01-001`, sa variante 1, `OP13-001` (les trois du cadrage) | 3 | 0 |
| Variantes Limitless `*PCC1` et `*GC01` de `OP01-016` (jamais appariées) | 2 | 0 |

Soit 43 images à filigrane sur 48, et **32 sur 32** pour les deux decks de
la spec. Le cadrage n'avait regardé que trois images, toutes trois propres.
Les 8 cartes de la planche d'exemple sont à filigrane elles aussi.

Le contrôle est visuel (deux planches-contact faites hors dépôt, aucune
image gardée) : aucune des sources ne dit si une image porte le filigrane,
et le code ne peut pas le savoir. Détail dans
`refs/multi-jeux/qa/ft117-fumee.txt`.

## Ce que cela casse dans la spec

- **Décision n° 2 et AC-5** : il n'y a pas d'image anglaise sans filigrane
  pour la plupart des cartes.
- **AC-9** : « Les images TCGplayer ne portent jamais le drapeau
  `watermarked` ». Tel qu'écrit, l'app ne signale rien sur une carte
  anglaise qui sortira avec « SAMPLE » en travers. C'est l'inverse de
  « filigrane signalé avant l'impression ».
- **Texte des Réglages** : « Les images anglaises n'en ont pas » est faux.
- **Tout l'appariement Limitless → TCGplayer** (AC-4, 1 à 15 appels par
  carte, API non documentée) sert à obtenir une image qui a le même
  filigrane que l'image officielle, parfois en plus basse définition
  (2 images sur 32 en 300 × 419).

## Ce que j'ai fait avant de m'arrêter

Les deux lots sont écrits et commités, tests rouges d'abord :

| Commit | Contenu |
|--------|---------|
| `4304b79` | `[TEST]` lot 1, rouge |
| `c1a4881` | `[NEW]` lot 1 : parseur, passerelle, source, jeu, textes, inscription aux trois racines |
| `7a239ac` | `[TEST]` lot 2, rouge |
| `75992cf` | `[NEW]` lot 2 : français et japonais officiels, drapeau `watermarked`, repli officiel, web anglais seul, signalement aux emplacements de la basse définition |

État vérifié sur `75992cf` : `flutter analyze` sans erreur ni avertissement ;
`flutter test` 2215 verts, un échec (`process_upscale_runner_test` « AC-7 -
Kill », connu) ; `flutter build web` compile. La fumée passe (32 cartes
résolues, 32 images 200 avec `access-control-allow-origin: *` aux deux
passages, replis français et japonais conformes à la spec).

**La branche ne doit pas être fusionnée telle quelle** : One Piece est
inscrit aux trois racines, et le code affirme par omission que les cartes
anglaises n'ont pas de filigrane.

La spec n'a pas été passée en P6 ; ses cases ne sont pas cochées.

## Options

1. **Accepter le filigrane partout.** Toutes les images One Piece portent
   « SAMPLE ». Alors :
   - desktop et mobile : images officielles dans les trois langues
     (600 × 838, PNG ou WebP), sans Limitless ni TCGplayer ;
   - web : TCGplayer reste la seule source que le navigateur charge
     (anglais seul), donc Limitless reste nécessaire sur le web ;
   - le signalement change de nature : un badge sur chaque carte ne dit
     plus rien. Il faudrait une mention générale du jeu (accueil, Aperçu),
     donc un texte à valider, peut-être une maquette.
   Le code écrit se réduit : l'appariement des variantes ne sert plus qu'au
   web.
2. **Garder TCGplayer en anglais et lever le drapeau sur toutes ses
   images**, faute de pouvoir distinguer les rares propres. Peu de code à
   changer (le drapeau, deux textes), mais chaque carte porte le badge, et
   la chaîne Limitless reste fragile pour un gain nul.
3. **Chercher une autre source d'images propres.** Le cadrage n'en a
   trouvé aucune (dotgg : filigrane estompé mais visible). Tout nouvel hôte
   demande ton accord.
4. **Ne pas livrer One Piece** pour l'instant : retirer l'inscription aux
   racines, garder la branche.

Je n'ai pas tranché : la décision n° 2 est la tienne, et les options 1 et 2
changent ce que l'utilisateur voit.

## Autres constats de la fumée (indépendants du blocage)

- 2 images TCGplayer sur 32 sont en 300 × 419 (Borsalino `OP02-114`, sur la
  planche d'exemple, et Sakazuki `OP02-099`) ; 10 en 716 × 1000 ; 20 en
  600 × 838.
- CORS : `access-control-allow-origin: *` sur les 32 images, deux passages,
  en GET et en HEAD avec `Origin`. **Le vrai navigateur n'a pas été
  essayé.**
- Rayon du coin : 1,1 à 2,3 mm selon l'image JPEG ; non concluant.
- Les images officielles répondent 200 au client de l'app sur les trois
  hôtes (`en.`, `fr.`, `www.`).

## Écarts déjà pris dans le code (à revoir avec la décision)

- `GameCopy` : un champ facultatif de plus, `contacted`, pour écrire
  « seuls GitHub, Limitless et TCGplayer sont contactés ». `imageSource` et
  `languageNote` du socle sont utilisés ; les textes dépendent de la
  plateforme par `kIsWeb` dans `games/one_piece.dart`.
- `Printing.undated` et `Printing.releaseYear` : pas d'année affichée pour
  une impression sans date (tuile d'impression, vue grande carte).
- Réglages desktop : aucune note sous « Langue des cartes ». Elle a été
  retirée par FT-100 ; en remettre une demande une maquette. La note du jeu
  n'apparaît que dans la feuille mobile.
- AC-5 « sans bloquer les autres » : une image en 403 ou 404 fait échouer
  la forge, comme pour Magic et Pokémon. Changer cela touche
  l'orchestrateur partagé.
- `printingsIn` ne propose que les variantes présentes dans l'index
  anglais : `OP06-104_p1` n'existe qu'en français et ne se résoudrait pas.
- Limitless qui refuse (4xx, débit) est traité comme Limitless muet : image
  officielle sur desktop et mobile. Une fois muet, il n'est plus demandé
  jusqu'à la fin de la résolution en cours.
- Le code d'une carte s'affiche « OP02 106 » (format commun), pas
  « OP02-106 ».

## Fichiers partagés modifiés

`AGENTS.md`, `lib/app/composition_root.dart`,
`lib/app/mobile_composition_root.dart`, `lib/app/web_composition_root.dart`,
`lib/features/forge/domain/models/printing.dart`,
`lib/features/forge/domain/models/resolved_card.dart`,
`lib/features/forge/domain/print_languages.dart`,
`lib/features/forge/presentation/game_copy.dart`,
`lib/features/forge/presentation/formats.dart`,
`lib/features/forge/presentation/cubit/forge_state.dart`,
`lib/features/forge/presentation/cubit/forge_cubit.dart`,
`lib/features/forge/presentation/widgets/card_tile.dart`,
`lib/features/forge/presentation/widgets/printing_tile.dart`,
`lib/features/forge/presentation/widgets/language_selector.dart`,
`lib/features/forge/presentation/widgets/card_zoom_view.dart`,
`lib/features/forge/presentation/mobile/widgets/mobile_card_tile.dart`,
`lib/features/forge/presentation/mobile/widgets/printings_sheet.dart`,
`lib/features/forge/presentation/mobile/screens/mobile_settings_screen.dart`,
`test/features/forge/presentation/game/game_presentation_test.dart`.

Tous par ajout ; Magic et Pokémon gardent leur comportement (suite verte).
