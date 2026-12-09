import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

/// FT-091 AC-9 : tout caractère non ASCII de la copy existe dans la police
/// qui l'affiche. Sur le web, un glyphe absent ferait télécharger une police
/// Noto depuis fonts.gstatic.com (règle « Scryfall seul »).

/// Points de code couverts par la table `cmap` d'une police TrueType
/// (sous-tables Unicode de format 4 et 12).
Set<int> cmapOf(String path) {
  final b = ByteData.sublistView(File(path).readAsBytesSync());
  final numTables = b.getUint16(4);
  int? cmap;
  for (var i = 0; i < numTables; i++) {
    final rec = 12 + i * 16;
    final tag = String.fromCharCodes([
      for (var k = 0; k < 4; k++) b.getUint8(rec + k),
    ]);
    if (tag == 'cmap') cmap = b.getUint32(rec + 8);
  }
  if (cmap == null) throw StateError('$path : pas de table cmap');
  final out = <int>{};
  final n = b.getUint16(cmap + 2);
  for (var i = 0; i < n; i++) {
    final rec = cmap + 4 + i * 8;
    final platform = b.getUint16(rec);
    final encoding = b.getUint16(rec + 2);
    final unicode =
        platform == 0 || (platform == 3 && (encoding == 1 || encoding == 10));
    if (!unicode) continue;
    final sub = cmap + b.getUint32(rec + 4);
    final format = b.getUint16(sub);
    if (format == 4) {
      final segX2 = b.getUint16(sub + 6);
      final ends = sub + 14;
      final starts = ends + segX2 + 2;
      final deltas = starts + segX2;
      final offsets = deltas + segX2;
      for (var s = 0; s < segX2 ~/ 2; s++) {
        final end = b.getUint16(ends + s * 2);
        final start = b.getUint16(starts + s * 2);
        final delta = b.getInt16(deltas + s * 2);
        final rangeOffset = b.getUint16(offsets + s * 2);
        for (var cp = start; cp <= end && cp != 0xFFFF; cp++) {
          int glyph;
          if (rangeOffset == 0) {
            glyph = (cp + delta) & 0xFFFF;
          } else {
            final at = offsets + s * 2 + rangeOffset + (cp - start) * 2;
            glyph = b.getUint16(at);
            if (glyph != 0) glyph = (glyph + delta) & 0xFFFF;
          }
          if (glyph != 0) out.add(cp);
        }
      }
    } else if (format == 12) {
      final groups = b.getUint32(sub + 12);
      for (var g = 0; g < groups; g++) {
        final rec12 = sub + 16 + g * 12;
        final start = b.getUint32(rec12);
        final end = b.getUint32(rec12 + 4);
        final glyph = b.getUint32(rec12 + 8);
        for (var cp = start; cp <= end; cp++) {
          if (glyph + (cp - start) != 0) out.add(cp);
        }
      }
    }
  }
  return out;
}

/// Contenu des chaînes littérales d'un source Dart (simples, doubles,
/// triples, brutes), échappements `\uXXXX` et `\u{…}` décodés, chaînes
/// imbriquées dans les interpolations `${…}` comprises. Les commentaires
/// sont ignorés.
List<String> stringLiterals(String s) {
  final out = <String>[];
  _scanCode(s, 0, out, stopAtBrace: false);
  return out;
}

/// Parcourt du code depuis [i] ; avec [stopAtBrace], s'arrête après
/// l'accolade fermante d'une interpolation et renvoie l'indice suivant.
int _scanCode(String s, int i, List<String> out, {required bool stopAtBrace}) {
  var depth = 0;
  while (i < s.length) {
    final ch = s[i];
    final next = i + 1 < s.length ? s[i + 1] : '';
    if (ch == '/' && next == '/') {
      while (i < s.length && s[i] != '\n') {
        i++;
      }
      continue;
    }
    if (ch == '/' && next == '*') {
      final end = s.indexOf('*/', i + 2);
      i = end < 0 ? s.length : end + 2;
      continue;
    }
    if (ch == "'" || ch == '"') {
      i = _scanString(s, i, out);
      continue;
    }
    if (stopAtBrace) {
      if (ch == '{') depth++;
      if (ch == '}') {
        if (depth == 0) return i + 1;
        depth--;
      }
    }
    i++;
  }
  return i;
}

