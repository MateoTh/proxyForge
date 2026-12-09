# proxyforge — refonte du design system (passe 1 : directions)

## Le problème à corriger

La maquette actuelle fonctionne, mais elle a l'air d'avoir été générée par une IA.
Elle reprend tes choix par défaut : Inter partout, un accent violet `#7C5CF0`, des
neutres gris-bleu façon Tailwind « slate », et des boîtes arrondies dans des boîtes
arrondies. Rien dans le visuel ne dit « impression de cartes Magic » ni « forge ».

Cette passe **ne touche ni au contenu, ni à la copy, ni aux états, ni au layout fonctionnel**
des écrans existants : ils sont validés. On change uniquement la couche visuelle
(typo, couleur, formes, densité, un élément signature).

## Ce qu'est proxyforge (rappel court)

Outil perso, en français, qui transforme une decklist Magic en fichiers prêts à imprimer :
résolution Scryfall → téléchargement → upscale → PDF A4 (fond perdu, repères de coupe,
recto-verso) ou ZIP. Desktop (macOS + Windows, 960 × 680), mobile (iOS + Android) et web
(GitHub Pages). Cible : Flutter Material 3, composants standards uniquement. L'utilisateur
est technique ; c'est un **outil**, pas un produit marketing. Le contenu visuel fort existe
déjà : les vraies images de cartes Scryfall. L'interface doit les mettre en valeur, pas
rivaliser avec elles.

## Interdits (sauf si je les redemande explicitement)

Typographie
- Pas d'Inter, Roboto, Open Sans, Lato, Arial, ni police système comme police principale.
- Pas de Space Grotesk (ton repli habituel quand on t'interdit Inter).
- Pas d'échelle typo à pas de 0,5 px (12 / 12,5 / 13 / 13,5) : au plus **5 tailles**,
  avec un vrai écart entre le titre et le texte courant.
- Pas de hiérarchie faite seulement avec 500 contre 600 : contraste de graisse franc.
- Pas de libellés de section en capitales espacées (`DECKLIST`, `.06em uppercase`) partout :
  au plus un usage, justifié.

Couleur
- Pas de violet ni de bleu-violet, ni comme accent, ni comme halo.
- Pas de dégradé radial ou linéaire décoratif, pas de « glow » derrière un visuel.
- Pas de neutres gris-bleu génériques (#303441 / #57617A / #F8F9FC…) : les neutres sont
  teintés dans la direction choisie.
- Pas de noir pur ni de blanc pur pour les grandes surfaces.
- Les couleurs sémantiques (succès, avertissement, erreur) restent distinctes de l'accent.

Formes et composants
- Au plus **3 valeurs de border-radius** dans tout le système (aujourd'hui il y en a 9).
- Pas de pilules partout : la pilule est réservée à un seul usage.
- Pas de carte dans une carte : au plus 2 niveaux d'imbrication bordée.
- Une seule ombre dans le système, discrète ; le reste se sépare par filets ou par fond.
- Pas de glassmorphism, pas d'emoji, pas d'icône « étincelles » (✨ Sparkles) pour signifier
  « magique » ou « exemple ».
- Une seule famille d'icônes, cohérente avec la typo choisie.

Page d'accueil web (clichés de landing SaaS à ne pas reproduire)
- Pas de héros « gros titre à gauche + visuel dans un panneau lumineux à droite ».
- Pas de badges flottants posés sur le visuel (« MOM 241 recto/verso », « A4 · fond perdu »).
- Pas de rangée de trois cartes identiques numérotées 1 / 2 / 3.
- Pas de liste de réassurance à coches (« ✓ Gratuit, rien à installer »).
- Pas de cartes en éventail inclinées façon mockup de produit.

Pour chaque interdit, propose une alternative concrète, pas juste un retrait.

## Contraintes qui restent

- Material 3 : boutons, segmented button, dropdown, linear progress, list tiles, sheets,
  snackbars. La personnalité passe par les tokens, pas par des composants exotiques.
- Une seule couleur d'accent qui fonctionne aussi comme `colorSchemeSeed` M3.
- Clair **et** sombre, contraste AA minimum pour le texte.
- Polices sous licence libre (OFL), disponibles sur Google Fonts, avec les accents
  français et `’ « » … —`, embarquables en asset Flutter. Une police de texte, une police
  mono pour les données (noms de fichiers, codes d'extension `OTJ`, numéros `211`, chemins).
  Une police d'affichage seulement si elle sert vraiment.
- Densité desktop : outil compact, pas de gros boutons ; mobile : cibles ≥ 44 px.

## Élément signature (un seul)

Le domaine, c'est l'**impression et la découpe** : fond perdu, repères de coupe, traits de
calibrage, planche A4, recto-verso. Choisis **un** motif tiré de cet univers et utilise-le
avec retenue, à un ou deux endroits seulement (ex. : repères de coupe aux coins de la zone de
dépôt ou des vignettes, filet de fond perdu sur l'aperçu). Tout le reste reste sobre.

## Ce que je te demande dans cette passe

1. **Avant de dessiner**, écris pour chaque direction : la police de texte, la police mono
   (et d'affichage s'il y en a une), 5 à 6 couleurs en hex avec leur rôle (fond, surface,
   texte, texte secondaire, filet, accent) en clair et en sombre, l'échelle de radius
   (≤ 3 valeurs), l'ombre unique, et l'élément signature. Une phrase de parti pris.
2. Propose **3 directions franchement différentes**. Pistes de départ, à pousser ou
   remplacer :
   - **Prépresse** : papier et encre, filets fins, repères de coupe, accent couleur
     d'imprimerie (pas magenta fluo), données en mono.
   - **Classeur de collection** : la grille de cartes comme une page de classeur à
     pochettes, neutres chauds mais pas crème, accent sobre.
   - **Une troisième de ton choix, peu probable**, qui ne soit aucune de ces trois
     esthétiques que tu produis souvent par défaut : fond crème + serif contrastée +
     terracotta ; sombre quasi noir + vert acide ou vermillon ; style journal / Bauhaus à
     filets et radius zéro.
3. **Autocritique** : avant de me montrer, liste pour chaque direction ce qui ressemble
   encore à un choix par défaut, et corrige-le.
4. Applique chaque direction sur **une seule planche de composants**, identique pour les
   trois, en clair et en sombre :
   - étape de progression (à faire / en cours / terminée) ;
   - bouton principal « Forger », bouton secondaire, bouton désactivé ;
   - champ decklist avec 3 lignes d'exemple en mono ;
   - vignette de carte avec son code `OTJ 211` et un badge de quantité `×4` ;
   - ligne d'avertissement « Introuvables sur Scryfall (1) — `(PMID) 122p` » ;
   - indicateur d'état (moteur d'upscale prêt / introuvable).
5. Puis **un seul écran test** par direction : l'aperçu en grille desktop (960 × 680,
   état « Aperçu — grille », avec les vraies images de cartes du projet).

N'applique rien aux autres écrans pour l'instant : je choisis une direction (ou un mélange,
du type « typo de A, couleurs de B »), puis on la déclinera écran par écran dans une
passe suivante, en commençant par la page d'accueil web.

## Livrable de la passe 1

- 3 planches de composants (× clair / sombre) + 3 écrans test (× clair / sombre).
- Pour chaque direction, un bloc de tokens prêt à recopier (hex, polices, tailles,
  graisses, radius, ombre, espacement de base) — c'est lui qui deviendra le `DESIGN.md`.
