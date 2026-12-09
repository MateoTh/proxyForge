# Guide des tests — proxyforge

## Philosophie high-value

- **Tester** : parsing (formats, ★ †, `x` optionnel, commentaires, lignes
  rejetées), extraction des faces par `layout`, fusion des quantités par clé,
  découpage en lots de 75, réalignement `not_found`, cache hit/miss,
  détection Upscayl par OS, échec Upscayl en douceur, orchestration Cubit,
  copy / gabarit maquette (design freeze)
- **Éviter** : passe-plats, getters, mocks de mocks sans valeur

## Correspondance lib ↔ test

Tout fichier `lib/` de production modifié dans un chantier a son miroir `test/`
(ou exception / dette explicite dans la spec).

## Outils

| Outil | Usage |
|-------|--------|
| `bloc_test` | Cubit |
| `mocktail` | Mocks + `verify` (`http.Client`, lanceur de process, système de fichiers) |
| `flutter_test` | Domaine, widgets, smoke |
| `test/fixtures/scryfall/*.json` | Réponses Scryfall enregistrées (cartes normal, transform, modal_dfc, split, adventure, flip, meld, `not_found`) |
| Gherkin dans la spec | Cadrage Given/When/Then — pas de `*.feature` exécutable |

## Interdits

- ❌ appel réseau réel (Scryfall) dans un test
- ❌ lancement réel d'`upscayl-bin`
- ❌ `DateTime.now()` / `Future.delayed` non contrôlés — horloge injectable / `fakeAsync`
- ❌ harnais qui rejoue la règle métier à la place du domaine

## Socle

Miroir `test/features/forge/{domain,data,presentation}/` + `test/app/`.
Le nombre de tests n'est **pas** un invariant : coller le compte du dernier
`flutter test` dans la spec QA du chantier, pas ici.
