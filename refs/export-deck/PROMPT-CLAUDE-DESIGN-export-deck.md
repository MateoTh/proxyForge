# proxyforge — Exporter un deck complet en ZIP, le réimporter d'un geste

Prompt à envoyer à Claude Design (2026-12-11, FT-121). Maquette attendue :
`refs/export-deck/`.

---

## Contexte — à respecter absolument

On **fait évoluer** proxyforge (desktop macOS / Windows et site web) dans le
**même projet Claude Design** que la maquette Forge (« Maquette ProxyForge
design system », pages `forge-0` à `forge-7`). Réutilise **exactement** la
charte de la page 1 (`forge-1-charte`) : son bloc de tokens, sa typographie,
ses composants (boutons primaire / secondaire, carte de dépôt, bandeaux
d'avertissement et d'erreur, dialogues), la couleur d'accent **du jeu courant**
(Magic orange, Pokémon bleu, Lorcana, Yu-Gi-Oh!, Riftbound) et les couleurs
d'état inchangées. Pas de nouvelle couleur, pas de nouvelle typo. Desktop
**960 × 680** (minimum 800 × 600), web **1280 × 800** et **375** de large,
thèmes **sombre puis clair**, deck de démo `deck-test.txt` comme dans la
maquette.

Écrans existants concernés (codes de la maquette) :

- **R1 / R2 Repos (desktop)** : carte « Déposez une decklist .txt ici »,
  « Choisir un fichier… » ou coller la decklist.
- **A1 Grille (Aperçu desktop)** : pied de page avec « Copier la decklist »,
  « Retour », « Forger ».
- **Terminé desktop (T1–T3)** et **Terminé web (page 7)** : « Copier la
  decklist », et sur le web « Télécharger en .txt ».
- **Accueil web (page 7)** : zone de saisie de la decklist ; le dépôt
  d'images existe déjà sur les tuiles (design perso).
- **Mes designs (M1–M5)** : bibliothèque des designs perso, nom du design =
  lien avec le suffixe `[perso: nom]` de la decklist.

## Le besoin

Un client construit son deck **sur le site** et y crée des designs perso
(ses propres images, cadrées en 63:88 ; parfois un verso perso pour une
carte double face ; parfois un design perso sur un jeton). Il envoie
aujourd'hui la decklist **et** les images à part, et l'imprimeur doit
recréer chaque design à la main dans l'app desktop.

Voulu : un bouton **« Exporter le deck (.zip) »** qui produit un seul fichier
contenant la decklist à jour et toutes les images des designs perso ; et, de
l'autre côté, **déposer ce ZIP** dans l'app (desktop ou web) pour retrouver
le deck tel que le client l'a construit, directement dans l'**Aperçu**.

## Règles (fixées, à ne pas rediscuter)

1. **Export** sur le **web et le desktop**, à côté de « Copier la decklist »
   (Aperçu et Terminé). Pas sur mobile dans ce chantier.
2. **Import** sur le **desktop et le web**, par **dépôt du fichier** sur la
   zone de dépôt de l'accueil **et** par « Choisir un fichier… » (qui
   accepte désormais `.txt` et `.zip`).
3. Un deck **sans** design perso reste exportable (le ZIP ne contient alors
   que la decklist) et importable.
4. Le ZIP porte son **jeu**. À l'import, l'app **bascule sur le jeu du ZIP**
   si ce n'est pas le jeu courant (signalé dans l'avis d'import), charge la decklist
   et **ouvre l'Aperçu** comme si on avait cliqué « Changer les artworks ».
