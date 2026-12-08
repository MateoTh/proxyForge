# refs/socle-web — supports d'EN-005

`spike/` : bancs d'essai jetables du 2026-12-08, hors `lib/`, en `.dart.txt`
pour que `flutter analyze` les ignore (leurs imports visent `lib/`). Ils mesurent `flattenBytes` sur 20 PNG Scryfall.

- `web_bench.dart.txt` : dans le navigateur, via
  `flutter build web -t <copie dans lib/>`. Le copier dans `lib/` en `.dart` pour le relancer.
- `native_bench.dart.txt` : en Dart natif, avec `dart run` ou `dart compile exe`.

Les résultats sont recopiés dans la spec
(`specs/active/EN-005-socle-web.md` § Spike). Ce dossier est purgé à la
clôture P7.
