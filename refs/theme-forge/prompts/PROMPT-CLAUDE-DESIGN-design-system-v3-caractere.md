# proxyforge — passe 2 : redonner du caractère

## Où on en est

La passe « Classeur » a bien nettoyé : plus d'Inter, plus de violet, des radius tenus,
plus d'étincelles. Mais elle n'a fait que **retirer**. Résultat : un écran greige, un vert
sourd, des tons moyens partout, la même mise en page qu'avant, aucune grande taille de texte,
et un élément signature (pochettes) presque invisible. C'est propre, mais générique d'une autre
façon : le « bon goût » neutre par défaut.

La première version avait plus d'énergie graphique : une couleur saturée assumée, un sombre
profond, et surtout sur l'accueil web un vrai visuel (planche A4 avec repères de coupe,
cartes en grand). Les défauts étaient dans le *vocabulaire* (violet, halo, éventail, badges
flottants), pas dans l'*intensité*. On garde l'intensité, on change le vocabulaire.

**Règle de cette passe : le slop, ce sont des choix par défaut ; le caractère, ce sont des
choix assumés. Ose plus fort, mais avec un vocabulaire qui n'appartient qu'à proxyforge.**

## Ce qui reste acquis (passe 1)

- Pas d'Inter / Roboto / police système, pas de Space Grotesk.
- Pas de violet, pas de halo ni de dégradé décoratif, pas de glassmorphism, pas d'emoji,
  pas d'icône étincelles.
- Pas de badges flottants, pas de cartes en éventail inclinées, pas de rangée de trois
  cartes identiques numérotées, pas de coches de réassurance.
- ≤ 3 radius, une seule ombre, pas de carte dans une carte au-delà de 2 niveaux.
- Material 3 standard, clair + sombre, AA, polices OFL Google Fonts embarquables en Flutter.
- Contenu, copy et états des écrans : inchangés.

## Ce qui change : la permission d'oser

### 1. Un langage graphique qui vient du logo

Le logo existe déjà : une **planche 3 × 3**, neuf emplacements, la cellule du centre
« en cours de forge » allumée dans la couleur d'accent. C'est exactement une planche A4 de
9 cartes Magic. Fais-en le **système graphique de toute l'app**, pas un ornement :

- la grille 3 × 3 et la proportion de carte 63 × 88 comme module de base ;
- la **cellule allumée** = ce qui est en train de se faire (progression, sélection, focus) ;
- les **marques d'imprimerie** comme vocabulaire secondaire : repères de coupe aux coins,
  trait de fond perdu, cible de repérage, **barre de contrôle couleur** en bord de zone,
  ligne de « slug » technique en mono (`deck-test · planche 3/8 · A4 · 300 dpi`).

Utilise ce langage partout où il a un sens, de façon systématique, plutôt qu'à un ou deux
endroits timides.

### 2. Une couleur qui a du cran

- **Un accent saturé et lumineux**, pas un ton sourd. Propose-le en lien avec la forge ou
  l'imprimerie (incandescence, encre process, jaune de repère…). Pas de violet, pas le vert
  sourd actuel, pas un bleu SaaS.
- **Un vrai noir d'encre** et un vrai papier : du contraste de valeurs, pas que des tons
  moyens. Le sombre peut être la version phare.
- L'accent est rare et donc fort : la cellule allumée, l'action principale, la progression.

### 3. Une typo qui a de la voix

- Une police d'affichage autorisée et **utilisée en grand** : au moins un moment par écran
  clé où le texte fait 40 px ou plus (un chiffre, un nom de fichier, un titre).
- Les **chiffres** sont des héros : `71 cartes`, `8 planches`, `412 Mo`, `41 / 64` en grand,
  en mono ou en condensé.
- Contraste d'échelle franc (×3 entre titre et texte), pas 15 px contre 13 px.

### 4. Trois moments forts où la mise en page peut changer

Les zones utilitaires (réglages, avertissements, listes) restent calmes et compactes.
Mais ces trois moments ont le droit de sortir du formulaire :

- **Repos (desktop, decklist vide puis collée)** : la fenêtre est à moitié vide aujourd'hui.
  La zone de dépôt devient une planche vide, 9 emplacements en pointillé avec repères de
  coupe, qui se remplit des vraies cartes quand la decklist est collée.
- **En cours** : la progression se lit sur la planche : les cellules s'allument une à une,
  la cellule en cours de forge est accentuée, compteurs en grand. Les 5 étapes restent
  lisibles, en plus petit.
- **Terminé** : le résultat se montre comme un objet imprimé : vignettes des planches
  produites avec repères de coupe et barre de contrôle, chiffres en grand, actions à côté.
  Les avertissements restent dessous, sobres.
- **Accueil web** : la planche A4 avec ses repères et les vraies cartes est le visuel, posée
  à plat, pleine largeur ou en bord perdu, pas dans un panneau lumineux. Le titre en grand
  dans la police d'affichage.

Garde tous les éléments et toute la copy de ces écrans ; seule leur mise en scène change.

## Ce que je te demande

1. **Deux directions seulement, poussées loin**, avec avant de dessiner : polices (texte,
   mono, affichage), palette en hex avec rôles (clair et sombre), radius, ombre, et une
   phrase de parti pris chacune. Elles doivent différer par la couleur et la typo ; le
   langage planche 3 × 3 + marques d'imprimerie est commun aux deux.
2. **Autocritique avant de montrer**, dans les deux sens : qu'est-ce qui fait encore
   « choix par défaut » (à remplacer) et qu'est-ce qui est encore **trop timide** (à pousser).
3. Applique chaque direction sur : Repos desktop (decklist collée), En cours desktop,
   Terminé desktop, accueil web 1280 × 800 — en clair **et** en sombre.
4. Termine par un bloc de tokens prêt à recopier pour chaque direction.

Repère de niveau d'énergie : l'accueil web de la première version. Au moins aussi graphique
que lui, mais sans un seul de ses clichés.
