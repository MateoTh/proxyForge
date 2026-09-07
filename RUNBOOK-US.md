# RUNBOOK — Réaliser un chantier proxyforge (pipeline SDD)

Invocation typique : « Réalise FT-xxx » / « Ouvre le chantier … ».

Chaque phase = préconditions → actions → autocontrôle → **commit typé**.

| Phase | Fait quoi | Commit | À lire AVANT |
|-------|-----------|--------|--------------|
| P0 Preflight | Branche `ft/<slug>` ou `en/<slug>`, dossier `refs/<slug>/` si supports | `[DOC]` | [AGENTS.md](AGENTS.md) |
| P1 Cadrage | Variantes de domaine, précédents (dont `proxyforge.py`), design canonique (si UI) | — | [domain-variants](.cursor/rules/domain-variants.mdc), [precedent-first](.cursor/rules/precedent-first.mdc), [design-freeze](.cursor/rules/design-freeze.mdc) |
| P2 Spec figée | Spec depuis template, sections complètes, relecture adversariale | `[SPEC]` | [spec-protocol](.cursor/rules/spec-protocol.mdc), templates `specs/_templates/` |
| P3 BDD rouge | Tests `flutter_test` / `bloc_test` 1:1 sur le cadrage spec, **rouges** | `[TEST]` | [agents/testing/bdd-gherkin.md](agents/testing/bdd-gherkin.md) |
| P4 TDD rouge | Tests Cubit / domaine encore non couverts par P3 | `[TEST]` | [test/AGENTS.md](test/AGENTS.md), [flutter-tests](.cursor/rules/flutter-tests.mdc) |
| P5 Implémentation | Verdir sans affaiblir ; format + analyze | `[NEW]` / `[FIX]` | AGENTS.md de la zone, [flutter-architecture](.cursor/rules/flutter-architecture.mdc) |
| P6 QA | Suite collée (`flutter analyze`, `flutter test`), verdict dans la spec | `[QA]` | [qa-gate](.cursor/rules/qa-gate.mdc) |
| P7 Clôture | `active` → `done` ; purger refs non canoniques (garder les maquettes citées et `refs/proxyforge/`) | `[DOC]` | — |

Règles transverses :

- **STOP** → `refs/<slug>/BLOCKED.md` + commit `[DOC]` + fin de session. Pas d'improvisation.
- **Terminé** = verdict GO tracé dans la spec. Sinon : « en attente de QA ».
- **Niveau 0/1** (docs, typo, bootstrap) → pipeline allégé **annoncé** dans le commit.
- Pas de push sans autorisation humaine explicite.
- Les tests domaine ne touchent **ni réseau ni GPU** : fixtures JSON Scryfall
  sous `test/fixtures/`, `Process` et `http.Client` injectés et mockés.
