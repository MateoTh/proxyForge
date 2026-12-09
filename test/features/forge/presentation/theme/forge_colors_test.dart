import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_colors.dart';

/// FT-091 AC-1 : tokens Forge (§ Couleurs de la spec), deux thèmes, tous les
/// champs. Les noms FT-038 sont gardés ; `onAccent`, `onError`, `paper`, `ink`
/// et `pln` s'ajoutent.
Map<String, Color> fieldsOf(ForgeColors c) => {
  'bg': c.bg,
  'sf': c.sf,
  'sf2': c.sf2,
  'hl': c.hl,
  'bd': c.bd,
  'fg1': c.fg1,
  'fg2': c.fg2,
  'fg3': c.fg3,
  'fg4': c.fg4,
  'pr': c.pr,
  'prt': c.prt,
  'prbg': c.prbg,
  'onAccent': c.onAccent,
  'ok': c.ok,
  'okbg': c.okbg,
  'wa': c.wa,
  'wabg': c.wabg,
  'er': c.er,
  'erbg': c.erbg,
  'onError': c.onError,
  'scrim': c.scrim,
  'tip': c.tip,
  'tipFg': c.tipFg,
  'shim': c.shim,
  'paper': c.paper,
  'ink': c.ink,
  'pln': c.pln,
};

const _dark = <String, int>{
  'bg': 0xFF0E0D0B,
  'sf': 0xFF191714,
  'sf2': 0xFF24211C,
  'hl': 0xFF302C26,
  'bd': 0xFF34302A,
  'fg1': 0xFFF3EEE4,
  'fg2': 0xFFF3EEE4,
  'fg3': 0xFFA89F90,
  'fg4': 0x99A89F90,
  'pr': 0xFFFF8C1A,
  'prt': 0xFFFF9A33,
  'prbg': 0xFF3A1E08,
  'onAccent': 0xFF140A02,
  'ok': 0xFF6FCF8E,
  'okbg': 0xFF14291C,
  'wa': 0xFFF5C451,
  'wabg': 0xFF2E2715,
  'er': 0xFFF2545B,
  'erbg': 0xFF2E1716,
  'onError': 0xFF0E0D0B,
  'scrim': 0x8C0E0D0B,
  'tip': 0xFFF3EEE4,
  'tipFg': 0xFF14110D,
  'shim': 0x24FFFFFF,
  'paper': 0xFFF2EDE4,
  'ink': 0xFF14110D,
  'pln': 0x2414110D,
};

const _light = <String, int>{
  'bg': 0xFFE9E3D8,
  'sf': 0xFFF6F2EA,
  'sf2': 0xFFDED6C8,
  'hl': 0xFFD5CCBC,
  'bd': 0xFFCDC3B3,
  'fg1': 0xFF14110D,
  'fg2': 0xFF14110D,
  'fg3': 0xFF5C5347,
  'fg4': 0x995C5347,
  'pr': 0xFFFF8C1A,
  'prt': 0xFFA8480A,
  'prbg': 0xFFFFE1C2,
  'onAccent': 0xFF140A02,
  // Bloc de tokens (AA), pas le CSS de la page (#2E7D4F, #9A6A00).
  'ok': 0xFF276D44,
  'okbg': 0xFFD9EBDF,
  'wa': 0xFF835900,
  'wabg': 0xFFFCEDCB,
  'er': 0xFFC0262D,
  'erbg': 0xFFF7E4E4,
  'onError': 0xFFFFFFFF,
  'scrim': 0x8C0E0D0B,
  'tip': 0xFF14110D,
  'tipFg': 0xFFF3EEE4,
  'shim': 0x8CFFFFFF,
  'paper': 0xFFF2EDE4,
  'ink': 0xFF14110D,
  'pln': 0x2414110D,
};

Map<String, Color> _expected(Map<String, int> m) =>
    m.map((k, v) => MapEntry(k, Color(v)));

void main() {
  test('AC-1 - thème sombre : toutes les valeurs Forge', () {
    expect(fieldsOf(ForgeColors.dark), _expected(_dark));
  });

  test('AC-1 - thème clair : toutes les valeurs Forge', () {
    expect(fieldsOf(ForgeColors.light), _expected(_light));
  });

  test('AC-1 - fg2 reste un alias de fg1 (dette)', () {
    expect(ForgeColors.dark.fg2, ForgeColors.dark.fg1);
    expect(ForgeColors.light.fg2, ForgeColors.light.fg1);
  });

  test('AC-1 - la planche est du papier dans les deux thèmes', () {
    for (final c in [ForgeColors.light, ForgeColors.dark]) {
      expect(c.paper, const Color(0xFFF2EDE4));
      expect(c.ink, const Color(0xFF14110D));
      expect(c.pln, const Color(0x2414110D));
    }
  });

  test('AC-1 - lerp couvre tous les champs, nouveaux compris', () {
    final a = ForgeColors.light, b = ForgeColors.dark;
    expect(fieldsOf(a.lerp(b, 0)), fieldsOf(a));
    expect(fieldsOf(a.lerp(b, 1)), fieldsOf(b));
    final mid = fieldsOf(a.lerp(b, 0.5));
    final fa = fieldsOf(a), fb = fieldsOf(b);
    for (final k in fa.keys) {
      expect(mid[k], Color.lerp(fa[k], fb[k], 0.5), reason: k);
    }
  });

  test('AC-1 - copyWith couvre tous les champs, nouveaux compris', () {
    const x = Color(0xFF123456);
    final base = ForgeColors.dark;
    expect(fieldsOf(base.copyWith()), fieldsOf(base));
    final changed = {
      'bg': base.copyWith(bg: x),
      'sf': base.copyWith(sf: x),
      'sf2': base.copyWith(sf2: x),
      'hl': base.copyWith(hl: x),
      'bd': base.copyWith(bd: x),
      'fg1': base.copyWith(fg1: x),
      'fg2': base.copyWith(fg2: x),
      'fg3': base.copyWith(fg3: x),
      'fg4': base.copyWith(fg4: x),
      'pr': base.copyWith(pr: x),
      'prt': base.copyWith(prt: x),
      'prbg': base.copyWith(prbg: x),
      'onAccent': base.copyWith(onAccent: x),
      'ok': base.copyWith(ok: x),
      'okbg': base.copyWith(okbg: x),
      'wa': base.copyWith(wa: x),
      'wabg': base.copyWith(wabg: x),
      'er': base.copyWith(er: x),
      'erbg': base.copyWith(erbg: x),
      'onError': base.copyWith(onError: x),
      'scrim': base.copyWith(scrim: x),
      'tip': base.copyWith(tip: x),
      'tipFg': base.copyWith(tipFg: x),
      'shim': base.copyWith(shim: x),
      'paper': base.copyWith(paper: x),
      'ink': base.copyWith(ink: x),
      'pln': base.copyWith(pln: x),
    };
    for (final MapEntry(key: k, value: c) in changed.entries) {
      final f = fieldsOf(c);
      expect(f[k], x, reason: k);
      for (final other in f.keys.where((o) => o != k)) {
        expect(f[other], fieldsOf(base)[other], reason: '$k touche $other');
      }
    }
  });
}
