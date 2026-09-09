# refs/jetons — maquette canonique « Jetons recto-verso » (FT-022 temps 2)

Export Claude Design du 2026-09-09 16:45 (`~/Desktop/proxyforge - Jetons
recto-verso.html`, bundle auto-extractible : manifest gzip + template), même
projet que `refs/forge-ui/`, `refs/apercu/` et `refs/impression/` (tokens
partagés). Il répond aux **deux** prompts (section Jetons + complément
recto-verso) : `refs/proxyforge/PROMPT-CLAUDE-DESIGN-jetons.md` et
`PROMPT-CLAUDE-DESIGN-jetons-recto-verso.md`.

| Fichier | Rôle |
|---------|------|
| `maquette/proxyforge-jetons-recto-verso.dc.html` | **Référence design canonique** : A1a/A1b (mode Recto-verso, défaut), A2a/A2b (survol de la vignette verso), Ca/Cb (mode Simple face), Ba/Bb (panneau « Choisir le dos »), D (composants) |
| `maquette/f8951ee5-….js` | runtime du canvas Claude Design (`x-dc`) |
| `maquette/8067ccd8-….js`, `af766dc2-….js` | React / ReactDOM vendorisés |
| `maquette/*.woff2` | Inter / JetBrains Mono du prototype |
| `maquette/*.jpg` | 12 vignettes Scryfall des données d'exemple |

Servir : `python3 -m http.server --directory refs/jetons/maquette` puis
ouvrir `proxyforge-jetons-recto-verso.dc.html`. Le source HTML fait foi
(tokens, dimensions, copy), pas un rendu.

États **non maquettés** par cet export (repris du prompt « Jetons », à
arbitrer dans la spec) : aucun jeton détecté (la section n'apparaît pas) ;
détection en cours (en-tête + `Détection…` + deux squelettes).

Écarts maquette ↔ prompts relevés à l'import : la nature « Aide » est portée
par The Ring dans les données d'exemple (le domaine le classe emblème) ; un
jeton déjà double face porte le badge recto/verso en bas à gauche et la note
« Déjà recto-verso », sans lien d'action ; le compteur d'une paire s'affiche
dans l'en-tête du panneau sous la forme `× 2 cartes` ; les liens « Tout
cocher · Tout décocher » suivent le segmenté.

Pivot FT-025 (2026-09-09, décision utilisateur) : la planche **A2** (vignette à
60 % et recto réduit au survol) est **abandonnée** ; la vignette du dos reste
fixe, le survol y fait apparaître une icône de retournement et le clic échange
les deux faces — la grande image ouvre les impressions de la face affichée.
