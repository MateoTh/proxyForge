# Fixtures Scryfall

Réponses réelles de `api.scryfall.com`, enregistrées le 2026-09-07 avec un
User-Agent explicite et ~150 ms entre requêtes. Une par `layout` arbitré dans
FT-001, plus un lot `/cards/collection` contenant des `not_found` (FT-002 :
le `data` renvoyé est plus court que la liste d'identifiants — un appariement
positionnel est faux).

| Fichier | Carte | `layout` réel |
|---------|-------|---------------|
| `normal.json` | Lightning Bolt | normal |
| `transform.json` | Delver of Secrets | transform |
| `modal_dfc.json` | Valakut Awakening | modal_dfc |
| `double_faced_token.json` | Human // Wolf | double_faced_token |
| `reversible_card.json` | Zndrsplt, Eye of Wisdom | reversible_card |
| `split.json` | Fire // Ice | split |
| `adventure.json` | Bonecrusher Giant | adventure |
| `flip.json` | Bushi Tenderfoot | flip |
| `aftermath.json` | Dusk // Dawn | **split** — `aftermath` n'existe plus côté Scryfall |
| `meld.json` | Hanweir Garrison | meld |
| `collection_with_not_found.json` | 5 identifiants → 3 `data`, 2 `not_found` | — |

Aucun test ne doit appeler le réseau : ces fichiers sont la seule source.
