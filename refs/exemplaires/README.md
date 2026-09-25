# refs/exemplaires — maquette canonique « Répartition des exemplaires »

Export Claude Design du 2026-09-25 (`~/Downloads/proxyforge - Répartition.html`,
bundle auto-extractible : manifest gzip + template), même projet que les
maquettes précédentes (tokens partagés). Répond au prompt
`refs/proxyforge/PROMPT-CLAUDE-DESIGN-exemplaires.md`.

| Fichier | Rôle |
|---------|------|
| `maquette/proxyforge-repartition.dc.html` | **Référence design canonique** : approche 1 (recommandée) 1A–1G clair / sombre, approche 2 (alternative) 2A–2G, H (mobile iOS, approche 1), I (composants, approche 1) |
| `maquette/a84f940e-….jsx` | cadre d'appareil iOS du canvas (mobile H) |
| `maquette/*.js` | runtime du canvas Claude Design + React / ReactDOM vendorisés |
| `maquette/*.jpg` | vignettes Scryfall des données d'exemple (`window.__resources`, injecté à l'extraction : la maquette s'ouvre hors ligne) |
| `maquette/*.woff2` | Inter / JetBrains Mono du prototype |

Servir : `python3 -m http.server --directory refs/exemplaires/maquette` puis
ouvrir `proxyforge-repartition.dc.html`. Le source HTML fait foi.

Réponse de la maquette (approche 1, recommandée) :

- **Compteur « Appliquer à [n] sur N »** dans l'en-tête du panneau des
  impressions, N = exemplaires du groupe ouvert, défaut n = N (le clic d'hier
  change tout). Baisser n puis cliquer une impression y déplace n exemplaires ;
  sur une impression déjà portée par un groupe, ils le rejoignent (fusion).
  Infobulle au survol : « Appliquer à 6 exemplaires ».
- **Cadre de carte répartie** dans la grille : bordure 1 px `--bd`, fond
  `--sf`, radius 12, marge −6 px ; un seul nom suivi de la répartition en
  mono (`Plains 11 = 5 + 6`) ; chaque groupe garde son badge `×n` (même ×1) et
  son code ; point `--pr` sur les groupes dont l'impression diffère de la
  ligne d'origine. Contour `--pr` quand un de ses groupes est ouvert.
- **Bande** : les impressions portées par un groupe passent en tête avec leur
  `×n`, puis un séparateur vertical, puis les autres.
- En-tête d'un groupe : `Plains · groupe DSK 272`. **Tout regrouper**
  (bouton secondaire, visible si la carte est répartie ; infobulle « Remettre
  les 11 exemplaires sur OTJ 272 ») regroupe sur l'impression du groupe ouvert.
- **Retours** 6 s au-dessus du panneau, avec « Annuler » : « Groupes
  fusionnés : 7 × BLB 262 », « Plains regroupé : 11 × OTJ 272 ».
- Tuile ×1 : « 1 exemplaire » à la place du compteur. Hors connexion :
  compteur grisé, « Impressions indisponibles — vérifiez la connexion. La
  carte garde son impression actuelle. » + « Réessayer ».
- Pied : « 3 cartes modifiées » (une carte répartie compte pour une).
- **Mobile** : même compteur dans la feuille (boutons 44 px) ; une carte
  répartie occupe toute la largeur de la grille 2 colonnes (la case voisine
  reste vide) ; note sous la bande « Touchez une impression pour y placer 6
  exemplaires ; les 5 autres gardent OTJ 272. ».

L'approche 2 (icône « Répartir » au survol, compteurs ± par groupe, menu
« Regrouper sur… ») est documentée pour mémoire, **non retenue** par la
maquette.
