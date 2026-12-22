# refs/editeur-dispositions — éditeur de dispositions d'impression

Export Claude Design reçu le 2026-12-22 (`~/Downloads/proxyforge-editeur-dispositions_1.zip`,
deuxième version, empreinte SHA-256 commençant par `1ead89738c52fa8f`). La première
version (sans « _1 », écrans ED1 à ED9) est **périmée** et n'est pas importée.

C'est la **référence canonique** du chantier « Éditeur de dispositions » (FT-137).
Elle complète `refs/reglages-refonte/` et `refs/maquette/` sans les remplacer : sur
le réglage Disposition, l'éditeur et l'emplacement vide de l'Aperçu, elle fait foi ;
ailleurs, les maquettes antérieures restent la référence. Là où elle s'écarte de
l'app (voir la spec, § Écarts avec la maquette), **la spec prime**.

| Fichier | Contenu |
|---------|---------|
| `proxyforge-editeur-dispositions.html` | règles et écrans ED1 à ED12 |
| `proxyforge-editeur-dispositions.md` | note d'interface (principe, fond perdu, saisie, écrans, 17 suppositions) |
| `captures/` | une capture PNG par écran (×2), tirée de la page HTML par Chrome sans tête (cadre de l'écran seul, titre compris), pour la comparaison avec l'app |
| `captures-app/` | lot L2 : les mêmes écrans rendus par l'app (`tool/qa/ft137_l2_captures_test.dart`), sombre et clair, desktop 960 × 680, web large 1280 × 800 (ED3w), téléphone 390 × 844 (ED9) ; ED8 est la planche de Terminé, tirée sans les images des cartes |
| `pdf/` | lot L1 : pages des six PDF de démo en JPEG (les PDF, lourds, sont ignorés par git) |

| Code | Écran |
|------|-------|
| ED1, ED1b | le réglage Disposition (liste) ; une disposition perso choisie |
| ED11 | la liste sous le papier Letter, dispositions grisées « pour A4 » |
| ED2 | dialogue de création |
| ED3, ED3b, ED3w | l'éditeur (copie de Massicot ; deux colonnes, champ en saisie ; web large) |
| ED10 | copie de Presse : deux écarts |
| ED4 | un emplacement vide |
| ED5, ED5b | erreur (dépasse de la feuille) ; avertissement (zone imprimable) |
| ED6 à ED6d | renommer, supprimer, toast, disposition fixe survolée |
| ED7, ED7b | copie de Silhouette ; hors de la zone des repères |
| ED12 | copie de Silhouette sans export (Letter) |
| ED8 | planche de l'Aperçu avec un emplacement vide |
| ED9 | téléphone : choix seul |

## Écart avec l'export

Une seule retouche : les cinq images (`agrandir-img/*.jpg`) sont **identiques
octet pour octet** à celles de `refs/maquette/agrandir-img/` ; la page les
charge donc depuis `../maquette/agrandir-img/` au lieu de `./agrandir-img/`.
La note `.md` est copiée telle quelle.

## L'ouvrir

Servir le dossier `refs/` (pas seulement `refs/editeur-dispositions/`) :

```bash
python3 -m http.server 8790 --directory refs
```

puis ouvrir `http://localhost:8790/editeur-dispositions/proxyforge-editeur-dispositions.html`.
