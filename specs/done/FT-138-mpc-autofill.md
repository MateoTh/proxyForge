---
id: FT-138
title: "MPC Autofill : choisir pour une carte Magic un art du catalogue communautaire, à côté des impressions"
status: done
priority: high
assigned_to: "Matéo"
assigned_agent: "claude"
depends_on: [FT-018, FT-077, FT-084, FT-113, FT-121, FT-122, FT-123, FT-124, FT-125, FT-126, FT-130, FT-131, FT-134]
evolves: "FT-123 / FT-124 (catégories et filtres du panneau), FT-126 (feuille du téléphone), FT-018 (étape d'upscale)"
created: 2026-12-22
updated: 2026-12-23
started: 2026-12-22
completed: 2026-12-23
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-138 : MPC Autofill dans le choix des arts

> **Spec validée par Matéo le 2026-12-22** (« Oui, toutes ») : les
> recommandations (**R**) de Q1 à Q12 et la copy hors maquette H1 à H4 sont
> retenues telles qu'écrites. Les alternatives citées ne sont pas retenues.
>
> Branche `ft/mpc-autofill`, worktree `../proxyforge-mpc-autofill`, coupée de
> `main` 60960d9 le 2026-12-22. FT-138 est le premier numéro libre, vérifié sur
> toutes les branches, les messages de commit et le coffre.
>
> **Une seule spec pour ce chantier.** Sur `main`, `specs/active/` contient
> encore EN-009, FT-130, FT-131, FT-132, FT-135 et FT-137, déjà fusionnées mais
> pas closes. Elles ne sont pas déplacées ici : la clôture revient à Matéo.

## Contexte

MPC Autofill (`mpcfill.com`) indexe des images de cartes Magic prêtes à
imprimer, déposées par la communauté sur Google Drive : haute définition,
souvent des arts alternatifs. Matéo veut en choisir une pour un exemplaire,
comme il choisit une impression Scryfall.

Aucune condition d'usage n'est publiée pour les applications tierces.
Leur code est sous GPL-3.0 : rien n'en est recopié.

Pas d'écart avec `proxyforge.py` : le script ne connaît que Scryfall.

## Décisions de Matéo (2026-12-22, à ne pas rouvrir)

1. La fonction se construit maintenant.
2. Une section « MPC Autofill » dans le panneau, après « Impressions », repliée
   par défaut, qui ne cherche qu'à son ouverture.
3. Ses filtres propres : définition minimale, créateur, « sans art modifié », tri.
4. Trente vignettes, puis « Afficher plus ».
5. Un art choisi se comporte comme les autres : exemplaire ouvert, « Aux N »,
   « Déjà appliqués », légende « MPC · créateur ».
6. Magic seul, desktop et téléphone. Section absente du web. Jetons compris,
   dos écartés.
7. Ces images ne sont pas agrandies, une ligne le dit. La mention « Images de la
   communauté, via MPC Autofill » reste visible.

## Objectif

Pour une carte ou un jeton Magic, sur desktop et téléphone :

1. ouvrir la section, voir les images du catalogue, les filtrer et les trier ;
2. en appliquer une à un exemplaire ou à tous ;
3. retrouver ce choix dans la decklist, l'export du deck et le PDF, où l'image
   est imprimée dans sa définition d'origine, à la bonne taille de carte ;
4. avec le moins de requêtes possible, et un arrêt net au premier refus.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | ce fichier | source de vérité exécutable |
| 2 | Demande produit | message et décisions de Matéo du 2026-12-22 | intention, non rouvrable |
| 3 | Maquette | `refs/mpc-autofill/` (MP1 à MP16) | figée ci-dessous |
| 4 | Protocole | branche `claude/mpc-autofill-essai-cf44cc`, e9631b8, `tool/essais/mpc_autofill_rapport.md` | référence des routes ; branche non fusionnée |

## Ce que les données de l'essai montrent

Relu hors ligne le 2026-12-22 dans les réponses enregistrées de l'essai (aucune
nouvelle requête). Échantillon : 9 noms, 108 images détaillées, 2 images en
pleine définition. Il est petit, et tiré des premiers résultats seulement.

| Constat | Mesure |
|---|---|
| Ordre des résultats | l'ordre de la **liste des sources** envoyée : pour les neuf noms, les 12 premiers résultats sont rangés par numéro de source croissant ; les 12 premiers de Lightning Bolt viennent tous du même créateur |
| Créateurs | 283 sources aux noms tous différents ; 8 seulement parmi les 108 images ; l'un s'appelle « [Gavin] », avec des crochets |
| Étiquettes | 91 images sur 108 n'en ont aucune ; 2 portent « Custom Art » |
| Langue | « EN » pour les 108 |
| Définition | 310 à 1 210 dpi ; 84 images sur 108 à 1 200 ou 1 210 |
| Poids | 0,6 à 16,1 Mo, médiane 3,7 Mo |
| Détail d'une image | environ 850 octets : 1 426 images d'Island ≈ 1,2 Mo, en deux requêtes |
| Fond perdu | images au rapport 0,735 et 0,733 (une carte : 0,716), ce qui correspond à 3,175 mm (1/8 de pouce) de chaque côté ; coupe vérifiée à l'œil sur les deux images : la carte retrouve son bord noir normal |
| Coupe d'une image de 14 Mpx en Dart, sur ce Mac | lecture 0,7 à 0,8 s, coupe 0,2 à 0,3 s, puis JPEG qualité 95 : 0,6 à 0,9 s et 3,3 à 3,5 Mo ; ou PNG : 1,8 à 1,9 s et 11 à 13 Mo |

## Questions tranchées par Matéo (2026-12-22 : toutes les recommandations)

### Q1 — Panneau plus haut de 40 px, nom libre en infobulle

La maquette passe de 344 à 384 px. L'app est déjà à **404** (354 sous 720 px de
haut) depuis la ligne de filtres de FT-124. Avec 40 px de plus : 444 et 394.

**R** : + 40 px **seulement quand la section est ouverte** ; repliée, le panneau
garde sa hauteur. Le nom libre (« Sol Ring (Dom) ») va dans une infobulle sur
desktop ; rien sur téléphone. Contrepartie : la grille perd 40 px à l'ouverture.

### Q2 — Le filtre « Créateur »

**R** : le même menu que « Extension », avec recherche au-delà de dix valeurs. Il
ne liste que les créateurs **présents dans les résultats de la carte**, par ordre
alphabétique, chacun avec son nombre d'images. Jamais les 283.

### Q3 — « Sans art modifié »

Le filtre ne peut écarter que les images étiquetées « Custom Art » : 2 sur 108
dans l'échantillon, alors que 91 n'ont aucune étiquette. Il laissera donc passer
des arts modifiés non étiquetés.

**R** : le garder, mais ne le montrer que si au moins un résultat porte
l'étiquette (comme « Pleine illustration »), avec l'infobulle « Écarte les images
étiquetées « Custom Art ». Beaucoup d'images n'ont pas d'étiquette. »
La décision 3 le demande :
seule sa présentation est à trancher ici.

### Q4 — « Tri : pertinence »

L'ordre n'a rien d'une pertinence : c'est celui de la liste des sources.

**R** : écrire « Tri : catalogue ». Les deux autres tris restent : « définition »
(décroissante) et « créateur » (alphabétique) ; à égalité, l'ordre du catalogue.
**Après l'essai (Matéo, 2026-12-22) : « définition » est le tri de départ**, au
lieu de « catalogue », qui reste dans le menu.
Alternative : alterner les créateurs dans les trente premières vignettes, pour
montrer d'emblée des arts variés ; ce serait un ordre à nous.

### Q5 — Le fond perdu porté par les images

