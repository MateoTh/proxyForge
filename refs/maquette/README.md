# refs/maquette — maquette proxyforge, charte Forge

Export Claude Design du 2026-12-09 (`~/Downloads/Maquette ProxyForge design
system-project.zip`). C'est **la seule maquette du projet** : huit pages, une
seule charte, tous les écrans de l'application. Elle remplace toutes les
anciennes pages, qui ont été retirées de `refs/` (voir « Ce qu'elle
remplace »).

| Page | Contenu | Codes d'écran |
|------|---------|---------------|
| `forge-0-index.dc.html` | sommaire, table fonctionnalité → écran, décisions, points ouverts | — |
| `forge-1-charte.dc.html` | **charte figée** : sept règles, couleurs, typographie, composants, langage planche, logo, bloc de tokens | C, TY, K, F |
| `forge-2-desktop-flux.dc.html` | Repos, En cours, Terminé, erreurs (fenêtre 960 × 680) | R1, R2, E3, E4, T1–T3, X1–X3 |
| `forge-3-desktop-artworks.dc.html` | grille, impressions, grande carte, répartition, langue, designs perso | A1–A3, P1, P2, L1, L2, M1–M5 |
| `forge-4-desktop-jetons.dc.html` | détection, quantités, recto-verso | J1–J5 |
| `forge-5-desktop-reglages.dc.html` | Deck, Rendu, Installation, planche couleur, calibrage | S1–S7 |
| `forge-6-mobile.dc.html` | flux, artworks, jetons, réglages, jetons thermiques (390 × 844) | MB1–MB12, TH1–TH5 |
| `forge-7-web.dc.html` | accueil dans les trois formats, forge, résultat, réglages web, téléphone (1280 × 800) | W1–W8 |

Chaque écran est dessiné en sombre puis en clair, avec le même deck de démo
(`deck-test.txt`, 20 lignes).

Autres fichiers : `support.js` (runtime du canvas Claude Design),
`ios-frame.jsx` et `android-frame.jsx` (cadres de téléphone), `agrandir-img/`
(copies locales des images Scryfall).

Non repris de l'export : `_runtime/` (chargeur « ouvrir depuis le disque »,
3,4 Mo, hors design) et `uploads/` (trois briefs déjà présents dans
`refs/proxyforge/`, une capture de l'ancienne icône).

## L'ouvrir

Passer par un serveur HTTP local, par exemple :

```bash
python3 -m http.server 8780 --directory refs/maquette
```

puis `http://localhost:8780/forge-0-index.dc.html`. Chaque page charge
`./_runtime/open-from-disk.js`, absent ici : servi en HTTP, ce script n'a
aucun effet. React, Babel et les polices viennent d'un CDN **dans la maquette
seulement** ; dans l'app, les polices sont embarquées et Scryfall reste le
seul service contacté.

## Ce qui fait foi

- Le source HTML (tokens, dimensions, copy), pas un rendu.
- Pour le thème : la page 1 seule, et son bloc « Tokens ».
- Les « Décisions » et « Points ouverts » de la page 0. Un point ouvert n'est
  pas une décision : il se tranche avec Matéo dans la spec du chantier.
- Les états que la maquette ne redessine pas (par exemple la série vide ou la
  recherche des jetons thermiques) gardent leur comportement actuel, habillé
  par la charte.

## Ce qu'elle remplace

Les anciennes pages restent dans l'historique git ; le dernier commit qui les
contient est `219fc39` (`git show 219fc39:refs/<chemin>`). Les specs closes et
quelques commentaires du code citent encore ces dossiers : cette table dit où
regarder aujourd'hui.

| Ancien emplacement | Specs | Aujourd'hui |
|--------------------|-------|-------------|
| `refs/forge-ui/`, `refs/identity/proxyforge-ecrans-principaux.html` | FT-002, FT-038, FT-039 | page 2 |
| `refs/apercu/` | FT-009, FT-064 | page 3, A1 et A2 |
| `refs/agrandir/` | FT-084 | page 3, A3 ; page 6, MB7 |
| `refs/exemplaires/` | FT-065 | page 3, P1 et P2 ; page 6, MB8 |
| `refs/langue/` | FT-079, FT-080 | page 3, L1 et L2 ; page 5, S2 ; page 6, MB9 |
| `refs/designs-perso/` | FT-077 | page 3, M1 à M5 ; page 6, MB10 |
| `refs/jetons/` | FT-022, FT-024, FT-025 | page 4 ; page 6, MB11 |
| `refs/reglages-v2/` | FT-032 | page 5, S1, S2 et S5 |
| `refs/rendu/` | FT-060 à FT-063 | page 5, S3, S4 et S6 |
| `refs/impression/` | FT-012, FT-057, FT-058, FT-081 | page 5, S1 et S7 ; page 1, F |
| `refs/mobile/` | FT-044 à FT-050, FT-086 | page 6, MB1 à MB12 |
| `refs/impression-thermique/proxyforge-mobile-jetons.html` | FT-070 à FT-072 | page 6, TH1 à TH5 |
| `refs/web-accueil/maquette/` | FT-089 | page 7 |
| `refs/theme-forge/maquette/` | FT-091 | page 1 |
| `refs/theme-forge/logo/proxyforge-logo.html`, `refs/identity/proxyforge-logos.html`, `refs/identity/proxyforge-mark.svg` | FT-042, FT-093 | page 1, « Logo et icônes d'application » |

Ne sont pas des maquettes et restent en place : `refs/proxyforge/` (script de
référence, briefs), `refs/theme-forge/logo/` (géométrie normative et fichiers
d'icônes), les dossiers `qa/` et les `preuve-*.png` (preuves des specs
closes), `refs/impression-thermique/PROTOCOLE.md`, `refs/print-layout/`.