5. Les designs du client sont **ajoutés pour de bon** à « Mes designs ».
6. **Conflit de nom** : si « Mes designs » contient déjà un design du même nom
   **avec une image différente**, un **dialogue** demande quoi faire, design
   par design :
   - **Renommer** le design importé (nom proposé « Nom 2 », comme ailleurs dans
     l'app, modifiable ; la decklist suit) ;
   - **Remplacer** le mien par celui du client (attention : mes autres decks
     qui utilisent ce nom verront la nouvelle image) ;
   - **Garder le mien** (le deck utilisera mon design ; impossible si le mien
     est sur une autre carte : option désactivée avec la raison).
   Même nom **et** même image : aucun dialogue, le design est réutilisé.
   Plusieurs conflits : prévoir « Appliquer à tous » ou un dialogue en liste.
   « Annuler l'import » n'écrit rien.
7. **Rien n'est écrit** tant que le ZIP n'est pas entièrement vérifié : une
   erreur laisse la bibliothèque et l'accueil intacts.
8. Tout se fait sur la machine : aucun envoi en ligne.

## Écrans / états à maquetter (sombre + clair)

- **E1. Bouton d'export** dans le pied de l'Aperçu desktop (A1) et dans
  Terminé (desktop et web) : place à côté de « Copier la decklist » sans
  surcharger le pied (bouton secondaire ? menu « Copier ▾ » regroupant
  « Copier la decklist », « Télécharger en .txt », « Exporter le deck
  (.zip) » ?). Propose et justifie. Infobulle qui dit ce que contient le ZIP.
- **E2. Génération en cours** : quelques secondes pour un gros deck (images
  à rassembler) : état du bouton pendant la génération, puis confirmation
  (« deck-test.zip · 12 cartes · 3 designs perso · 4,2 Mo »). Desktop :
  fenêtre d'enregistrement du système (ne pas la dessiner, seulement l'avant
  et l'après). Web : téléchargement du navigateur.
- **E3. Dépôt d'un ZIP sur l'accueil desktop** (R1) : survol de la zone avec
  un fichier (retour visuel), libellé de la zone qui mentionne le ZIP
  (« Déposez une decklist .txt ou un deck .zip »).
- **E4. Dépôt d'un ZIP sur l'accueil web** : même chose, 1280 et 375.
- **E5. Lecture du ZIP** : état court pendant la vérification et l'ajout des
  designs (barre ou indicateur dans la carte de dépôt), puis arrivée dans
  l'Aperçu avec un avis « Deck importé : 3 designs perso ajoutés à Mes
  designs » (et « Jeu : Pokémon » s'il y a eu bascule).
- **E6. Dialogue de conflit de noms** : un conflit, puis plusieurs conflits ;
  vignettes côte à côte (le mien / celui du ZIP), nom de la carte, les trois
  choix, le champ du nouveau nom avec sa validation (nom vide, nom déjà
  pris), « Garder le mien » désactivé pour une autre carte.
- **E7. Erreurs** (dans la carte de dépôt ou en bandeau, à proposer) :
  - fichier qui n'est pas un ZIP lisible, ou ZIP qui n'est pas un deck
    proxyforge ;
  - **format trop récent** (« Ce deck vient d'une version plus récente de
    proxyforge : mettez l'app à jour. ») ;
  - **image manquante** ou illisible dans le ZIP (nommer le design) ;
  - ZIP **trop gros** ou suspect (trop de fichiers, chemin interdit) ;
  - **jeu inconnu** de cette version de l'app.
- **E7 bis. Erreur à l'export** : la decklist cite un design perso qui
  n'existe plus dans Mes designs (« image manquante » dans l'Aperçu) :
  l'export est refusé et nomme les designs à recréer ou à retirer.
- **E8. Composants** : bouton / menu d'export (repos, survol, en cours,
  désactivé), zone de dépôt (repos, survol avec fichier, lecture, erreur),
  ligne de conflit, en clair et sombre.

## Copy

Français, sobre, style outil, vouvoiement comme le reste de l'app. Propose
les libellés : bouton d'export et son infobulle, confirmation, libellé de la
zone de dépôt, avis d'import, titres et boutons du dialogue de conflit,
messages d'erreur (une phrase : ce qui ne va pas, puis quoi faire). Mots de
l'utilisateur : « deck », « decklist », « design perso », « Mes designs »,
« artwork », « jeton », « Verso » = 2ᵉ face.

## Données d'exemple

`deck-test.txt` de la maquette, avec trois designs perso :

| Ligne de decklist | Pourquoi |
|---|---|
| `1 Sol Ring (C17) 223 [perso: Sol Ring doré]` | carte simple, design perso |
| `1 Invasion of Tolvada (MOM) 241 [perso: Tolvada nuit]` | double face, recto **et** verso perso |
| un jeton du deck, sous `// Jetons`, suffixé `[perso: Jeton bleu]` | jeton à design perso |

Conflit d'exemple : « Mes designs » contient déjà « Sol Ring doré » avec une
autre image.

## Hors périmètre (ne pas dessiner)

Mobile, export d'images seules (l'ancienne sortie ZIP d'images est retirée
depuis longtemps et ne revient pas), envoi par mail ou par lien, réglages
d'impression dans le ZIP, recadrage à l'import.

## Livrables

E1 à E8 en sombre et clair, desktop 960 × 680 et web 1280 / 375, ajoutés au
même projet (nouvelle page `forge-8-export-deck` ou équivalent), avec une
courte note qui justifie l'emplacement du bouton d'export et la forme du
dialogue de conflit.