int _scanString(String s, int i, List<String> out) {
  final ch = s[i];
  final raw = i > 0 && s[i - 1] == 'r';
  final quote = s.startsWith(ch * 3, i) ? ch * 3 : ch;
  i += quote.length;
  final buf = StringBuffer();
  while (i < s.length && !s.startsWith(quote, i)) {
    if (!raw && s[i] == r'\' && i + 1 < s.length) {
      final e = s[i + 1];
      if (e == 'u') {
        if (i + 2 < s.length && s[i + 2] == '{') {
          final close = s.indexOf('}', i + 3);
          buf.writeCharCode(int.parse(s.substring(i + 3, close), radix: 16));
          i = close + 1;
        } else {
          buf.writeCharCode(int.parse(s.substring(i + 2, i + 6), radix: 16));
          i += 6;
        }
        continue;
      }
      buf.write(e);
      i += 2;
      continue;
    }
    if (!raw && s[i] == r'$' && i + 1 < s.length && s[i + 1] == '{') {
      i = _scanCode(s, i + 2, out, stopAtBrace: true);
      continue;
    }
    buf.write(s[i]);
    i++;
  }
  out.add(buf.toString());
  return i + quote.length;
}

/// Arguments (parenthèses équilibrées) de chaque appel `name(` de [src].
Iterable<String> callArgs(String src, RegExp name) sync* {
  for (final m in name.allMatches(src)) {
    var depth = 0;
    final start = m.end - 1;
    for (var i = start; i < src.length; i++) {
      if (src[i] == '(') depth++;
      if (src[i] == ')') {
        depth--;
        if (depth == 0) {
          yield src.substring(start + 1, i);
          break;
        }
      }
    }
  }
}

Set<int> _nonAscii(Iterable<String> strings) => {
  for (final s in strings)
    for (final r in s.runes)
      if (r > 0x7E) r,
};

String _show(Iterable<int> cps) => cps
    .map(
      (c) =>
          '${String.fromCharCode(c)} (U+${c.toRadixString(16).toUpperCase().padLeft(4, '0')})',
    )
    .join(', ');

void main() {
  final sources = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .toList();

  /// Les caractères de la copy relevés par la spec (§ Polices), sauf `ᵉ`,
  /// absent d'Archivo et remplacé dans la copy (« 2e face », journal P5).
  final specChars = '→←↑↓≈−×·…«»’éèêàçùôîïÉ'.runes.toSet();

  test('le lecteur cmap reconnaît l\'ASCII de base', () {
    final cmap = cmapOf('assets/fonts/Archivo-Variable.ttf');
    for (final c in 'Aaz09 ,.'.runes) {
      expect(cmap, contains(c));
    }
  });

  test('stringLiterals suit les interpolations imbriquées', () {
    expect(stringLiterals("a('\${b ? 'x' : \"y\"} z') // 'ᵉ'"), [
      'x',
      'y',
      ' z',
    ]);
  });

  test('stringLiterals décode les chaînes et ignore les commentaires', () {
    expect(stringLiterals("// 'non'\na('é', \"\\u2019\", r'''x→''')"), [
      'é',
      '’',
      'x→',
    ]);
  });

  test(
    'AC-9 - Archivo couvre les caractères non ASCII des chaînes de lib/',
    () {
      final cmap = cmapOf('assets/fonts/Archivo-Variable.ttf');
      final used = _nonAscii([
        for (final f in sources) ...stringLiterals(f.readAsStringSync()),
      ])..addAll(specChars);
      final missing = used.where((c) => !cmap.contains(c)).toList()..sort();
      expect(
        missing,
        isEmpty,
        reason: 'absents d\'Archivo : ${_show(missing)}',
      );
    },
  );

  test('AC-9 - Martian Mono couvre les chaînes affichées en mono', () {
    final cmap = cmapOf('assets/fonts/MartianMono-Variable.ttf');
    // Chaînes littérales des Text / TextSpan / SelectableText dont le style
    // est `ForgeText.mono(…)`. Heuristique : une valeur calculée ailleurs
    // n'est vue que par le test Archivo ci-dessus.
    final mono = <String>[];
    final calls = RegExp(r'\b(Text|TextSpan|SelectableText|Text\.rich)\(');
    for (final f in sources) {
      final src = f.readAsStringSync();
      for (final args in callArgs(src, calls)) {
        if (args.contains('ForgeText.mono(')) mono.addAll(stringLiterals(args));
      }
    }
    final used = _nonAscii(mono);
    final missing = used.where((c) => !cmap.contains(c)).toList()..sort();
    expect(
      missing,
      isEmpty,
      reason: 'absents de Martian Mono : ${_show(missing)}',
    );
  });
}
