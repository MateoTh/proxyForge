# refs/mobile — maquette canonique de proxyforge Mobile

Export Claude Design du 2026-09-11 (`~/Downloads/proxyforge - Mobile.html`,
bundle auto-extractible : la page se dépaquette en JavaScript, l'ouvrir via un
serveur HTTP local, pas en `file://`). Même système de tokens que
`refs/forge-ui/` (`--bg`, `--sf`, `--fg1`…, accent violet FT-038).

| Fichier | Rôle |
|---------|------|
| `proxyforge-mobile.html` | **Référence design canonique** du chantier mobile (10 rangées × 3 colonnes : iPhone clair, iPhone sombre, Pixel clair) |

Rangées (artboards `Na` iPhone clair · `Nb` iPhone sombre · `Nc` Pixel clair) :

| # | Écran | Spec |
|---|-------|------|
| 1 | Repos (decklist collée, lignes Sortie · Recto-verso · Jetons, note upscale, Forger 48) | FT-044 |
| 2 | Aperçu — grille (2 colonnes, ×N, pastille « modifiée », Forger N cartes) | FT-045 |
| 3 | Aperçu — impressions (bottom sheet, carrousel horizontal, Conserver / Utiliser) | FT-045 |
| 4 | En cours (résumé, liste d'étapes, bandeau de progression persistant + Annuler) | FT-044 |
| 5 | Terminé (fichier, vignettes des pages, Avertissements repliés, actions) | FT-046 |
| 6 | Erreur bloquante (Scryfall injoignable · Aucune carte reconnue) | FT-044 |
| 7 | Réglages · Deck (Sortie, Impression, Image du dos) | FT-047 |
| 8 | Réglages · Installation (Fichiers, Face arrière, Cache, Upscale indisponible) | FT-047 |
| 9 | Jetons (cartes, jetons détectés cochables + compteur, Forger N + M) | FT-048 |
| 10 | Composants mobile (boutons H 48/44/32, segmentés H 36/40, lignes H 52, bandeau, compteur) | transverse |

Pas d'upscale sur mobile : le moteur ne tourne pas sur un téléphone, la
maquette l'annonce (« Impression en 745×1040 — l'upscale ×2 à ×4 se fait sur
proxyforge Desktop »).

Le source HTML fait foi (tokens, dimensions, copy), pas un rendu. Cette
maquette reste dans `refs/` tant qu'elle est citée comme référence canonique
par une spec (design-freeze).