**R** : couper le fond perdu de l'image à la réception (3,175 mm par côté), et
traiter le résultat comme n'importe quelle carte. FT-131 reconstruit alors le
fond perdu réglé (0 à 3 mm, ou celui de la Silhouette) par le miroir. L'éventail,
le panneau et la vue grande carte montrent l'image **coupée**, donc la carte finie.

- Coupe en pixels : `largeur × 3,175 / 69,35` à gauche et à droite, `hauteur ×
  3,175 / 94,35` en haut et en bas, arrondis au pixel. Le dpi annoncé n'est pas
  utilisé : il donnerait 0,1 mm d'écart.
- Règle de coupe : on coupe si le rapport largeur / hauteur dépasse 0,7255 (à
  mi-chemin entre une carte nue, 0,716, et une carte avec fond perdu, 0,735).
  Une image déjà au format de la carte n'est pas coupée.
- Après découpe au massicot, la carte est la même dans les deux cas.

Alternative : garder le vrai fond perdu de l'image quand il suffit. Le bord serait
celui de l'artiste au lieu d'un reflet, mais il faut toucher au moteur
d'impression commun à toutes les cartes. Possible plus tard, sans rien défaire.

### Q6 — Les cartes à deux faces

Scryfall donne déjà le nom de chaque face : la liste des 508 paires du serveur
est inutile, **R** : ne pas l'appeler (une requête de moins). La recherche porte
le nom du recto et celui du verso **dans la même requête**.

**R** : sur une carte à deux faces, et seulement là, un sélecteur **Recto · Verso**
en tête des filtres de la section (le sélecteur à segments de l'app, hors
maquette). Il marche pareil sur desktop, sur téléphone et pour un exemplaire
unique. Le badge ⧉ de l'éventail ne suffit pas : la feuille du téléphone n'en a
pas.

- Choisir un **recto** pose aussi le verso du même créateur, s'il en a
  **exactement un** et si l'exemplaire n'a pas déjà un verso MPC. Sinon le verso
  ne bouge pas : image de Scryfall, ou verso MPC déjà choisi.
- Choisir un **verso** ne touche pas au recto.
- « Aux N » applique cette règle à chaque exemplaire.

Alternative : ne jamais associer d'office.

### Q7 — La langue préférée

**R** : la section ignore la langue préférée et n'a pas de filtre de langue. Comme
pour un design perso, un art MPC ne porte pas de repère de langue ; la langue
choisie reste sur la ligne et reprend effet si on revient à une impression. Un
deck en français aura donc des cartes MPC en anglais.

### Q8 — Le téléchargement à la forge

**R** :

- L'image pleine définition n'est demandée **qu'à la forge**. Choisir une image
  ne télécharge rien de plus que sa vignette.
- Une à la fois, une seconde au moins entre deux. Ordre de grandeur, déduit de
  l'essai et non mesuré : 100 images différentes ≈ 5 minutes et 0,5 Go (5,3 Mo en
  moyenne sur les 108 images).
- L'image coupée est gardée sur disque (JPEG qualité 95, environ quatre fois plus
  léger que le PNG), par identifiant : elle sert à tous les decks. « Vider le
  cache » la retire et la compte.
- **Reprise** : une forge arrêtée garde les images déjà reçues ; relancer ne
  demande que les manquantes.
- **Refus ou panne** (403, 429, page de quota de Google à la place de l'image,
  fichier disparu, réseau, 5xx) : la forge s'arrête à cette image avec la carte
  d'erreur existante et son « Réessayer » (copy H1). Aucune relance automatique,
  et jamais de remplacement silencieux par Scryfall. Chaque appui sur
  « Réessayer » recommence à la première image manquante.
- Vignettes : demandées à Google seulement quand elles deviennent visibles,
  quatre à la fois au plus, puis gardées sur disque.

### Q9 — La decklist et l'export en ZIP

**R** : un suffixe `[mpc: <identifiant> <créateur>]`, sur le modèle de
`[perso: nom]`, après la langue :

```
1 Lightning Bolt (2ED) 162 [mpc: 1_2fndpXTmICPjtddZOwsP80uls9CQ87D MrTeferi]
```

- L'impression Scryfall reste écrite : une ancienne version de l'app, ou un autre
  outil qui ignore les crochets, retombe dessus. Limite : si on y change
  l'impression, l'ancienne version garde le suffixe, et l'art MPC revient dans la
  nouvelle.
- Vignette et téléchargement se déduisent de l'identifiant, et la légende du
  créateur : rouvrir un deck n'appelle **jamais** `mpcfill.com`.
- Verso choisi : un second suffixe `[mpc-verso: <identifiant> <créateur>]`.
- Les crochets d'un nom de créateur deviennent des parenthèses (« (Gavin) »).
- **ZIP (FT-121)** : le suffixe voyage dans la decklist ; l'image n'est pas jointe
  (12 Mo pièce pour une limite de 200 Mo, et ce serait redistribuer l'image d'un
  autre). Le format du ZIP ne change pas de version.
- **Site web** : il lit le suffixe, imprime l'impression Scryfall et le signale
  (copy H2) ; il garde le suffixe s'il réexporte.

### Q10 — Le découpage

**R** : une seule spec, trois lots, un essai de Matéo après L2 et après L3, fusion
seulement à la fin.

| Lot | Contenu |
|---|---|
| L1 | sans écran : client du catalogue, retenue, notation, téléchargement et coupe, pas d'upscale |
| L2 | panneau desktop : section, filtres, états, application, jetons, deux faces, vue grande carte |
| L3 | téléphone, avertissement du site, ZIP, captures complètes |

### Q11 — Un refus du serveur (hors maquette)

MP10 propose « Réessayer », juste pour une panne. Après un 403 ou un 429,
insister serait contourner le refus. **R** : plus aucune requête vers
`mpcfill.com` jusqu'à la prochaine ouverture de l'app, avec le même bloc que MP10,
sans bouton (copy H3).

Même règle pour les vignettes : après un 403 ou un 429 de Google, plus aucune
n'est demandée jusqu'à la prochaine ouverture, et « Image non téléchargée »
s'affiche sans bouton. À la forge, « Réessayer » reste : c'est un geste de
l'utilisateur, et il n'envoie qu'une demande.

### Q12 — Une version pour l'App Store ou Google Play

Riftbound en est déjà exclu (`PROXYFORGE_STORE`). **R** : même exclusion ici, tant
qu'il n'y a pas de licence sur les images. Une decklist qui
porte un art MPC s'y comporte comme sur le site : impression Scryfall et copy H2.

### Copy hors maquette, validée

| Code | Où | Français | Anglais |
|---|---|---|---|
| H1 titre | carte d'erreur de la forge | Image MPC Autofill non téléchargée | MPC Autofill image not downloaded |
| H1 corps | | L'image de {carte} ({créateur}) n'est pas disponible pour l'instant. Les images déjà reçues sont gardées. Réessayez plus tard ou choisissez un autre art. | The image for {card} ({creator}) isn't available right now. Images already received are kept. Try again later or pick another art. |
| H2 | avertissements de l'Aperçu, site et version de store | {n} arts MPC Autofill ne sont pas disponibles ici : l'impression de la carte est utilisée. | {n} MPC Autofill arts aren't available here: the card's printing is used instead. |
| H3 titre | section, après un refus | Catalogue indisponible | Catalog unavailable |
| H3 corps | | MPC Autofill refuse les demandes pour l'instant. L'app n'en enverra plus avant sa prochaine ouverture. Les impressions et vos designs restent disponibles ; la carte garde son art. | MPC Autofill is refusing requests for now. The app won't send any more until you reopen it. Printings and your designs are still available; the card keeps its art. |
| H4 | sélecteur, cartes à deux faces | Recto · Verso | Front · Back |

