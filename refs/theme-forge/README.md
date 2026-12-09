# refs/theme-forge — identité « Forge » : logo, briefs, preuves

La maquette de la charte n'est plus ici : elle est dans
[`refs/maquette/`](../maquette/README.md), page 1
(`forge-1-charte.dc.html`), qui fait foi pour les règles, les couleurs, la
typographie, les composants et le bloc de tokens.

Ce dossier garde ce qui n'est pas une page de maquette.

| Fichier | Rôle |
|---------|------|
| `logo/geometrie-logo.txt` | **Géométrie normative** du logo : repère, petites tailles calées au pixel, tuile et échelle par plateforme |
| `logo/icons/` | SVG et PNG livrés à part par Claude Design, **référence visuelle** de FT-093 (les icônes de l'app sont régénérées par `tool/gen_icon.swift`, pas copiées : l'iOS 1024 exporté a un canal alpha) |
| `prompts/` | briefs des quatre passes du design system et de la passe logo |
| `qa/` | captures de preuve de FT-091 et FT-093 |

Historique : quatre passes Claude Design (« Classeur » écartée, **Forge
retenue**, Quadri abandonnée, puis lisibilité et finitions), une passe logo
(variante A : neuf carrés, centre orange). Les pages de ces passes sont dans
l'historique git, au commit `219fc39`.
