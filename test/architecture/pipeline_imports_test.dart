import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// EN-006 AC-2 et AC-3 : le pipeline ne connaît que l'interface `Game`. Ce
/// qui est propre à Scryfall et Gatherer vit sous `data/magic/`.
void main() {
  const pipeline = [
    'lib/features/forge/domain/forge_orchestrator.dart',
    'lib/features/forge/presentation/cubit/forge_cubit.dart',
    'lib/features/forge/presentation/cubit/forge_state.dart',
  ];
  final magicOnly = RegExp(
    r'''^\s*import\s+['"][^'"]*/(scryfall_|gatherer_|http_)[^'"]*['"]''',
    multiLine: true,
  );

  for (final path in pipeline) {
    test('EN-006 AC-2 $path imports nothing Scryfall or Gatherer', () {
      final source = File(path).readAsStringSync();
      final offenders = [
        for (final m in magicOnly.allMatches(source)) m.group(0)!.trim(),
      ];
      expect(offenders, isEmpty);
    });
  }

  test('EN-006 AC-3 no Scryfall or Gatherer file left in the domain', () {
    final offenders = Directory('lib/features/forge/domain')
        .listSync(recursive: true)
        .whereType<File>()
        .map((f) => f.path.split(Platform.pathSeparator).last)
        .where((n) => n.startsWith('scryfall_') || n.startsWith('gatherer_'))
        .toList();
    expect(offenders, isEmpty);
  });

  test('EN-006 AC-3 domain ports return no raw JSON maps', () {
    final rawMap = RegExp(r'Map<String, Object\?>');
    final offenders = Directory('lib/features/forge/domain/ports')
        .listSync()
        .whereType<File>()
        .where((f) => rawMap.hasMatch(f.readAsStringSync()))
        .map((f) => f.path)
        .toList();
    expect(offenders, isEmpty);
  });

  test('EN-006 AC-3 domain models do not parse Scryfall JSON', () {
    final scryfallJson = RegExp(r'fromScryfall|fromJson\(|\bdetect\(Map');
    final offenders = Directory('lib/features/forge/domain/models')
        .listSync()
        .whereType<File>()
        .where((f) => scryfallJson.hasMatch(f.readAsStringSync()))
        .map((f) => f.path)
        .toList();
    expect(offenders, isEmpty);
  });

  test('EN-006 AC-3 the domain never imports the data layer', () {
    final dataImport = RegExp(
      r'''^\s*import\s+['"]([^'"]*/)?data/''',
      multiLine: true,
    );
    final offenders = Directory('lib/features')
        .listSync(recursive: true)
        .whereType<File>()
        .where(
          (f) => f.path.contains(
            '${Platform.pathSeparator}domain${Platform.pathSeparator}',
          ),
        )
        .where((f) => f.path.endsWith('.dart'))
        .where((f) => dataImport.hasMatch(f.readAsStringSync()))
        .map((f) => f.path)
        .toList();
    expect(offenders, isEmpty);
  });
}