## Référence design canonique

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Section repliée | desktop | MP1 | bande verticale, sous-titre |
| Recherche, résultats, filtres, suite | desktop | MP2 à MP5 | section entière |
| Application, « Déjà appliqués », éventail | desktop | MP6, MP7, MP16 | légendes, sélection, « Aux N » |
| Vides et pannes | desktop | MP8 à MP11 | messages |
| Jeton | desktop | MP12 | même section |
| Feuille | téléphone | MP13 à MP15 | section et ses états |

Maquette : `refs/mpc-autofill/proxyforge-mpc-autofill.html` ; captures dans
`refs/mpc-autofill/captures/`.

### Écarts avec la maquette

| Code | Maquette | App | Raison |
|---|---|---|---|
| E1 | vignettes 100 × 140, panneau 384 | 136 × 190 et 444 ; 100 × 140 et 394 sous 720 px de haut | décisions de FT-122 et FT-124 |
| E2 | « Tri : pertinence » | « Tri : définition » au départ, « catalogue » dans le menu | Q4 |
| E3 | pied « 1 carte modifiée », pas de compteur | pied et compteur « Exemplaires » de FT-134 | la maquette précède FT-134 |
| E4 | « Sans art modifié » toujours là | montré si un résultat est étiqueté | Q3 |
| E5 | 412 images pour Lightning Bolt | le nombre réel (300 le 2026-12-22) | nombre fictif |
| E6 | pas de loupe dessinée | loupe au survol, comme sur les impressions, avec la vignette de 800 px | demande de Matéo après essai (2026-12-22) ; jamais les 12 Mo pour regarder |
| E7 | MP12 : menu « Langue » sur un jeton | pas de menu | l'app ne donne pas de langue à un jeton |
| E8 | rien pour le verso | sélecteur Recto · Verso sur les cartes à deux faces | Q6 |
| E9 | MP14, MP15 : la feuille monte en haut de l'écran | la feuille garde sa hauteur ; la section défile jusqu'à être visible | hauteur fixe de FT-126 ; les règles écrites de la maquette n'en parlent pas |
| E10 | pas de loupe sur téléphone | loupe toujours visible (zone de 44), vue plein écran : ← →, « Utiliser cette image », « Retour aux images » | même demande que E6 ; rien ne se survole au doigt |

## Contrat UI / copy / responsive

| Flux / écran | Copy figée (FR) | Copy (EN) | Notes |
|---|---|---|---|
| Titre | MPC Autofill | MPC Autofill | après « Impressions » |
| Repliée | arts de la communauté, haute définition | community art, high resolution | MP1, MP13 |
| Source | Images de la communauté, via MPC Autofill | Community images, via MPC Autofill | visible dans tous les états ouverts |
| Loupe | Agrandir — n'applique pas l'image · Utiliser cette image · Retour aux images · changer d'image · image 2 / 30 · Image : MPC Autofill · 800 dpi | Enlarge — doesn’t apply the image · Use this image · Back to images · change image · image 2 / 30 · Image: MPC Autofill · 800 dpi | AC-26 |
| Rappel | Déjà en haute définition : ces images ne sont pas agrandies. | Already high resolution: these images aren't upscaled. | visible dans tous les états ouverts |
| Recherche | Recherche dans le catalogue… | Searching the catalog… | MP2, squelettes |
| Filtre définition | Définition minimale · Définition : 800 dpi et plus | Minimum resolution · Resolution: 800 dpi and up | valeurs 300, 600, 800, 1 200 |
| Filtre créateur | Créateur | Creator | recherche « Rechercher un créateur » / “Search creators” |
| Case | Sans art modifié | No altered art | Q3 |
| Tri | Tri : définition (au départ) · catalogue · créateur | Sort: resolution · catalog · creator | Q4 |
| Compte | 412 images · 64 images sur 412 | 412 images · 64 of 412 images | espace insécable en français (la fine, U+202F, manque à Archivo : `forge_glyphs_test`) |
| Vignette | créateur, puis « 1 200 dpi » | “1,200 dpi” | infobulle : nom libre |
| Puce | Art modifié | Altered art | étiquette « Custom Art » |
| Suite | Afficher plus · 30 sur 1 426 | Show more · 30 of 1,426 | tuile en pointillés |
| Sous « Cet exemplaire » | MPC · Dom, Sélectionnée, MPC Autofill | MPC · Dom, Selected, MPC Autofill | MP6 |
| Légende | MPC · Dom | MPC · Dom | éventail, « Cet exemplaire », « Déjà appliqués » |
| Vide | Aucune image pour cette carte — Le catalogue de la communauté n'a rien pour {carte}. | No image for this card — The community catalog has nothing for {card}. | sans bouton |
| Vide filtré | Aucune image ne correspond — Aucune image de {carte} ne réunit ces filtres. — Retirer les filtres | No matching image — No image of {card} matches these filters. — Clear filters | |
| Panne | Catalogue indisponible — MPC Autofill ne répond pas pour l'instant. Les impressions et vos designs restent disponibles ; la carte garde son art. — Réessayer | Catalog unavailable — MPC Autofill isn't responding right now. Printings and your designs are still available; the card keeps its art. — Try again | MP10, MP15 |
| Image en panne | Image non téléchargée — Réessayer | Image not downloaded — Try again | non cliquable tant qu'elle manque |

H2 au singulier : « 1 art MPC Autofill n'est pas disponible ici : l'impression de
la carte est utilisée. » / “1 MPC Autofill art isn't available here: the card's
printing is used instead.” Titre du bloc : « MPC Autofill ». Résumé de la barre :
« 3 arts MPC Autofill indisponibles » / “3 MPC Autofill arts unavailable”. Le
téléphone n'a pas d'avertissements dans son Aperçu : H2 y paraît sur « Terminé ».

Téléphone (MP13 à MP15) : source et rappel au-dessus des filtres, filtres qui
défilent, compte sur sa ligne, grille de trois vignettes.

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| pertinence | ce n'en est pas une | catalogue |
| « officiel », « impression MPC » | images d'amateurs, pas des impressions | image, art |
| nom ou adresse d'une personne dans une requête | règle de Matéo | `proxyforge/<version>` |

## Invariants de cohérence

- Les filtres de la section ne touchent pas ceux des impressions, et inversement.
- La section est repliée à chaque ouverture du panneau sur une carte ; elle garde
  son état d'un exemplaire à l'autre de la même carte. Sans cela, le repli de
  FT-123, retenu pour la séance, déclencherait une recherche à l'ouverture.
- Choisir un art MPC ne change ni la quantité, ni l'impression écrite, ni la
  langue écrite.
- Un exemplaire porte une seule sorte d'art : impression, design perso ou MPC.
- La planche de l'accueil montre l'art MPC de la ligne, comme il s'imprimera, là
  où le jeu a le catalogue (essai de Matéo, 2026-12-22) ; en panne, le nom de la
  carte, jamais un autre art.
- Aucune panne de la section ne touche le reste du panneau.
- Hors de Magic, sur le web et dans une version de store : aucune trace de la
  section, aucune requête.
- Aucun nouveau composant : catégorie, sélecteur à segments, menus de filtre, vignette, tuile en
  pointillés, puce, messages et bouton « Réessayer » existent.

## Identité et transitions d'un art MPC

**Identité** : (impression, langue écrite, recto MPC, verso MPC). La clé la reprend
en entier : deux exemplaires au même recto et aux versos différents, ou sur deux
impressions différentes, restent deux arts. Les images, elles, sont gardées par
identifiant : deux clés peuvent partager un fichier.

