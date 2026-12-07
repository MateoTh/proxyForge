# proxyforge — Voir une carte en grand (Aperçu)

Prompt à envoyer à Claude Design (2026-12-07). Maquette attendue : `refs/agrandir/`.

---

## Contexte — à respecter absolument

On **fait évoluer** l'application desktop proxyforge et sa version mobile,
dans le **même projet Claude Design** que `proxyforge.dc.html`, « Aperçu des
cartes », « Répartition des exemplaires », « Réglages v2 », « Rendu », « Langue
des cartes » et `proxyforge-mobile.html`. Réutilise **exactement** les tokens
(`--bg`, `--sf`, `--sf2`, `--hl`, `--bd`, `--fg1…fg4`, `--pr`, `--prt`,
`--prbg`, `--ok`, `--wa`, `--er`) et les gabarits existants : boutons h 36/32
radius 8, tuiles de carte 63:88 radius 8, badge quantité `×4` (mono 12,
haut-droite), badge double face ⧉ 22 × 22 haut-gauche (cliquable : retourne la
tuile sur le verso, fond `--pr` quand le verso est affiché), point `--pr`
« modifiée » près du code d'extension, code langue mono, infobulles `--tip`
radius 6, mono pour les codes et les nombres, corps 14 / libellés 13. Pas de
nouvelle couleur, pas de nouvelle typo. Fenêtre **960 × 680**, minimum
800 × 600, thèmes clair **et** sombre.

Rappel de l'écran concerné :

- **Aperçu** : grille `auto-fill minmax(136, 1fr)`, une tuile par ligne de
  decklist (≈ 136 × 190 pour l'image, nom 13 + code d'extension mono 12
  dessous). Une carte répartie (FT-065) occupe plusieurs cases dans un cadre.
- **Survol aujourd'hui** : la tuile monte de 2 px, anneau `--pr` 2 px, ombre
  douce. Curseur main.
- **Clic aujourd'hui** : ouvre le **panneau ancré en bas** (h 316) avec la
  bande horizontale des impressions (vignettes ~ 136 × 190). Cliquer une
  impression l'applique immédiatement.
- **Glisser-déposer** d'une image sur une tuile : remplace l'artwork (design
  perso, FT-077).
- **Mobile** : grille 2 colonnes, tuile radius 10, tap → **feuille** des
  impressions en bas d'écran.

## Le problème

À 136 px de large, on **ne lit pas la carte** : ni le texte, ni les détails de
l'illustration, ni le cadre (bordure, frame spécial, showcase…). Pour choisir
entre deux impressions ou vérifier qu'un design perso est bien cadré, il faut
pouvoir **voir la carte en grand**, sans perdre le geste actuel (clic = ouvrir
les impressions).

## Règles (fixées, à ne pas rediscuter)

1. Le **clic sur la tuile garde son rôle** : ouvrir le panneau des
   impressions. L'agrandissement est un geste **en plus**, pas à la place.
2. On voit en grand **exactement ce qui sera imprimé** : l'impression
   sélectionnée, dans la langue choisie, ou le design perso s'il y en a un.
3. Carte **double face** : on doit pouvoir voir les deux faces en grand.
4. L'image grand format est celle de Scryfall (`large`, 672 × 936, ou `png`
   745 × 1040) ; elle peut mettre un instant à charger : prévoir l'état de
   chargement (la vignette agrandie en attendant, pas un écran vide).
5. Si l'image est en **basse définition**, l'agrandissement le montre tel
   quel et garde l'avertissement existant ; on ne cache rien.
6. Fermer doit être immédiat et évident (Échap, clic à côté, bouton).

## Ce qu'on attend de toi

L'interaction n'est pas tranchée. **Propose deux approches**, maquette chacune
de bout en bout, puis **dis laquelle tu recommandes et pourquoi**. Pistes
possibles, non exhaustives (une combinaison est permise) :

