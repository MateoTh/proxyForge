# Pré-cadrage Pokémon (futur FT-112) — 2026-12-10

Notes de cadrage qui ont orienté EN-006. Ce n'est pas encore une spec : la
spec FT-112 sera ouverte quand EN-006 sera clos (une seule spec active).

## Source : TCGdex (relevés du 2026-12-10)

- API : `https://api.tcgdex.net/v2/<langue>/…`, sans clé. Images :
  `https://assets.tcgdex.net/<langue>/<série>/<extension>/<numéro>/high.png`
  (ou `.webp`).
- **CORS ouvert** (`Access-Control-Allow-Origin: *`) sur l'API **et** sur les
  images : la version web fonctionnera, contrairement à Gatherer.
- **Multilingue, français compris.** La même carte est servie dans chaque
  langue par extension + numéro : `/v2/fr/sets/sv03/125` donne
  « Dracaufeu-ex », `/v2/en/sets/sv03/125` donne « Charizard ex ». Le
  japonais a ses propres extensions (`SV3-108`), donc une numérotation à part.
- **Code d'extension officiel → identifiant TCGdex :**
  `/v2/en/sets?abbreviation.official=OBF` renvoie `sv03`. La fiche
  d'extension donne `abbreviation.official` (OBF) et
  `abbreviation.localized` (FLO en français).
- **Images en 600 × 825 px**, soit environ 242 dpi à 63 mm : l'upscale de la
  carte entière (desktop) a du sens.
- **Images manquantes.** 22 des 113 « Dracaufeu » en français n'ont pas de
  champ `image`. Il faudra un repli vers l'anglais et le signaler.
- Recherche par nom : `?name=Dracaufeu` cherche par sous-chaîne (113
  résultats : EX, GX, VMAX…). Pour un nom exact, utiliser `name=eq:…`.
- Pas de limite de débit documentée : garder une cadence polie, comme
  `ScryfallThrottle`.
- Les réponses contiennent aussi les prix Cardmarket et TCGplayer. On ne
  s'en sert pas.

## Points de domaine à arbitrer dans FT-112

1. **Format de decklist.** L'export de Pokémon TCG Live (PTCGL) ressemble à
   ceci :
   ```
   Pokémon: 12
   4 Charizard ex OBF 125
   Trainer: 36
   4 Arven SVI 166
   Energy: 12
   8 Basic Fire Energy SVE 2
   Total Cards: 60
   ```
   Les en-têtes de section sont `Pokémon:`, `Trainer:` et `Energy:`. Le code
   d'extension n'est pas entre parenthèses. Il faudra de **vrais exports**
   fournis par Matéo comme fixtures : énergies de base, promos (`PR-SV`),
   anciens formats.
2. **Règle des artworks alternatifs : piège propre à Pokémon.** Deux cartes
   de même nom ne sont pas forcément la même carte :
   - `sv03-125` « Charizard ex » : Burning Darkness, talent Infernal Reign ;
   - `sv03.5-006` « Charizard ex » : Brave Wing et Explosive Vortex, une
     autre carte ;
   - `sv04.5-054` « Charizard ex » : même texte que sv03-125, donc une vraie
     réimpression.

   **Proposition :** `groupId` = nom + PV + attaques + talents (normalisés).
   C'est le rôle que joue l'oracle_id sur Magic.
3. **Langues.** La liste exacte des langues TCGdex reste à relever. On
   applique la langue préférée et `[fr]` par ligne comme sur Magic, avec un
   repli vers l'anglais quand l'image manque.
4. **Pas de jetons ni de doubles faces** (les cartes LÉGENDE en deux moitiés
   sont hors scope) : `Game.tokens` est nul.
5. **Fond perdu.** TCGdex ne donne pas la couleur de bordure : bordure
   argentée depuis Écarlate et Violet, jaune avant, et les full arts. On
   échantillonne le bord de l'image, une stratégie fournie par le jeu.
6. **Upscale.** On upscale la carte entière : `Game.illustration` est nul.
7. **Réseau.** `AGENTS.md` demande l'accord de Matéo avant d'appeler un
   service autre que Scryfall. Ici, il s'agit de `api.tcgdex.net` et
   `assets.tcgdex.net`.
8. **Sélecteur à l'accueil.** Il faut une maquette (Claude Design, sur le
   prompt de `refs/proxyforge/PROMPT-CLAUDE-DESIGN.md`), figée dans la spec
   FT-112 avec son contrat UI. Il faut aussi la copy par jeu : placeholder
   de la zone de dépôt, nom de la source dans les erreurs, libellés de
   sections.
9. **Impression thermique** (`token_print`) : masquée quand le jeu n'est pas
   Magic.