| Geste | Effet |
|---|---|
| Choisir un art MPC sur une impression | ajoute le suffixe |
| Le choisir sur un design perso | retire `[perso]`, ajoute `[mpc]` |
| Choisir une impression, **y compris la sienne** | retire `[mpc]` et `[mpc-verso]` |
| Importer ou choisir un design perso | retire `[mpc]` et `[mpc-verso]` |
| « Revenir à Scryfall » | proposé aussi pour un art MPC, même effet |
| Changer la langue | la langue s'écrit, l'art MPC reste |
| « + » et « − » | visent la ligne de l'art du **dernier exemplaire** (règle de FT-134), pas la dernière ligne de même impression |
| Choisir un verso MPC sur un design perso | retire `[perso]` ; le recto revient à l'impression |
| « Annuler » | rétablit la ligne d'avant, suffixes compris |

« + » et « − » se trompent aujourd'hui de ligne quand une carte est répartie entre
une impression et un design perso (`stepCardLine` ne compare que l'impression).
Le même correctif sert aux deux.

Ligne qui porte `[perso]` **et** `[mpc]`, écrite à la main : le design perso prime
s'il existe ; s'il manque dans la bibliothèque, l'art MPC sert, et l'avertissement
de design manquant reste.

Une carte MPC ne compte pas parmi les cartes « restées en anglais », sauf si son
verso vient de Scryfall et n'existe qu'en anglais.

**Planche d'exemple** des réglages : elle garde l'image de Scryfall, car elle
montre l'effet de l'agrandissement, que les arts MPC ne reçoivent pas.

## Retenue envers le serveur

Pour `mpcfill.com` :


| Règle | Valeur |
|---|---|
| Déclencheur | l'ouverture de la section, et rien d'autre |
| Première recherche | une requête de plus, pour les sources |
| Requêtes pour une carte | une recherche, puis un détail par tranche de 1 000 identifiants (une pour presque toutes les cartes, deux pour Island) |
| Filtres, tri, « Afficher plus » | aucune requête : tout est local |
| Carte déjà cherchée | aucune requête jusqu'à la fermeture de l'app, même vide |
| Sources | gardées 7 jours sur disque |
| Parallélisme | la suivante part une seconde au moins **après la réponse** de la précédente |
| Ouvertures répétées pendant une recherche | la même recherche, pas une deuxième |
| Panneau fermé | ce qui n'est pas encore parti est abandonné ; ce qui est reçu est gardé et ne se redemande pas |
| Panne (réseau, 5xx, 404, délai de 30 s) | aucune relance automatique ; « Réessayer » ne refait que l'étape qui a échoué |
| Refus (403, 429) | plus rien vers cet hôte jusqu'à la prochaine ouverture de l'app |
| Tests | jamais le serveur réel : réponses enregistrées sous `test/fixtures/mpc_autofill/` |

Pour Google (vignettes et images) :

| Règle | Valeur |
|---|---|
| Vignettes | visibles seulement, quatre à la fois au plus, gardées sur disque |
| Images pleines | à la forge seulement, une à la fois, une seconde au moins après la fin de la précédente ; une seule file pour toutes les forges |
| Forge annulée | le téléchargement en cours est coupé avant qu'une autre forge ne commence |
| Panne ou refus | voir Q8 et Q11 ; aucune relance automatique |
| Identifiant lu dans une decklist | seulement `A-Z a-z 0-9 _ -`, sinon le suffixe est ignoré : il sert d'adresse et de nom de fichier |

Routes : `GET /2/sources/`, `POST /2/editorSearch/`, `POST /2/cards/`. La
deuxième est annoncée comme pouvant disparaître : son 404 donne MP10.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve |
|--------|--------------|--------|---------------------|--------|
| Jeu | `GameId` | magic | section présente | AC-1 |
| | | pokemon, lorcana, riftbound, yugioh, onePiece | absente | AC-1 |
| Plateforme | racine de composition | desktop, mobile | catalogue branché | AC-1 |
| | | web, store | `null` : section absente | AC-1, AC-21 |
| Carte | `CardKind` | card | recherche `CARD` | AC-2 |
| | | token, emblem, dungeon, helper | recherche `TOKEN`, nom Scryfall ; peut ne rien trouver (MP8) | AC-2 |
| Carte | faces | deux images (`faceNames` a deux noms) | un nom par face, sélecteur Recto · Verso | AC-15 |
| | | une image (split, adventure, flip… compris) | nom entier ; résultat non mesuré pour « A // B » | AC-2 |
| Image | `extension` | png, jpg, jpeg | lues à leur signature | AC-12 |
| | | autre | traitée comme un refus | AC-13 |
| Image | rapport | > 0,7255 | coupée | AC-12 |
| | | ≤ 0,7255 | gardée entière | AC-12 |
| Image | `cardType` | CARDBACK | jamais demandé | AC-2 |
| Image | `sourceType` | Google Drive | proposée | AC-3 |
| | | autre | écartée des résultats et du compte | AC-3 |
| Section | état | repliée, recherche, résultats, vide, vide filtré, panne, refus | MP1 à MP10, H3 | AC-4 à AC-8 |
| Ligne | `[perso]` et `[mpc]` ensemble | | le design perso prime ; s'il manque, l'art MPC sert | AC-10 |

## Persistance / offline

| Flux | Stockage | Succès | Échec | Notes |
|------|----------|--------|-------|-------|
| Sources | `<cache>/mpc/sources.json` | relu 7 jours | fichier illisible : redemandé | comptées dans le cache |
| Résultats d'une carte | mémoire | gardés jusqu'à la fermeture | — | |
| Vignettes | `<cache>/mpc/vignettes/` | jamais redemandées | tuile « Image non téléchargée » | « Vider le cache » |
| Images coupées | `<cache>/mpc/<identifiant>.jpg` | jamais redemandées | écriture `.part` puis renommage | « Vider le cache » |
| Choix | texte de la decklist | relu sans réseau | suffixe mal formé : ignoré, l'impression sert | |

## Critères d'acceptation

**Lot L1 — sans écran**

- [x] AC-1 : le catalogue n'existe que pour Magic, sur desktop et mobile hors
  store ; ailleurs aucune requête ne peut partir.
- [x] AC-2 : une recherche envoie le ou les noms de la carte, le bon type, toutes
  les sources, le nom en minuscules et les bornes de l'essai (0 à 1 500 dpi, 30 Mo
  au plus) ; puis lit le détail par tranches de 1 000.
- [x] AC-3 : la meilleure définition d'abord, puis l'ordre du catalogue ; définition minimale,
  créateur, « sans art modifié » et tri se combinent sans requête.
- [x] AC-9 : la retenue des deux tableaux est respectée. `mpcfill.com` : une
  requête à la fois, une seconde après la réponse, aucun en-tête au nom de
  l'app, sources gardées, séance mémorisée, plus rien après un
  403 ou un 429. Google : quatre vignettes à la fois au plus, plus aucune après un
  403 ou un 429, une image pleine à la fois.
- [x] AC-10 : `[mpc: …]` et `[mpc-verso: …]` se lisent, se réécrivent et
  s'exportent sans perdre le reste de la ligne (langue comprise, aussi dans la
  decklist imprimée), jetons et paires compris ; un identifiant invalide est ignoré.
- [x] AC-11 : une image MPC ne passe ni par l'upscale ni par le mélange de
  l'illustration, même mêlée à des cartes qui y passent ; la grille
  « En cours » garde chaque carte à sa place.
- [x] AC-12 : l'image est coupée selon la règle de Q5, puis reçoit le fond perdu
  réglé comme toute carte.
- [x] AC-13 : à la forge, une image à la fois ; un refus arrête la forge avec H1 ;
  relancer ne redemande pas les images reçues.
- [x] AC-14 : « Vider le cache » compte et retire images, vignettes et sources.

**Lot L2 — desktop**

- [x] AC-4 : MP1 à MP3 — section repliée à chaque ouverture, recherche à son
  ouverture seulement, source et rappel toujours visibles, + 40 px ouverte.
