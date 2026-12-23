# AGENTS.md — proxyforge

Guide pour les agents IA travaillant sur **proxyforge** : application desktop
Flutter (macOS + Windows) qui transforme une decklist Magic en images
upscalées (moteur `upscayl-bin` embarqué, seule source, FT-034), livrées
en PDF imprimable mis en page par l'app (seule sortie depuis FT-095), avec un écran Aperçu pour choisir les artworks et les jetons
(détectés, appariés recto-verso, section `// Jetons` de la decklist). Portage
(étendu) de `refs/proxyforge/proxyforge.py`. Depuis EN-001 (branche
`ft/mobile`), la **même base de code** cible aussi **iOS et Android** :
même domaine, même pipeline, **sans upscale**, PDF seul, maquette
`refs/maquette/` page 6 (voir `agents/architecture/overview.md` § Mobile).

- **Stack** : Flutter, Dart, `flutter_bloc` / Cubit, Equatable
- **Architecture** : Clean Architecture légère + Feature-First
- **Méthode** : SDD / BDD / TDD (pipeline allégé, sans ADO / API / PR)

## STOP conditions — avant toute modification

1. **Pas de spec active ?** Chantier multi-fichiers / avec ACs → créer une spec
   depuis `specs/_templates/` vers `specs/active/`. Sinon : **STOP**.
2. **UI / écran ?** Une maquette doit être figée dans la spec
   (`Référence design canonique` + `Contrat UI`). Sinon : **STOP**
   (voir `.cursor/rules/design-freeze.mdc`). Le domaine pur (parsing,
   extraction des faces, nommage, orchestration) n'est **pas** bloqué.
3. **BDD avant code.** Pas de logique métier / UI produit dans `lib/` tant que
   les scénarios de cadrage (spec) et les tests 1:1 ne sont pas écrits **et
   rouges** (sauf chantier niveau 0/1 annoncé, ex. bootstrap docs).
4. **Variantes de domaine.** Enums / unions influençant le comportement
   (layouts Scryfall, OS cible, états d'étape, formats de ligne) : arbitrées
   ou exclues explicitement dans la spec.
5. **Fidélité au script de référence.** Tout écart de comportement avec
   `proxyforge.py` (y compris une correction de bug) est consigné dans la spec
   (§ Journal de pivot ou § Contexte), jamais silencieux.
6. **Décisions figées du brief** (`refs/proxyforge/PORTAGE.md` § « Décisions
   déjà prises ») : pas de sidecar Python, pas de Chromium embarqué. Le moteur
   `upscayl-bin` (AGPL, helper en sous-processus) est embarqué et **seule
   source** (FT-034 — le binaire MIT de 2022 corrompait les images) ; la
   détection d'Upscayl (l'application) reste **supprimée** (FT-033). Ne pas
   les rouvrir.

## Suivi — coffre Obsidian (hors dépôt)

Le suivi des sujets (décisions, attentes, prochaines actions) vit dans le
coffre `~/Documents/second-cerveau-proxyforge/`, jamais commité.

- **Au début** : lire `Reprise.md` du coffre, puis la fiche du sujet dans
  `sujets/` s'il y en a une.
- **À la fin** d'un travail qui change l'état d'un sujet (décision, spec
  close, fusion, push, version publiée, essai fait, blocage) : mettre à jour
  la fiche, sa carte dans `Tableau.md`, sa ligne dans `README.md` et la
  section « En cours » de `Reprise.md`.
- Retouches ciblées seulement, rien d'inventé (« inconnu »), pas de nouvelle
  fiche sans accord (carte en « À trier »), `clos` sur décision de Matéo.
- Coffre absent sur la machine : continuer sans, et le signaler.

## Commandes rapides

```bash
flutter pub get
flutter analyze
dart format .
flutter test
flutter run -d macos
```

## Cadre SDD

Séquence : [RUNBOOK-US.md](RUNBOOK-US.md)

