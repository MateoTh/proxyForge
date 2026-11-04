# proxyforge — Mes designs v2 : la bibliothèque proposée dans la bande

Prompt complémentaire à envoyer à Claude Design (2026-11-03), sur la maquette
« Mes designs » (`refs/designs-perso/maquette/proxyforge-designs-perso.html`).
Maquette attendue : la même, complétée.

---

## Décisions prises sur ta maquette

- **Approche 1 retenue** (tout depuis l'Aperçu). L'approche 2 n'est plus à
  maintenir.
- Point à trancher de la règle 4 : **validé**. Recto perso sans verso perso :
  la 2ᵉ face reste celle de l'impression Scryfall d'origine.

## Ce qui manque

La bibliothèque « Mes designs » doit servir **d'un deck à l'autre** :
l'utilisateur n'a jamais à réimporter une image. Si j'ai mis « Bolt alter » sur
Lightning Bolt hier, alors demain, dans **un autre deck** qui contient
Lightning Bolt (même dans une autre impression, p. ex. `M11 149`), « Bolt
alter » est **proposée dans la bande des impressions**, parmi les impressions
Scryfall.

## Règles (fixées)

1. Un design perso est rattaché à **la carte** (toutes impressions, toutes
   langues confondues), pas à une impression ni à un deck.
2. Quand on ouvre le panneau d'une carte, la bande montre, dans l'ordre :
   la tuile « Importer une image », puis **les designs de cette carte
   présents dans Mes designs** (étiquette « Perso », nom, dimensions), puis
   les impressions Scryfall comme aujourd'hui.
3. C'est une **proposition** : rien n'est appliqué automatiquement. La ligne
   de decklist collée garde son impression ; un clic sur le design
   l'applique (avec le compteur « Appliquer à », répartition comprise).
4. Sans design pour la carte, la bande est celle d'aujourd'hui (aucune case
   vide, aucun « 0 design »).
5. La bande grandit sans limite fixe ; plusieurs designs pour une même carte
   se rangent du plus récent au plus ancien.

## Écrans / états à ajouter (clair + sombre)

- **A4. Nouveau deck, design déjà en bibliothèque** : decklist avec
  `4 Lightning Bolt (M11) 149` ; Mes designs contient « Bolt alter » et
  « Bolt foil-look » pour Lightning Bolt. Panneau ouvert : la bande montre
  Importer, les 2 designs, puis les impressions Scryfall ; `M11 149`
  sélectionnée.
- **A5. Après clic sur « Bolt alter »** : appliquée à 4, tuile de la grille
  en « Perso · Bolt alter », « Revenir à Scryfall · M11 149 ».
- **A6. Repérage dans la grille** : faut-il signaler, **avant** d'ouvrir le
  panneau, qu'une carte a des designs disponibles (p. ex. un petit
  indicateur discret sur la tuile) ? Propose-le ou justifie de ne rien
  mettre, sans charger la grille.
- **E'. Mobile** : A4 dans la feuille des impressions.
- **F'. Composants** : tuile de design proposé dans la bande (repos, survol,
  sélectionnée), indicateur de grille s'il est retenu.

## Copy

Propose le libellé éventuel de l'indicateur de grille et de son infobulle
(p. ex. « 2 designs perso pour cette carte »). Mêmes mots qu'avant.

## Livrables

Les planches A4, A5, A6, E', F' ajoutées à la maquette existante, en clair et
sombre, avec les mêmes tokens et gabarits. Tu peux retirer les planches de
l'approche 2.
