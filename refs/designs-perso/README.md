# refs/designs-perso — maquette canonique « Mes designs »

Export Claude Design du 2026-11-03 (`~/Downloads/Maquette ProxyForge design
system.zip`, projet complet), même projet que les maquettes précédentes
(tokens partagés). Répond aux prompts
`refs/proxyforge/PROMPT-CLAUDE-DESIGN-designs-perso.md` puis
`refs/proxyforge/PROMPT-CLAUDE-DESIGN-designs-perso-v2.md`.

| Fichier | Rôle |
|---------|------|
| `maquette/proxyforge-designs-perso.dc.html` | **Référence design canonique** : A1–A3 (import, cadrage, répartition mixte), B1–B3 (carte inventée, ligne introuvable, grille), C (bibliothèque Mes designs), D (image manquante), A4–A6 (v2 : designs proposés d'un deck à l'autre, indicateur de grille), mobile, composants |
| `maquette/support.js` | runtime du canvas Claude Design |
| `maquette/ios-frame.jsx` | cadre d'appareil iOS (planches mobiles) |

Les vignettes sont chargées **en ligne** depuis Scryfall (pas de copie
locale) : la maquette demande le réseau. Ouvrir via un serveur HTTP local
(`.claude/launch.json` → `mockup-designs-perso`), pas en `file://`.

Arbitrages (2026-11-03) : **approche 1** (tout depuis l'Aperçu) ; un design
est rattaché à **la carte** (toutes impressions et langues), **proposé** dans
la bande (Importer → designs de la carte, du plus récent au plus ancien →
impressions Scryfall), jamais appliqué tout seul ; indicateur discret
(icône + nombre après le code) sur les tuiles de la grille qui ont des
designs, absent dès qu'un design est appliqué ; recto perso sans verso perso
→ la 2ᵉ face Scryfall reste.