- [x] AC-5 : MP4 — filtres et tri de la section, indépendants de ceux des
  impressions ; menu « Créateur » de Q2.
- [x] AC-6 : MP5 — trente vignettes, « Afficher plus » en ajoute trente ; un
  changement de filtre ou de tri revient à trente.
- [x] AC-7 : MP8, MP9 — les deux vides.
- [x] AC-8 : MP10, MP11, H3 — panne, image en panne, refus ; le reste du panneau
  fonctionne.
- [x] AC-15 : cartes à deux faces selon Q6.
- [x] AC-16 : MP6, MP7, MP16 — appliquer à l'exemplaire, « Aux N », « Déjà
  appliqués », annulation, légende « MPC · créateur ».
- [x] AC-17 : MP12 — jetons, y compris au dos d'une paire.
- [x] AC-18 : la vue grande carte d'un art MPC montre la vignette de 800 px coupée
  et nomme sa source.
- [x] AC-26 : la loupe d'une vignette MPC l'agrandit sans l'appliquer (800 px,
  créateur, définition, « Art modifié ») ; ← → suivent les vignettes déjà montrées,
  une image demandée à la fois ; « Utiliser cette image » l'applique à
  l'exemplaire ouvert ; la loupe de « Cet exemplaire » montre son image MPC.
- [x] AC-24 : le tableau des transitions est respecté, « Annuler » compris.
- [x] AC-25 : « + » et « − » changent la ligne de l'art du dernier exemplaire (FT-134),
  pour un art MPC comme pour un design perso.
- [x] AC-19 : tous les textes existent en français et en anglais.

**Lot L3 — téléphone, site, ZIP**

- [x] AC-20 : MP13 à MP15 sur la feuille du téléphone.
- [x] AC-21 : le site lit le suffixe, imprime l'impression, affiche H2 et garde le
  suffixe à l'export.
- [x] AC-22 : un deck avec arts MPC s'exporte et se réimporte en ZIP à
  l'identique, sans image MPC jointe.
- [x] AC-23 : captures de l'app à côté de MP1 à MP16, sombre et clair ; essai réel
  de Matéo sur un petit deck.

## Cible de convergence

### Architecture cible

- `domain/mpc/` (Dart pur) : `MpcArt` (identifiant, créateur), `MpcImage`
  (résultat du catalogue), `MpcFilters`, `MpcCatalog` (port), règle de coupe.
- `data/mpc/` : client HTTP et sa retenue, cache des sources, magasin d'images.
- `Game` reçoit un `MpcCatalog?`, `null` partout sauf pour Magic sur desktop et
  mobile, comme `scans` (Gatherer).
- Un art MPC est, dans `PreviewCard` et `CopyArt`, un troisième cas à côté de
  l'impression et du design perso ; clé : voir « Identité et transitions ».
