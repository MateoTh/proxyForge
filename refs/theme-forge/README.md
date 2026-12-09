# refs/theme-forge — design system « Forge »

Export Claude Design du 2026-12-09 (`~/Downloads/Maquette ProxyForge design
system-project.zip`). Il remplace l'identité Inter + violet `#7C5CF0`
(FT-038), jugée trop proche des choix par défaut des outils d'IA.

Cette maquette est l'aboutissement de quatre passes.

| Passe | Prompt | Résultat |
|-------|--------|----------|
| 1 | `prompts/PROMPT-CLAUDE-DESIGN-design-system-v2.md` | direction « Classeur » : propre, mais sans caractère (écartée) |
| 2 | `prompts/PROMPT-CLAUDE-DESIGN-design-system-v3-caractere.md` | deux directions poussées : **Forge retenue**, Quadri abandonnée |
| 3 | `prompts/PROMPT-CLAUDE-DESIGN-design-system-v4-lisibilite.md` | Forge rendue lisible : sept règles, un héros par écran |
| 4 | `prompts/PROMPT-CLAUDE-DESIGN-design-system-v5-finitions.md` | huit finitions avant le gel |

| Fichier | Rôle |
|---------|------|
| `maquette/proxyforge-forge.dc.html` | **Référence design canonique**. Elle contient la liste de contrôle de la passe 4 et les écrans Repos (R1 vide, R2 collée), En cours (E3 téléchargement, E4 upscale), Terminé (T), Aperçu (A1 grille, A2 panneau des impressions), Réglages (S1 Deck, S2 Rendu, S3 Installation) et l'accueil web (1280, 1280 Silhouette, 720). Chaque écran est dessiné en clair et en sombre, avec ses sept règles vérifiées. Le bloc « Tokens Forge — v3 » est en fin de page. Dans l'export, le fichier s'appelait `proxyforge-passe2.dc.html`. |
| `maquette/support.js` | runtime du canvas Claude Design |
| `maquette/agrandir-img/` | copies locales des images Scryfall, utilisées en secours |
| `logo/proxyforge-logo.html` | **Référence canonique du logo** (passe logo du 2026-12-09, prompt `prompts/PROMPT-CLAUDE-DESIGN-logo-forge.md`) : trois variantes et leur critique, **A retenue** par Matéo (neuf carrés, centre orange). On y trouve la marque en trois versions, le logotype, la tuile d'encre et les icônes macOS, Windows, iOS, Android et web, avec leur mise en situation. |
| `logo/geometrie-logo.txt` | **Géométrie normative** : repère, petites tailles calées au pixel, tuile et échelle par plateforme |
| `logo/icons/` | SVG et PNG exportés, qui servent de **référence visuelle** pour FT-093 (les icônes y sont régénérées par `tool/gen_icon.swift`, pas copiées : l'iOS 1024 exporté a un canal alpha) |

Pour l'ouvrir, passer par un serveur HTTP local (`.claude/launch.json` →
`mockup-theme-forge`, port 8775). La page charge `./_runtime/open-from-disk.js`,
qui est absent ici. C'est le chargeur de l'export « ouvrir depuis le disque » ;
servi en HTTP, il n'a aucun effet.

Les polices viennent de Google Fonts **dans la maquette seulement**. Dans l'app,
Big Shoulders Display, Archivo et Martian Mono seront embarquées (licence OFL) :
c'est la règle « Scryfall seul ».

## Ce que fixe la maquette

- **Identité** :
  - Big Shoulders Display 800 pour un héros par écran ;
  - Archivo 400 / 700 pour le texte ;
  - Martian Mono condensée (`wdth` 75) pour les données ;
  - fonds encre `#0E0D0B` (sombre) et papier `#E9E3D8` (clair), orange `#FF8C1A` ;
    la planche imprimée a ses propres tokens, identiques dans les deux thèmes :
    `paper` `#F2EDE4` et `ink` `#14110D` ;
  - arrondis 0 / 4 / 999 et une seule ombre ;
  - logo (passe logo, variante A) : grille 3 × 3 de carrés de 16 dans un repère 64, à l'encre, celui du centre en orange ; tuile d'icône en encre.
- **Les sept règles de lisibilité** :
  1. un héros par écran ;
  2. chaque information n'est dite qu'une fois ;
  3. la planche n'apparaît que là où elle est vraie ;
  4. au plus une ligne technique en mono par écran ;
  5. un seul chiffre géant, avec son unité ;
  6. l'orange est réservé à l'action principale, à ce qui est en cours et à la progression ;
  7. aucun texte coupé.

## Écarts de la maquette, tranchés au gel

Ces écarts sont consignés dans FT-091 (§ Journal de pivot). Ils sont repris par
le chantier de recomposition des écrans desktop.

| Écart | Décision |
|-------|----------|
| Le bouton « Changer les artworks » remplace « Aperçu des cartes » (Repos desktop et web) | **Non retenu pour l'instant** : la copy de l'app reste « Aperçu des cartes ». À trancher avec Matéo lors de la recomposition. |
| La grille En cours passe de 8 à 6 colonnes, avec seulement 3 rangées visibles | **Non retenu** : on revient à la mosaïque complète de la passe 3, 8 colonnes avec toutes les cartes uniques visibles. |
| Réglage « Découpe : Massicot · Presse · Silhouette » ; accueil web en Silhouette A3 | **Conforme à l'app** (FT-081, `cutLayoutLabel`) : retenu. |
| Planches p. 3 à p. 8 de Terminé, qui répètent les mêmes images | **Illustratif** : seule la composition fait foi, pas le contenu des vignettes. |
| Vert et ambre du thème clair : le CSS de la page (`#2E7D4F`, `#9A6A00`) ne correspond pas au bloc de tokens (`#276D44`, `#835900`) | **Le bloc de tokens fait foi** : ses valeurs passent le contraste AA 4,5:1 sur le fond, celles du CSS non (3,95 et 3,71). |
