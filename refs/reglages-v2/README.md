# refs/reglages-v2 — maquette canonique « Réglages v2 » (FT-032)

Export Claude Design du 2026-09-09 (`~/Desktop/proxyforge - Réglages v2.html`,
bundle auto-extractible : manifest gzip + template), même projet que les
maquettes précédentes (tokens partagés). Répond au prompt
`refs/proxyforge/PROMPT-CLAUDE-DESIGN-reglages-v2.md`.

| Fichier | Rôle |
|---------|------|
| `maquette/proxyforge-reglages-v2.dc.html` | **Référence design canonique** : A1a/A1b (onglet Deck, défauts), A2a/A2b (PDF seul, A4, 3 mm, recto-verso désactivé), A3a (Dos = Proxy), A3b (Dos = Personnalisée `dos-magic.jpg`), Ba/Bb (onglet Installation), Ca/Cb (Sortie = ZIP, impression grisée), D (composants : ligne Dos de carte, onglets, en-tête de groupe, ligne chemin + bouton, Upscayl introuvable) |
| `maquette/*.js` | runtime du canvas Claude Design + React / ReactDOM vendorisés |
| `maquette/*.woff2` | Inter / JetBrains Mono du prototype |

Servir : `python3 -m http.server --directory refs/reglages-v2/maquette` puis
ouvrir `proxyforge-reglages-v2.dc.html`. Le source HTML fait foi.

Réponses de la maquette aux pistes du prompt : **deux onglets** `Deck` ·
`Installation` (segmenté pleine largeur h 32 sous l'en-tête), panneau
**élargi à 480 px**, titres de groupe 11/600 majuscules `--fg4`, **une note
par groupe** (Impression : phrase composée recto-verso · traits ; Dos de carte
: phrase selon le dos), grisé à **0,45**. La ligne Dos de carte a cinq cases
de 78 px : Aucune · Classique · Classique uni · Proxy · Personnalisée… ; les
vignettes des dos intégrés sont des pictogrammes dans la maquette, l'app
affiche les vraies images (`assets/backs/`).
