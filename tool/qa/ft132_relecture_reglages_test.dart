// FT-132 QA (AC-2, AC-3) : relit un vrai settings.json (lecture seule) avec
// le codec de la branche ; toute valeur d'avant FT-132 est retrouvée, les
// clés nouvelles prennent leurs défauts, et réécrire puis relire ne change
// rien.
//
//   FT132_SETTINGS=/chemin/settings.json \
//     flutter test tool/qa/ft132_relecture_reglages_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/settings_codec.dart';

void main() {
  final path = Platform.environment['FT132_SETTINGS'];

  test('real settings file read without loss', () {
    if (path == null) {
      markTestSkipped('FT132_SETTINGS absent');
      return;
    }
    final raw =
        jsonDecode(File(path).readAsStringSync()) as Map<String, Object?>;
    const initial = ForgeSettings(outputDir: '/initial', model: 'm');
    final s = SettingsCodec.decode(raw, initial: initial)!;
    final print = raw['print']! as Map<String, Object?>;
    final p = s.print;

    // Valeurs d'avant FT-132 retrouvées.
    expect(p.paper.name, print['paper']);
    expect(p.bleed.name, print['bleed']);
    expect(p.duplex.name, print['duplex']);
    expect(p.cutMarks.name, print['cutMarks']);
    expect(p.cutLayout.name, print['cutLayout']);
    expect(
      p.cardMarks.name,
      print['cutMarks'] == 'none' ? 'none' : print['cardMarks'],
      reason: 'E2',
    );
    expect(p.backImagePath, print['backImagePath']);
    expect(p.backPreset?.name, print['backPreset']);
    expect(p.colorPreset.name, print['colorPreset']);
    expect(p.customMidtones, print['customMidtones']);
    expect(p.customVibrance, print['customVibrance']);
    expect(s.outputDir, raw['outputDir']);
    expect(s.scale.name, raw['scale']);
    expect(s.model, raw['model']);
    expect(s.skipUpscale, raw['skipUpscale']);
    expect(s.illustrationUpscale, raw['illustrationUpscale']);
    expect(s.preferredLanguage.code, raw['preferredLanguage']);

    // Clés nouvelles : défauts (Q2.1 : 1,5 mm pour des arrondis enregistrés).
    if (!print.containsKey('cardMarkLength')) {
      expect(p.cardMarkLength, print['cardMarks'] == 'rounded' ? 1.5 : 2.5);
      expect(p.cardMarkWidth, 0.1);
      expect(p.cardMarkPlacement.name, 'outside');
      expect(p.cardMarkColor.name, 'black');
      expect(p.twoSided.name, 'both');
    }

    // Réécrire puis relire : identique, version 1.
    final encoded = SettingsCodec.encode(s);
    expect(encoded['version'], 1);
    expect(SettingsCodec.decode(encoded, initial: initial), s);
    // ignore: avoid_print
    print_(
      'relu : ${jsonEncode((encoded['print']! as Map)..remove('backImagePath'))}',
    );
  });
}

// ignore: avoid_print
void print_(Object o) => print(o);
