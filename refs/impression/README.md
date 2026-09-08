# refs/impression — maquette canonique « Réglages d'impression » (FT-012)

Export Claude Design du 2026-09-08 16:33 (`~/Downloads/proxyforge - Réglages
d'impression.html`, bundle auto-extractible : manifest gzip + template), même
projet que `refs/forge-ui/` et `refs/apercu/` (tokens partagés). Lien de
partage : https://claude.ai/design/p/f5e85fb4-4530-4274-aeca-5f1bd89216ea?file=proxyforge-impression.dc.html

| Fichier | Rôle |
|---------|------|
| `maquette/proxyforge-impression.dc.html` | **Référence design canonique** de FT-012 : artboards A1/A2 (Réglages), B (En cours, étape 5), C1/C2/C3 (Terminé), D (composants), clair / sombre |
| `maquette/62a13d26-….js` | runtime du canvas Claude Design (`x-dc`) |
| `maquette/514b517f-….js`, `33da3229-….js` | React / ReactDOM vendorisés |
| `maquette/*.woff2` | Inter / JetBrains Mono du prototype |

Servir : `python3 -m http.server --directory refs/impression/maquette` puis
ouvrir `proxyforge-impression.dc.html`. Le prompt d'origine :
`refs/proxyforge/PROMPT-CLAUDE-DESIGN-impression.md`. Le source HTML fait foi
(tokens, dimensions, copy), pas un rendu.

Écarts maquette ↔ prompt relevés à l'import (arbitrés dans la spec FT-012) :
Sortie et Impression sont en **tête** du panneau (le prompt les mettait à la
place de la note « Fond perdu ») ; le troisième segment de Recto-verso est
libellé **« court »** ; aide « Sans recto-verso, aucun verso n'est imprimé. »
quand Recto-verso = Désactivé ; le résumé de run gagne « · ZIP + PDF » /
« · ZIP » / « · PDF » ; la bannière à deux fichiers montre le **dossier** de
sortie, les variantes à un fichier montrent le chemin du fichier.
