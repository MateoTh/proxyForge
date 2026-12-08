# refs/socle-web — supports d'EN-005

`spike/` : bancs d'essai jetables du 2026-12-08, hors `lib/` (non compilés
avec l'app). Ils mesurent `flattenBytes` sur 20 PNG Scryfall.

- `web_bench.dart` : dans le navigateur, via
  `flutter build web -t <copie dans lib/>`. Copier le fichier dans `lib/`
  pour le relancer, puisque ses imports sont relatifs à `lib/`.
- `native_bench.dart` : en Dart natif, avec `dart run` ou `dart compile exe`.

Les résultats sont recopiés dans la spec
(`specs/active/EN-005-socle-web.md` § Spike). Ce dossier est purgé à la
clôture P7.
