# Fixtures Scryfall

Réponses réelles de `api.scryfall.com`, enregistrées le 2026-09-07 avec un
User-Agent explicite et ~150 ms entre requêtes. Une par `layout` arbitré dans
FT-001, plus un lot `/cards/collection` contenant des `not_found` (FT-002 :
le `data` renvoyé est plus court que la liste d'identifiants — un appariement
positionnel est faux), et les fixtures de FT-020 (détection des jetons via
`all_parts` : les emblèmes, donjons et aides sont des `combo_piece`, seuls
les jetons stricts portent `component: token`).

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
| `parts_prosperous_innkeeper.json` | Prosperous Innkeeper — `all_parts` : jeton Treasure | normal |
| `parts_raise_the_alarm.json` | Raise the Alarm — `all_parts` : jeton Soldier | normal |
| `parts_elspeth_suns_champion.json` | Elspeth, Sun's Champion — `all_parts` : jeton Soldier + emblème (`combo_piece`) | normal |
| `parts_cloister_gargoyle.json` | Cloister Gargoyle — `all_parts` : trois donjons + version A- (Alchemy) en `combo_piece` | normal |
| `parts_frodo_saurons_bane.json` | Frodo, Sauron's Bane — `all_parts` : The Ring (`Emblem // Card`, double face) | normal |
| `parts_delver_of_secrets.json` | Delver of Secrets — `all_parts` : Innistrad Checklist (`Card`, à exclure) | transform |
| `collection_tokens.json` | 7 objets jeton (`/cards/collection` par `id`, enregistrés le 2026-09-09, `all_parts` retirés) : Treasure ×2 (même `oracle_id`), Soldier, emblème Elspeth, Dungeon of the Mad Mage, The Ring, Innistrad Checklist | token / emblem / normal / double_faced_token |
| `languages_moc_211.json` | Swords to Plowshares MOC 211 — `/cards/search?q=set:moc cn:211 lang:any&unique=prints&include_multilingual=true`, 2026-11-16 : 8 langues (en haute déf., de es fr it ja pt zhs `lowres`) | normal |
| `languages_pmid_122p.json` | Slaughter Specialist — `q=set:pmid cn:122p lang:any`, 2026-11-16 : **renvoie aussi PMID 122s** (`cn:` n'est pas exact), anglais seulement | normal |
| `printings_swords_fr.json` | Swords to Plowshares — `q=oracleid:… lang:fr&unique=prints&order=released&dir=desc`, 2026-11-16, réduit à 9 des 40 impressions (TRC 429, FRC 37, MSC 143, SOC 179, FIC 256 haute déf. ; LCC 137, CMM 841, MOC 211, DMR 31 `lowres`) | normal |

Aucun test ne doit appeler le réseau : ces fichiers sont la seule source.

Decklists réelles : `test/fixtures/decklists/archidekt.txt` — export Archidekt
de l'utilisateur (76 lignes, catégories `[…]`, numéros `CN2-107`), FT-026.