- **Aperçu au survol** : après un court délai (p. ex. 400–500 ms) sur la
  tuile, une grande carte (~ 300–360 px de large) apparaît à côté de la tuile,
  sans bouger la grille, et disparaît dès qu'on sort. Penser aux bords de la
  fenêtre (à gauche/à droite selon la place), au panneau du bas ouvert, au
  défilement, et au fait que ça ne doit pas gêner quand on balaie la grille
  à la souris.
- **Bouton d'agrandissement** (loupe ⤢) qui apparaît au survol sur la tuile
  (coin libre : bas-droite, les deux coins du haut sont pris), et ouvre une
  **vue grande carte** (modale / lightbox centrée, fond assombri) avec :
  nom, code d'extension, langue, artiste ; flèches ← → pour passer à la carte
  voisine de la grille ; bascule recto / verso ; bouton « Changer
  d'impression » qui ferme et ouvre le panneau du bas.
- **Raccourci clavier** (barre d'espace sur la tuile survolée / sélectionnée,
  façon Coup d'œil macOS) qui ouvre la même vue.

Et dans tous les cas :

- l'agrandissement doit aussi exister **dans la bande des impressions** du
  panneau du bas (c'est là qu'on compare deux artworks) ;
- il doit rester discret : la grille ne doit pas devenir chargée de boutons.

## Écrans / états à maquetter (clair + sombre)

- **A. Grille, tuile survolée** : l'affordance d'agrandissement (bouton ou
  début de l'aperçu), avec les badges existants (×4, ⧉, langue, point
  modifiée) sans collision.
- **B. Carte en grand** : la vue elle-même, sur une carte simple, avec ses
  infos et ses actions.
- **C. Double face** : la même vue sur une carte double face, verso affiché.
- **D. Bord de fenêtre / panneau ouvert** : l'agrandissement sur une tuile de
  la dernière colonne, et avec le panneau des impressions ouvert en bas.
- **E. Depuis la bande des impressions** : agrandir une impression du
  panneau sans l'appliquer.
- **F. Chargement et basse définition** : vignette floutée en attendant,
  puis image basse définition avec son avertissement.
- **G. Mobile** : même besoin au tactile, sans survol (appui long sur la
  tuile ? bouton dans la feuille des impressions ? plein écran avec
  pincer-zoomer et balayage gauche/droite entre cartes ?). Au moins la grille
  et la vue plein écran.
- **H. Composants** : bouton loupe (repos / survol / pressé), conteneur de la
  grande carte, flèches de navigation, bascule recto/verso, en clair et
  sombre.

## Copy

Français, sobre, style outil. Propose les libellés : infobulle du bouton
(« Agrandir »), raccourcis affichés (« Espace », « Échap »), bascule
(« Recto » / « Verso »), « Changer d'impression », état de chargement.
« Impression », « artwork », « exemplaire », « groupe » sont les mots de
l'utilisateur ; « Dos » = dos de carte, « Verso » = 2ᵉ face.

## Données d'exemple (réelles, Scryfall)

Decklist : `deck-test.txt` (82 lignes). Cartes utiles :

| Ligne de decklist | Pourquoi |
|---|---|
| Kambal, Profiteering Mayor (OTJ) 211 | carte simple, texte dense |
| Swords to Plowshares (WHO) 212 | plusieurs impressions à comparer dans la bande |
| Invasion of Tolvada (MOM) 241 | double face (bataille) |
| Skyclave Apparition (ZNR) 39, passée en `[fr]` | française, image basse définition |
| Slaughter Specialist (PMID) 122p | promo, cadre spécial |

## Hors périmètre (ne pas dessiner)

Recadrage du design perso (il a son propre écran), aperçu de la planche
d'impression, comparaison côte à côte de plusieurs cartes, zoom dans l'écran
Jetons, édition des quantités.

## Livrables

Les deux approches, chacune avec A à F en clair et sombre, plus G (mobile) et
H (composants) pour **l'approche recommandée**, et une courte note qui
justifie la recommandation. Même projet que `proxyforge.dc.html` pour
partager les tokens ; Material 3 sous-jacent, composants standards.