| Dossier | Rôle |
|---------|------|
| `specs/active/` | **Une** spec exécutable du chantier en cours (vide = pas de chantier) |
| `specs/done/` | Specs clôturées (P7) |
| `specs/blocked/` | Specs reportées (`status: blocked`), ni en cours ni finies ; la raison est dans `refs/<slug>/BLOCKED*.md` |
| `specs/_templates/` | Templates feature / enabler |
| `refs/proxyforge/` | Référence permanente : script Python, brief, decklist de test, prompt design |
| `refs/maquette/` | **La** maquette du projet (charte Forge, huit pages, tous les écrans) ; elle remplace les anciennes pages par chantier |
| `refs/<slug>/` | Supports de chantier hors maquette (briefs, protocoles, preuves de QA) |
| `plans/<slug>/` | Plans d'exécution (**gitignored**) |
| `.cursor/rules/` | Règles agent toujours applicables / scopées |
| `agents/` | Docs durables (archi, tests, qualité) |

## Rôles (chantier niveau 2+)

Ordre : cadrage → spec APPROVED → tests cadrage **rouges** → unitaires
rouges → code → QA GO. Une seule spec dans `active/` à la fois.

L'agent d'implémentation ne s'auto-attribue pas un verdict QA définitif :
les preuves (`flutter analyze`, `flutter test`) doivent être collées, pas estimées.

## Navigation

| Besoin | Entrée |
|--------|--------|
| Architecture | [agents/architecture/overview.md](agents/architecture/overview.md) |
| Tests / BDD | [agents/testing/bdd-gherkin.md](agents/testing/bdd-gherkin.md), [test/AGENTS.md](test/AGENTS.md) |
| Qualité | [agents/quality/conventions.md](agents/quality/conventions.md) |
| Référence métier | [refs/proxyforge/PORTAGE.md](refs/proxyforge/PORTAGE.md), [refs/proxyforge/proxyforge.py](refs/proxyforge/proxyforge.py) |

## Limites

Demander avant :

- ajouter une dépendance hors de celles arbitrées dans `EN-000` (`crypto` accordé le 2026-12-22 pour FT-135)
- embarquer un binaire tiers autre que le moteur d'upscale MIT de FT-031 (Upscayl lui-même, Chromium, Python) — **interdit** par le brief
- implémenter un écran sans maquette dans la spec
- appeler un service réseau autre que Scryfall (`api.scryfall.com`, `cards.scryfall.io`)
  — exceptions déjà accordées : Gatherer (FT-082), TCGdex (FT-112), et
  `api.github.com` `releases/latest` pour la recherche de mise à jour
  Windows (FT-115), et le téléchargement de l'installeur Windows sur clic
  depuis `github.com` et ses hôtes de fichiers (FT-135, accordé le
  2026-12-22),
  Gatherer (FT-082) et TCGdex (`api.tcgdex.net`, `assets.tcgdex.net`, accordé
  le 2026-12-10 pour Pokémon, FT-112)
  — Lorcana (FT-116, accordé le 2026-12-10) : `lorcanajson.org` et
  `api.lorcana.ravensburger.com` sur desktop et mobile ; `dreamborn.ink` et
  `cdn.dreamborn.ink` sur le web
  — Riftbound (FT-119, accordé le 2026-12-10) : `cmsassets.rgpub.io` sur
  desktop et mobile, `static.dotgg.gg` sur le web ; `playriftbound.com` et
  `api.dotgg.gg` pour le seul script `tool/riftbound/gen_catalog.dart`
  — Yu-Gi-Oh! (FT-118, accordé le 2026-12-10) : `db.ygoprodeck.com` et
  `images.ygoprodeck.com` sur desktop et mobile (chaque image demandée une
  seule fois, règle de YGOPRODeck) ; `yugipedia.com` et `img.yugipedia.com`
  sur le web
  — MPC Autofill (FT-138, accordé par Matéo le 2026-12-22, Magic seul, desktop
  et téléphone, jamais le web) : `mpcfill.com` pour le catalogue ;
  `drive.google.com`, `drive.usercontent.google.com` et
  `lh3.googleusercontent.com` pour ses images. Une recherche par ouverture de
  section, une requête à la fois, arrêt au premier refus ; les tests ne les
  appellent jamais
- pousser vers un remote