- Cubit : un nouveau mixin `_MpcOps` dans `parts/mpc_ops.dart` (règle d'EN-008).
- Une limite de quatre vignettes à la fois passe par `thumbnailHosts`, l'accroche
  de FT-118 pour les hôtes gardés.

### Reliquats / dépréciations

- `AGENTS.md` § Limites : ajouter `mpcfill.com`, `drive.google.com`,
  `drive.usercontent.google.com` et `lh3.googleusercontent.com` aux hôtes
  accordés (décision 1).
- `agents/architecture/overview.md` : la section et ses caches.

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier (sous `lib/features/forge/` sauf mention) | Action |
|----|--------|---------|--------|
| AC-1 | domaine, app | `domain/game/game.dart`, `data/magic/magic_game.dart`, `lib/app/composition_root.dart`, `lib/app/mobile_composition_root.dart` | étendre |
| AC-2, AC-9 | données | `data/mpc/http_mpc_catalog.dart` | créer |
| AC-3 | domaine | `domain/mpc/mpc_image.dart`, `domain/mpc/mpc_filters.dart` | créer |
| AC-10 | domaine | `domain/decklist_parser.dart`, `domain/decklist_rewriter.dart`, `domain/decklist_export.dart`, `domain/token_section.dart`, `domain/models/deck_entry.dart` | étendre |
| AC-11, AC-13 | domaine | `domain/forge_orchestrator.dart`, `domain/mpc/mpc_binding.dart`, `domain/models/forge_failure.dart` | étendre, créer |
| AC-12, AC-14 | domaine, données | `domain/mpc/mpc_crop.dart`, `data/mpc/mpc_image_store.dart` | créer |
| AC-4 à AC-8, AC-15 à AC-17 | présentation | `presentation/cubit/parts/mpc_ops.dart`, `presentation/cubit/state/{preview_card,copy_art,preview_state}.dart`, `presentation/widgets/{printings_panel,art_category,art_filters_bar,card_fan,card_tile}.dart`, `presentation/widgets/mpc_section.dart` | étendre, créer |
| AC-18 | présentation | `presentation/widgets/card_zoom_view.dart` | étendre |
| AC-16, AC-24, AC-25 | présentation, domaine | `presentation/cubit/parts/{art_choice_ops,design_ops,token_ops,preview_ops}.dart`, `domain/decklist_rewriter.dart`, `domain/deck_copies.dart` | étendre |
| H1 | présentation | `presentation/widgets/error_card.dart`, `presentation/mobile/widgets/mobile_error_card.dart` | étendre |
| AC-19 | l10n | `lib/l10n/flow_strings.dart`, `lib/l10n/fr/`, `lib/l10n/en/` | étendre |
| AC-20 | présentation | `presentation/mobile/widgets/printings_sheet.dart` | étendre |
| AC-21 | présentation | `presentation/widgets/warnings_panel.dart`, `presentation/mobile/widgets/mobile_warnings_card.dart`, `presentation/cubit/state/run_progress.dart` | étendre |

## Précédents réutilisés

| Mécanisme | Précédent | Réutilisé |
|-----------|-----------|-----------|
| Suffixe de decklist et liaison après résolution | `[perso: nom]`, `domain/design_binding.dart` (FT-077, FT-113) | étendu |
| Catégorie repliable, « Aux N », « Déjà appliqués » | `presentation/widgets/printings_panel.dart` (FT-122, FT-123) | étendu |
| Menus de filtre avec recherche | `presentation/widgets/art_filters_bar.dart` (FT-124) | menu rendu partageable |
| Source d'images facultative portée par le jeu | `Game.scans` (FT-082) | même forme |
| Magasin d'images gardées, écriture `.part` | `data/yugioh/kept_image_store.dart` (FT-118) | écriture et relecture seulement : ses trois tentatives ne conviennent pas |
| Débit espacé, horloge injectée | `data/scryfall_throttle.dart` | horloge et attente injectées seulement : il espace les départs, pas les réponses |
| Exclusion d'une version de store | `riftboundRegistration` (FT-119) | même drapeau |
| Sélecteur à segments | `presentation/widgets/forge_segmented.dart` | tel quel |
| Fond perdu en miroir | `domain/bleed_extension.dart` (FT-131) | tel quel |

## Scénarios BDD de cadrage

### Couche domaine et données (L1)

```gherkin
Feature: Catalogue MPC Autofill

  Scenario: AC-1 - Le catalogue n'existe que pour Magic sur desktop et mobile
    Given les racines desktop, mobile, mobile de store et web
    When chaque jeu est construit
    Then seul Magic, hors web et hors store, porte un catalogue MPC

  Scenario: AC-2 - Une carte se cherche en une recherche et un détail
    Given une réponse enregistrée de 300 identifiants pour Lightning Bolt
    When la carte est cherchée
    Then une recherche "CARD" et un détail partent, dans cet ordre

  Scenario: AC-2 - Au-delà de mille identifiants, le détail est découpé
    Given 1426 identifiants pour Island
    When la carte est cherchée
    Then deux détails partent, de 1000 puis 426 identifiants

  Scenario: AC-2 - Un jeton se cherche comme jeton
    Given le jeton Treasure
    When il est cherché
    Then la recherche porte le type "TOKEN"

  Scenario: AC-3 - Les filtres et le tri se combinent sans requête
    Given des résultats de 310, 800 et 1200 dpi de deux créateurs
    When la définition minimale est 800 et le tri "définition"
    Then seules les images de 800 dpi et plus restent, la plus fine d'abord
    And aucune requête ne part

  Scenario: AC-9 - Une carte déjà cherchée ne se redemande pas
    Given Lightning Bolt cherchée une fois
    When la section est rouverte dans la même séance
    Then aucune requête ne part

  Scenario: AC-9 - Les requêtes partent une par une
    Given une horloge simulée et deux cartes cherchées coup sur coup
    When les requêtes partent
    Then elles ne se chevauchent pas et une seconde au moins les sépare

  Scenario Outline: AC-9 - Un refus arrête tout
    Given le serveur répond <statut>
    When une autre carte est cherchée
    Then aucune requête ne part et la section est en refus
    Examples:
      | statut |
      | 403    |
      | 429    |

  Scenario: AC-9 - Quatre vignettes à la fois
    Given dix vignettes visibles
    When elles se chargent
    Then jamais plus de quatre demandes ne sont ouvertes

  Scenario: AC-9 - Un refus arrête les vignettes
    Given Google répond 429 à une vignette
    When une autre vignette devient visible
    Then aucune demande ne part

  Scenario: AC-9 - Une panne ne se relance pas seule
    Given le serveur répond 404 à la recherche
    When la carte est cherchée
    Then une seule recherche est partie et la section est en panne

Feature: Notation d'un art MPC

  Scenario: AC-10 - Aller et retour d'une ligne
    Given "2 Sol Ring (C21) 263 [Ramp] [fr] [mpc: abc_1-2 Dom]"
    When la ligne est lue puis réécrite avec 3 exemplaires
    Then seule la quantité change

  Scenario: AC-10 - Les crochets d'un créateur ne cassent pas la ligne
    Given une image du créateur "[Gavin]"
    When elle est appliquée puis relue
    Then la ligne porte "(Gavin)" et garde l'identifiant

  Scenario: AC-10 - Un suffixe mal formé est ignoré
    Given "1 Sol Ring (C21) 263 [mpc: ]"
    When la ligne est lue
    Then l'impression C21 263 est utilisée

  Scenario: AC-10 - Un identifiant invalide est ignoré
    Given "1 Sol Ring (C21) 263 [mpc: ../x Dom]"
    When la ligne est lue
    Then l'impression C21 263 est utilisée et aucun fichier n'est cherché

  Scenario: AC-10 - Les deux moitiés d'une paire de jetons
    Given une paire dont le dos porte un art MPC
    When la section des jetons est écrite puis relue
    Then le dos garde son art et le recto le sien

Feature: Forge d'un art MPC

  Scenario: AC-11 - Pas d'upscale
    Given un deck d'une carte Scryfall et d'une carte MPC
    When le deck est forgé avec le moteur
    Then le moteur ne reçoit que l'image Scryfall
    And chaque carte garde sa place dans la grille "En cours"

  Scenario Outline: AC-12 - Coupe selon le format
    Given une image de <taille>
    When elle est reçue
    Then l'image gardée mesure <gardée>
    Examples:
      | taille      | gardée      |
      | 3264 x 4440 | 2966 x 4142 |
      | 1500 x 2095 | 1500 x 2095 |

  Scenario: AC-13 - Une page de quota arrête la forge et la reprise continue
    Given trois images dont la deuxième reçoit une page HTML
    When le deck est forgé, puis relancé quand Google répond
    Then la première forge s'arrête en nommant la carte
    And la seconde ne demande que la deuxième et la troisième

  Scenario: AC-13 - Annuler coupe le téléchargement
    Given une image en cours de téléchargement
    When j'annule puis relance la forge
    Then jamais deux téléchargements ne sont ouverts en même temps

  Scenario: AC-14 - Vider le cache
    Given deux images, trois vignettes et les sources gardées
    When je vide le cache
    Then leur poids était compté et aucune ne reste
```

### Couche présentation (L2, L3)

```gherkin
Feature: Section MPC Autofill

  Scenario: AC-4 - Rien ne part à l'ouverture du panneau
    Given le panneau ouvert sur Lightning Bolt
    Then la section est repliée et aucune requête n'est partie
    When j'ouvre la section
    Then une recherche part, la source et le rappel sont visibles
    And le panneau est plus haut de 40 px

  Scenario: AC-4 - La section se replie pour une autre carte
    Given la section ouverte sur Lightning Bolt
    When j'ouvre Sol Ring
    Then la section est repliée et aucune requête n'est partie

  Scenario: AC-5 - Filtres séparés
    Given un filtre "Extension" actif sur les impressions
    When je choisis un créateur dans la section
    Then les impressions affichées ne changent pas

  Scenario: AC-6 - Afficher plus
    Given 1426 images
    When j'appuie sur "Afficher plus"
    Then soixante vignettes sont proposées et le compte dit "60 sur 1 426"

  Scenario: AC-6 - Un filtre revient à trente
    Given soixante vignettes proposées
    When je change le tri
    Then trente vignettes sont proposées

  Scenario: AC-7 - Rien pour cette carte
    Given le catalogue ne rend aucune image
    When j'ouvre la section
    Then "Aucune image pour cette carte" s'affiche sans bouton

  Scenario: AC-7 - Vide filtré
    Given des filtres qui n'acceptent aucune image
    When j'appuie sur "Retirer les filtres"
    Then toutes les images reviennent

  Scenario: AC-8 - La panne reste dans la section
    Given le catalogue ne répond pas
    When j'ouvre la section
    Then "Catalogue indisponible" et "Réessayer" s'affichent
    And je peux toujours choisir une impression

  Scenario: AC-8 - Un refus s'affiche sans bouton
    Given le serveur a répondu 429
    When j'ouvre la section d'une autre carte
    Then le texte H3 s'affiche sans "Réessayer" et aucune requête ne part

  Scenario: AC-8 - Une image en panne ne s'applique pas
    Given une vignette en échec
    When j'appuie dessus
    Then l'exemplaire garde son art et "Réessayer" relance cette seule vignette

  Scenario: AC-15 - Le verso du même créateur suit
    Given un recto d'un créateur qui a un seul verso
    When je choisis ce recto
    Then ce verso est posé aussi

  Scenario: AC-15 - Plusieurs versos : Scryfall reste
    Given un recto d'un créateur qui a trois versos
    When je choisis ce recto
    Then le verso garde l'image de Scryfall

  Scenario: AC-15 - Un verso déjà choisi est gardé
    Given un exemplaire qui porte déjà un verso MPC
    When je choisis un autre recto
    Then le verso ne change pas

  Scenario: AC-15 - Même recto, versos différents
    Given deux exemplaires au même recto MPC et aux versos différents
    When le deck est relu
    Then ils restent deux arts distincts

  Scenario: AC-24 - Revenir à sa propre impression
    Given un exemplaire 2ED 162 qui porte un art MPC
    When je choisis l'impression 2ED 162
    Then l'exemplaire montre 2ED 162 et la ligne n'a plus de suffixe MPC

  Scenario: AC-24 - Passer d'un design perso à un art MPC
    Given un exemplaire qui porte un design perso
    When je choisis une image MPC
    Then la ligne porte "[mpc: …]" et plus "[perso: …]"

  Scenario: AC-25 - Ajouter un exemplaire vise le bon art
    Given "3 Lightning Bolt (2ED) 162" et une ligne "1 …" du même numéro avec un art MPC
    And le dernier exemplaire de l'éventail est celui de l'impression 2ED 162
    When j'ajoute un exemplaire
    Then la première ligne passe à 4 et la seconde reste à 1

  Scenario: AC-18 - Vue grande carte
    Given un art MPC appliqué
    When je l'agrandis depuis la grille
    Then la vignette de 800 px coupée s'affiche et aucune image pleine n'est demandée

  Scenario: AC-26 - Agrandir une image du catalogue
    Given la section ouverte sur deux images
    When j'agrandis la première puis passe à la suivante
    Then la vignette de 800 px de chacune s'affiche à son tour et rien n'est appliqué
    When je choisis « Utiliser cette image »
    Then l'exemplaire ouvert la porte et la vue se ferme

  Scenario: AC-16 - Appliquer à un exemplaire, puis à tous
    Given quatre Lightning Bolt et l'exemplaire 2 ouvert
    When je choisis l'image de Dom
    Then la légende dit "3 × 2ED 162 · 1 × MPC · Dom"
    When je choisis "Aux 4" sur une autre image
    Then les quatre la portent et "Annuler" rétablit l'état d'avant

  Scenario: AC-17 - Un jeton
    Given le jeton Treasure ouvert
    When je choisis une image
    Then la section des jetons de la decklist porte le suffixe

  Scenario: AC-20 - Téléphone
    Given la feuille de Lightning Bolt à 390 x 844
    When j'ouvre la section
    Then les filtres défilent et la grille a trois colonnes

  Scenario: AC-21 - Le site retombe sur l'impression et le dit
    Given une decklist avec un art MPC ouverte sur le site
    Then la carte montre son impression, l'avertissement H2 est présent
    And la decklist copiée garde le suffixe

  Scenario: AC-22 - Aller et retour en ZIP
    Given un deck avec un art MPC et un design perso
    When il est exporté puis importé
    Then les deux arts sont retrouvés et seul le design a une image jointe
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test (sous `test/features/forge/`) | Cas minimum |
|---|---|---|---|
| `data/mpc/http_mpc_catalog.dart` | données | `data/mpc/http_mpc_catalog_test.dart` | corps envoyés, tranches, débit, refus, panne, sources gardées |
| `domain/mpc/mpc_filters.dart` | domaine | `domain/mpc/mpc_filters_test.dart` | chaque filtre, combinaison, trois tris, égalités |
| `domain/decklist_rewriter.dart` | domaine | `domain/decklist_rewriter_test.dart` | « + » et « − » par art, MPC et perso |
| notation | domaine | `domain/mpc/mpc_notation_test.dart` | aller-retour, crochets, mal formé, paire, `[perso]` prime |
| `domain/mpc/mpc_crop.dart`, `data/mpc/mpc_image_store.dart` | domaine, données | `domain/mpc/mpc_crop_test.dart`, `data/mpc/mpc_image_store_test.dart` | deux formats, seuil, page HTML, `.part`, vidage |
| `domain/forge_orchestrator.dart` | domaine | `domain/forge_orchestrator_mpc_test.dart` | mélange avec Scryfall, refus, reprise, tout MPC |
| racines de composition | app | `test/app/mpc_wiring_test.dart` | six jeux, store, web |
| `presentation/cubit/parts/mpc_ops.dart` | Cubit | `presentation/mpc_cubit_test.dart` | ouverture, repli, application, transitions, annulation, deux faces |
| section desktop, téléphone | widget | `presentation/mpc_section_view_test.dart`, `presentation/mobile/mpc_sheet_test.dart` | chaque état, copy FR et EN, tailles 1280 × 720, 800 × 600, 390 × 844 |

Fixtures : les réponses enregistrées par l'essai, réduites aux champs lus, et des
images synthétiques. Aucune image de la communauté n'est versionnée.

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios | Tests | Code | Preuves |
|----|------------|-----------|-------|------|---------|
| AC-1 | — | AC-1 | `mpc_wiring_test` | racines, `game.dart` | L1 vert, 2026-12-22 |
| AC-2, AC-9 | — | AC-2 ×3, AC-9 ×4 | `http_mpc_catalog_test` | `http_mpc_catalog.dart` | L1 vert |
| AC-3 | — | AC-3 | `mpc_filters_test` | `mpc_filters.dart` | L1 vert |
| AC-10 | — | AC-10 ×4 | `mpc_notation_test` | parseur, réécriture, export | L1 vert |
| AC-11, AC-13 | H1 | AC-11, AC-13 | `forge_orchestrator_mpc_test` | orchestrateur | L1 vert |
| AC-12, AC-14 | — | AC-12, AC-14 | `mpc_crop_test`, `mpc_image_store_test` | coupe, magasin | L1 vert |
| AC-4 à AC-8 | MP1 à MP5, MP8 à MP11, H3 | AC-4 à AC-8 | `mpc_section_view_test`, `forge_cubit_mpc_test` | `mpc_section.dart`, `mpc_ops.dart` | L2 vert, captures |
| AC-15 à AC-18, AC-24, AC-25 | MP6, MP7, MP12, MP16 | AC-15 à AC-18, AC-24, AC-25 | `forge_cubit_mpc_test`, `mpc_section_view_test` | cubit, états, vue grande carte | L2 vert, captures |
| AC-26 | essai de Matéo | AC-26 | `forge_cubit_mpc_test`, `mpc_section_view_test` | `zoom_ops`, `card_zoom_view`, `mpc_section` | L2 vert, captures |
| AC-19 | contrat | — | `mpc_section_view_test` (anglais), gardes de `test/l10n/` | l10n | L2 vert |
| AC-20 | MP13 à MP15 | AC-20 | `mpc_sheet_test` | `mpc_sheet_section.dart`, `mpc_zoom_screen.dart`, `printings_sheet.dart` | L3 vert, captures |
| AC-21, AC-22 | H2 | AC-21, AC-22 | `forge_cubit_mpc_test`, `forge_orchestrator_mpc_test`, `mpc_warning_view_test`, `done_view_test`, `deck_archive_roundtrip_test` | `PreviewCard.keptMpc`, `unavailableMpc`, avertissements ; ZIP sans changement | L3 vert, captures |
| AC-23 | MP1 à MP16 | — | `tool/qa/ft138_captures_test.dart` | — | captures, essai de Matéo |

## Risques

- **Accès au catalogue non garanti** : la section se retire en ne
  branchant plus le catalogue ; les decks gardent leur impression.
- **Route provisoire** : si `/2/editorSearch/` disparaît, la section affiche MP10.
- **Mémoire sur téléphone** : lire et couper une image synthétique de 14 Mpx
  (PNG de 13 Mo) demande environ 300 Mo au pic et 3 s, une image à la fois
  (`tool/qa/ft138_memory.dart`, Dart compilé, sur le Mac de Matéo le 2026-12-22).
  Pas mesuré sur un téléphone : à regarder pendant l'essai.
- **Quotas de Google non mesurés** : un deck entier n'a pas été essayé, et ne le
  sera pas par l'agent.
- **Droits** : les images restent à leurs auteurs. Le site du projet dit ne pas
  soutenir la revente ni un autre usage commercial, à garder en tête pour des
  impressions faites pour des clients.

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-12-23 | User-Agent `proxyforge/<version>` sur les demandes à `mpcfill.com` et à Google | aucun User-Agent propre à l'app, celui de Dart part par défaut (demande de Matéo) ; le reste de la retenue ne change pas | AC-9, `http_mpc_catalog.dart`, `mpc_image_store.dart`, `mpc_wiring.dart` et leurs tests |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Mémoire pendant une forge sur un vrai téléphone, non mesurée | essai concluant de Matéo au simulateur (2026-12-23) | la mesurer sur un téléphone, avec plusieurs arts MPC | |

## Validation finale / preuves

- [x] `dart format` sur `lib`, `test` et `tool`
- [x] `flutter analyze`
- [x] `flutter test`
- [x] Design canonique figé
- [x] QA exécutée

### Relecture de la spec (P2)

| Date | Verdict | Suite |
|------|---------|-------|
| 2026-12-22 | REJECTED : 7 bloquants, 13 mineurs | tous repris dans ce fichier |
| 2026-12-22 | seconde relecture, après la validation de Matéo : REJECTED pour deux contradictions (clé, « + » / « − ») | corrigées, avec quatre mineurs ; pas de troisième relecture, sur l'avis du relecteur |

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-12-22 | L1 : GO. `flutter analyze` : 0 erreur, 0 avertissement (250 infos, dont la dépréciation de `material.dart`) ; `flutter test` : 3 968 tests verts, dont 78 du lot. Aucun build, aucun appel réel au serveur | aucun | 0d79d0e |
| 2026-12-22 | L2, relecture indépendante du code : NEEDS_WORK | quatre, reproduits par des tests puis corrigés : écran en retard sur la decklist après deux choix rapides hors anglais ; `[fr]` perdu en posant ou en retirant un art MPC ; `[fr]` perdu sur une ligne `[perso]` ; débordement de 6 px sous un art MPC avec langue | 6129521 |
| 2026-12-22 | L2 : GO. `flutter analyze` : 0 erreur, 0 avertissement ; `flutter test` : 4 049 tests verts, plus un test de jetons ajouté ensuite (son fichier relancé, vert) ; 26 captures comparées à MP1 à MP12, MP16, H3, H4. Aucun appel réel au serveur ; l'essai de Matéo reste à faire (AC-23) | aucun | cd86ff4 |
| 2026-12-22 | L2, après le premier essai de Matéo : GO. Accueil et tri de départ corrigés ; `flutter analyze` : 0 erreur, 0 avertissement ; `flutter test` : 4 054 tests verts | aucun | c9612bf |
| 2026-12-22 | L2, loupe des images MPC (AC-26) : GO. `flutter analyze` : 0 erreur, 0 avertissement ; `flutter test` : 4 065 tests verts ; captures relues | aucun | 2e26ff9 |
| 2026-12-22 | L3, relecture indépendante du code : NEEDS_WORK | trois, reproduits par des tests puis corrigés : arts perdus ou recopiés sans catalogue par « Aux N », « Appliquer aux N » et « Déjà appliqués » ; liste d'un filtre hors de l'écran quand le clavier monte ; loupe qui applique l'image au lecteur d'écran. Quatre mineurs corrigés aussi | 1fda035 |
| 2026-12-22 | L3, seconde relecture, sur les corrections : NEEDS_WORK | un, reproduit puis corrigé : dos choisi d'un jeton perdu par « Aux N » sans catalogue. Deux mineurs laissés (relevé ci-dessous). Pas de troisième relecture | 4d073eb |
| 2026-12-22 | L3 : GO. `flutter analyze` : 0 erreur, 0 avertissement ; `flutter test` : 4 126 tests verts ; 74 captures, sombre et clair, celles du téléphone comparées à MP13 à MP15. Aucun appel réel au serveur ; l'essai de Matéo sur téléphone reste à faire (AC-23) | aucun | aa9df66 |
| 2026-12-23 | **Fusionné dans main** (a06e418) sur le mot de Matéo (« Fusionne en local »), après son essai concluant sur téléphone (simulateur) ; `flutter analyze` : 0 erreur, 0 avertissement ; suite sur `main` : 4 126 verts ; non poussé, pas en ligne ; spec gardée dans `specs/active` (Q6 et mémoire sur un vrai téléphone en suspens, clôture à Matéo) | aucun | a06e418 |

**Clos le 2026-12-23** sur la décision de Matéo (« clôture la spec FT-138 »), la
mesure de mémoire restant en dette ci-dessus. Pas en ligne à cette date.

### Relevé à la QA de L2

- Après un refus de Google, une vignette déjà en panne garde « Réessayer »
  jusqu'au premier clic : le bouton disparaît alors, sans aucune requête.
- Changer de filtre, de tri ou de face ramène au début de la section (non prévu
  par la maquette) : la bande restait sinon au milieu de l'ancienne liste.
- Choisir un autre recto garde le verso MPC déjà posé, même s'il vient du recto
  précédent (lettre de Q6). Confirmé par Matéo le 2026-12-23 : « Le laisser en
  place ».

### Relevé à la QA de L3

- Sans catalogue (site, version de store), « Aux N », « Appliquer aux N » et
  « Déjà appliqués » changent l'impression et laissent à chaque exemplaire l'art
  écrit sur sa ligne : ces gestes ne voient que l'impression. Un design perso, lui,
  remplace l'art, comme dans le tableau des transitions.
- Un design perso couvre l'art MPC de sa ligne sans l'effacer : il reste écrit
  quand un autre exemplaire change, et revient quand le design est supprimé,
  jetons compris (défaut antérieur au lot).
- La liste d'un filtre sortait par le haut quand le clavier montait sur un petit
  téléphone. Vu d'abord au simulateur, avec « Artiste » ; corrigé pour les deux.
- Au lecteur d'écran, la loupe et « Aux N » se confondaient avec leur vignette :
  les activer appliquait l'image. Chacun a maintenant sa propre action, sur desktop
  aussi.
- Laissé tel quel : une ligne écrite à la main avec `[perso]` **et** `[mpc]`. Les
  exemplaires d'un même design forment un seul groupe, qui n'a qu'un art couvert :
  il passe aux exemplaires qui rejoignent le design, et le second de deux arts
  différents se perd. L'app n'écrit jamais ces lignes.
- Non mesuré : la mémoire pendant la forge sur un vrai téléphone.

### Essai de Matéo du 2026-12-22 (desktop)

- L'accueil montrait l'impression au lieu de l'art MPC choisi : oubli de la spec,
  corrigé (`web_sheet.dart`, `GameScope.mpc`, quatre tests).
- Question sur l'ordre (« par popularité ? ») : non, celui des sources. Leur
  serveur ne donne aucune mesure de popularité (champs relevés pendant l'essai et
  code public) ; leur `priority` est une note technique, et l'ordre des sources
  passe avant elle. Une version publique récente de Proxxied (fork
  `alchemistake/open-source-proxies-at-home`) trie par nom, définition ou source,
  et met en avant les créateurs favoris de l'utilisateur ; le site en ligne n'a
  pas été vérifié. Ordre par défaut : la
  meilleure définition (décision de Matéo). Sur les réponses enregistrées, presque
  tout est à 1 200 dpi pour Sol Ring, Treasure ou Lightning Bolt : à égalité
  l'ordre du catalogue reste, donc un même créateur peut encore ouvrir la liste.
- « On n'a pas l'option d'agrandir » : loupe ajoutée (AC-26, écart E6 levé). Au
  passage, la loupe de « Cet exemplaire » ouvrait l'impression au lieu de l'art
  MPC porté : corrigé. Sur téléphone : avec L3.

### Essai de Matéo du 2026-12-23 (téléphone)

- « Essai concluant », sur la réponse à l'essai proposé au simulateur (iPhone 17
  Pro, petit deck). Aucun retour à corriger.
- Le verso MPC qui reste quand le recto change (Q6) : gardé tel quel, tranché par
  Matéo le 2026-12-23. La mémoire sur un vrai téléphone n'est pas mesurée.

## Hors scope

- Les autres jeux, le web, les dos de cartes.
- Le vrai fond perdu des images (Q5, alternative).
- Une recherche pour tout le deck, ou un choix automatique des arts.
- La recherche par extension et numéro (route `/3/` absente du serveur public).

## Artefacts temporaires

- `refs/mpc-autofill/` : la maquette et ses captures restent (référence canonique).
