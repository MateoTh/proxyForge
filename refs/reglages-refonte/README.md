# refs/reglages-refonte — refonte de l'écran Réglages

Export Claude Design reçu le 2026-12-21 (`~/Downloads/proxyforge-reglages-refonte_2.zip`,
deuxième version). Matéo a retenu **l'organisation B** (une liste de groupes,
puis le détail) le 2026-12-21.

C'est la **référence canonique** du chantier « Refonte des Réglages » (FT-132).
Elle complète `refs/maquette/` sans la remplacer : sur l'écran Réglages, elle
fait foi ; ailleurs, la maquette Forge reste la référence. Là où elle s'écarte
de l'app (voir la spec, § Écarts), **l'app prime**.

| Fichier | Contenu |
|---------|---------|
| `proxyforge-reglages-refonte.html` | règles, écrans RB1 à RB16 (RB1 en sombre et en clair : RB1c) |
| `proxyforge-reglages-refonte.md` | note d'interface (organisation, groupes, mesures, corrections, suppositions à vérifier) |
| `captures/` | une capture PNG par écran (×2), tirée de la page HTML par Chrome sans tête, cadre seul, pour la comparaison avec l'app |

| Code | Écran |
|------|-------|
| RB1, RB1c | desktop, à l'ouverture : Impression (sombre, clair) |
| RB2 | desktop, détail des traits aux cartes déplié |
| RB3 | desktop, disposition « Perso » |
| RB4 | desktop, Couleur et paire Avant / Après |
| RB5 | desktop, Recto-verso et dos, planche de calibrage |
| RB6 | desktop, Fichiers et moteur |
| RB7 | desktop, Silhouette : traits de coupe grisés |
| RB12 | desktop, Cartes et illustration |
| RB13 | desktop, Langue de l'app |
| RB16 | desktop, Traits aux cartes sur « Aucun » : détail grisé |
| RB8 | téléphone, premier niveau |
| RB9 | téléphone, détail Impression |
| RB14 | téléphone, Recto-verso et dos |
| RB10 | web étroit, premier niveau |
| RB11 | web large, Impression |
| RB15 | web large, Recto-verso et dos sans calibrage |

## Écart avec l'export

Une seule retouche : les cinq images (`agrandir-img/*.jpg`) sont **identiques
octet pour octet** à celles de `refs/maquette/agrandir-img/` ; la page les
charge donc depuis `../maquette/agrandir-img/` au lieu de `./agrandir-img/`.
La note `.md` est copiée telle quelle.

## L'ouvrir

Servir le dossier `refs/` (pas seulement `refs/reglages-refonte/`) :

```bash
python3 -m http.server 8788 --directory refs
```

puis ouvrir `http://localhost:8788/reglages-refonte/proxyforge-reglages-refonte.html`.
