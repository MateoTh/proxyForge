---
type: quality
area: quality
tags: [conventions]
---

# Conventions qualité — proxyforge

## Organisation

- Feature-first sous `lib/features/`
- Nested `AGENTS.md` dans les zones sensibles
- Specs : **une** dans `specs/active/` (chantier), le reste dans `specs/done/`

## Artefacts par action

| Action | Artefacts |
|--------|-----------|
| Nouvel écran / flux UI | Spec + maquette figée + cadrage Gherkin + tests 1:1 + code |
| Étape de pipeline pure (parser, faces, nommage) | Spec + BDD/unitaires domaine (UI `N/A`) |
| Adaptateur I/O (Scryfall, cache, Upscayl, ZIP) | Spec + tests avec fixtures / mocks, port du domaine cité |
| Écart avec `proxyforge.py` | Consigné dans la spec (journal de pivot) + test qui fixe le nouveau comportement |
| Doc / socle | Enabler + `[DOC]` / `[SPEC]` |

## Style

- `dart format`, `flutter analyze` propres
- Pas de `print()`
- Commits typés (voir `commit-conventions.mdc`)
