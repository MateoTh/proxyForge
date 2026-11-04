# refs/langue — maquette « Langue des cartes »

Export Claude Design du 2026-11-03 (`~/Downloads/Maquette ProxyForge design
system.zip`), même projet que les maquettes précédentes. Répond au prompt
`refs/proxyforge/PROMPT-CLAUDE-DESIGN-langue.md`.

| Fichier | Rôle |
|---------|------|
| `maquette/proxyforge-langue.dc.html` | **Référence design canonique** : A (Réglages › Deck), B (grille mixte, résumé), C–F (panneau, approche 1 retenue), mobile, composants |
| `maquette/support.js` | runtime du canvas Claude Design |
| `maquette/ios-frame.jsx` | cadre d'appareil iOS (planches mobiles) |

Vignettes chargées en ligne depuis Scryfall ; ouvrir via un serveur HTTP local.

Arbitrages (2026-11-03) : **approche 1** (sélecteur de langue dans l'en-tête
du panneau ; l'approche 2, puces sous chaque impression, est écartée).
Point ouvert de la règle 5 tranché : une carte **remise en anglais à la
main** s'écrit avec le suffixe `[en]`, pour rester en anglais quand on
recolle la decklist avec une autre langue préférée. Sans suffixe, une carte
suit la langue préférée. La maquette ne montre pas ce suffixe : à reporter
dans le contrat UI de la spec.
