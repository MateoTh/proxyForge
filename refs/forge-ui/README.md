# refs/forge-ui — maquette canonique de l'écran proxyforge

Export Claude Design du 2026-09-07 15:17 (`~/Downloads/maquette proxy.zip`),
projet « Maquette ProxyForge design system »
(https://claude.ai/design/p/f5e85fb4-4530-4274-aeca-5f1bd89216ea?file=proxyforge.dc.html).

| Fichier | Rôle |
|---------|------|
| `maquette/proxyforge.dc.html` | **Référence design canonique** : 6 planches × 2 thèmes (clair / sombre), variantes macOS / Windows via `platform`, états `upscaylDetected` / `decklistPasted` |
| `maquette/support.js` | runtime du prototype (charge React 18 depuis unpkg) — nécessaire pour le rendre, sans valeur de spec |

Planches : 1 Repos · 2 En cours · 3 Terminé · 4 Erreur bloquante · 5 Réglages · 6 Composants.

Les tokens (`--bg`, `--sf`, `--fg1`… par thème), dimensions, copies et
espacements sont **dans le source HTML** : c'est lui qui fait foi, pas un
rendu. Le prompt d'origine est dans `refs/proxyforge/PROMPT-CLAUDE-DESIGN.md`.

Cette maquette reste dans `refs/` tant qu'elle est citée comme référence
canonique par une spec (design-freeze).
