# refs/rendu — maquette canonique « Rendu » (FT-060, FT-061, FT-062)

Export Claude Design du 2026-09-25 (`~/Downloads/proxyforge - Rendu v2.html`,
bundle auto-extractible : manifest gzip + template), même projet que les
maquettes précédentes (tokens partagés). Répond au prompt
`refs/proxyforge/PROMPT-CLAUDE-DESIGN-rendu.md` (tour 1 + tour de correction).

| Fichier | Rôle |
|---------|------|
| `maquette/proxyforge-rendu.dc.html` | **Référence design canonique** : A1a/A1b (onglet Rendu, défauts 100 % · Neutre), A2a/A2b (illustration 30 %, Couleur Vif), A3a/A3b (Personnalisé +20 · +15 %, illustration 50 %), Ba/Bb (grisés : Ne pas upscaler, Sortie = ZIP), F1a/F1b (aucun deck), F2a/F2b (deck chargé, pas encore forgé), C (page imprimée de la Planche couleur), Da/Db (Aperçu, interrupteur Couleurs d'impression, badge cadre non reconnu), E (composants) |
| `maquette/*.js` | runtime du canvas Claude Design + React / ReactDOM vendorisés |
| `maquette/*.jpg`, `*.png` | images Scryfall embarquées (`window.__resources`, injecté à l'extraction : la maquette s'ouvre hors ligne) |
| `maquette/*.woff2` | Inter / JetBrains Mono du prototype |

Servir : `python3 -m http.server --directory refs/rendu/maquette` puis
ouvrir `proxyforge-rendu.dc.html`. Le source HTML fait foi.

Réponses de la maquette : **3ᵉ onglet** `Deck` · `Rendu` · `Installation`
(Deck et Installation inchangés), **point violet** sur l'onglet dès qu'une
valeur diffère du défaut, bouton `Planche couleur` en bas de l'onglet Rendu,
page de planche **séparée** de la Planche de calibrage (FT-057, inchangée).

Arbitrages pris après la maquette (consignés dans les specs) : planche couleur
**toujours en paysage** ; première carte du deck **au cadre reconnu** ; avant
la première forge, la planche **déclenche l'upscale de cette seule carte**
(résultat déposé dans le cache) au lieu d'omettre la bande Upscale.

Découpage : **FT-060** (livré le 2026-09-25) = couleur d'impression (onglet Rendu avec le groupe
Couleur, bouton et page de la Planche couleur — bande Couleur, interrupteur
de l'Aperçu). **FT-061** = planche couleur en grille 3 × 3 (upscale Sans ·
×2 · ×4 × couleur, portrait — remplace les bandes de la page C). **FT-062** =
couleur v2. **FT-063** = upscale de l'illustration (curseur, badge, planche) ;
la loupe est reportée à une spec suivante.
