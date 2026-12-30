import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// FT-091 : garde-fous sur les sources (modèle `domain_purity_test`).
/// Les listes autorisées A, B et C sont celles du § Contrat UI de la spec,
/// figées en P2 ; toute modification passe par le journal de pivot.

const _theme = 'lib/features/forge/presentation/theme/';

/// Liste A : références directes à `.pr`, `.prt`, `.prbg` hors `theme/`.
const _listA = {
  'lib/features/forge/presentation/widgets/forge_buttons.dart',
  'lib/features/forge/presentation/mobile/widgets/mobile_buttons.dart',
  'lib/features/forge/presentation/widgets/card_tile.dart',
  'lib/features/forge/presentation/mobile/widgets/mobile_card_tile.dart',
  'lib/features/forge/presentation/widgets/brand.dart',
  // FT-096 : l'étape en cours (`prt`), le contour de l'image en cours de
  // téléchargement (`pr`).
  'lib/features/forge/presentation/widgets/running_view.dart',
  // FT-099 : le filet du jeton ouvert (`pr`), comme la tuile de carte.
  'lib/features/forge/presentation/widgets/token_section.dart',
  // FT-105 : la signature d'accueil du web (charte page 1) — la fin du
  // titre (`prt`) et les traits en diagonale (`pr` / `prt`).
  'lib/features/forge/presentation/web/web_home_view.dart',
  'lib/features/forge/presentation/web/web_strokes.dart',
  'lib/features/forge/presentation/mobile/screens/mobile_home_screen.dart',
  // FT-114 : la fin du titre (`prt`) et la pastille de chaque jeu (son `pr`).
  'lib/features/forge/presentation/widgets/game_title.dart',
  // FT-122 (maquette refs/choix-des-arts, K) : le contour de l'exemplaire
  // ouvert et de « Appliquer aux N » (`pr`), le bouton « Aux N » (`pr`).
  'lib/features/forge/presentation/widgets/card_fan.dart',
  'lib/features/forge/presentation/widgets/printing_tile.dart',
  // FT-126 (maquette refs/choix-des-arts, JB) : la vignette de l'exemplaire
  // ouvert, cernée de l'accent, dans la rangée des exemplaires.
  'lib/features/forge/presentation/mobile/widgets/printings_sheet.dart',
  // FT-128 (MA8, maquette refs/micro-animations) : le filet de décompte du
  // bandeau « Annuler » (`pr`).
  'lib/features/forge/presentation/widgets/undo_banner.dart',
  // FT-137 (maquette refs/editeur-dispositions, ED7) : la zone de pose d'une
  // copie de Silhouette, en pointillés orange (`pr`).
  'lib/features/forge/presentation/widgets/layouts/layout_sheet.dart',
  // FT-135 (contrat UI, pas de maquette sur décision de Matéo) : la barre de
  // téléchargement du bandeau de mise à jour (`pr`), comme celle de l'import
  // d'un deck (FT-121).
  'lib/features/update/presentation/update_banner.dart',
  // FT-140 (maquette refs/recherche-carte, RC4) : le filet de la ligne de la
  // carte ajoutée (`pr`).
  'lib/features/forge/presentation/web/web_decklist_field.dart',
};

/// Liste B : couleurs littérales autorisées (supports physiques, voile noir
/// posé sur une image), chacune justifiée en commentaire (« FT-091 »).
const _listB = {
  'lib/features/token_print/presentation/mobile/widgets/ticket_paper.dart',
  'lib/features/token_print/presentation/mobile/widgets/ticket_preview_sheet.dart',
  'lib/features/forge/presentation/widgets/card_zoom_view.dart',
  'lib/features/forge/presentation/widgets/zoom_button.dart',
  // FT-092 : la barre CMJN de la planche, des encres d'imprimeur.
  'lib/features/forge/presentation/widgets/sheet_view.dart',
  // FT-137 (maquette refs/editeur-dispositions, ED3) : la feuille de
  // l'éditeur, carte et fond perdu en tons de papier.
  'lib/features/forge/presentation/widgets/layouts/layout_sheet.dart',
  // FT-140 (maquette refs/recherche-carte) : la carte neutre des résultats,
  // en tons de carte imprimée.
  'lib/features/forge/presentation/widgets/card_search_list.dart',
};

/// Liste C : `BoxShape.circle`, points d'état de 12 px ou moins.
const _listC = {
  'lib/features/forge/presentation/widgets/forge_segmented.dart',
  'lib/features/forge/presentation/widgets/card_tile.dart',
  'lib/features/token_print/presentation/mobile/screens/mobile_welcome_screen.dart',
  'lib/features/token_print/presentation/mobile/screens/mobile_print_settings_screen.dart',
  'lib/features/token_print/presentation/mobile/widgets/printer_band.dart',
};

List<File> _dart(String dir) =>
    Directory(dir)
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));

bool _inTheme(File f) => f.path.startsWith(_theme);

/// Le source sans ses commentaires (les chaînes sont gardées telles quelles,
/// `https://` et interpolations `${…}` comprises).
String stripComments(String s) {
  final out = StringBuffer();
  _code(s, 0, out, stopAtBrace: false);
  return out.toString();
}

int _code(String s, int i, StringBuffer out, {required bool stopAtBrace}) {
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
      out.write(' ');
      continue;
    }
    if (ch == "'" || ch == '"') {
      i = _string(s, i, out);
      continue;
    }
    if (stopAtBrace) {
      if (ch == '{') depth++;
      if (ch == '}') {
        if (depth == 0) {
          out.write('}');
          return i + 1;
        }
        depth--;
      }
    }
    out.write(ch);
    i++;
  }
  return i;
}

int _string(String s, int i, StringBuffer out) {
  final ch = s[i];
  final raw = i > 0 && s[i - 1] == 'r';
  final quote = s.startsWith(ch * 3, i) ? ch * 3 : ch;
  out.write(quote);
  i += quote.length;
  while (i < s.length && !s.startsWith(quote, i)) {
    if (!raw && s[i] == r'\' && i + 1 < s.length) {
      out.write(s.substring(i, i + 2));
      i += 2;
      continue;
    }
    if (!raw && s[i] == r'$' && i + 1 < s.length && s[i + 1] == '{') {
      out.write(r'${');
      i = _code(s, i + 2, out, stopAtBrace: true);
      continue;
    }
    out.write(s[i]);
    i++;
  }
  out.write(quote);
  return i + quote.length;
}

/// Arguments (parenthèses équilibrées) de chaque appel `name(` de [src].
Iterable<String> callArgs(String src, RegExp name) sync* {
  for (final m in name.allMatches(src)) {
    var depth = 0;
    final start = m.end - 1; // la parenthèse ouvrante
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

int _line(String src, int offset) =>
    '\n'.allMatches(src.substring(0, offset)).length + 1;

List<String> _offenders(
  Iterable<File> files,
  RegExp pattern, {
  Set<String> allowed = const {},
}) {
  final out = <String>[];
  for (final f in files) {
    if (allowed.contains(f.path)) continue;
    final src = stripComments(f.readAsStringSync());
    for (final m in pattern.allMatches(src)) {
      out.add('${f.path}:${_line(src, m.start)} « ${m.group(0)} »');
    }
  }
  return out;
}

void main() {
  final lib = _dart('lib');
  final outsideTheme = lib.where((f) => !_inTheme(f)).toList();
  final presentation = outsideTheme
      .where(
        (f) => RegExp(r'^lib/features/[^/]+/presentation/').hasMatch(f.path),
      )
      .toList();

  test('les listes autorisées pointent vers des fichiers existants', () {
    for (final p in {..._listA, ..._listB, ..._listC}) {
      expect(File(p).existsSync(), isTrue, reason: p);
    }
  });

  group('AC-4 — trois rayons', () {
    test('AC-4 - aucun nombre littéral en argument de rayon dans lib/', () {
      final offenders = _offenders(
        lib,
        RegExp(
          r'(Border)?Radius\.circular\(\s*[0-9]'
          r'|\bradius\s*[:=]\s*[0-9]'
          r'|this\.radius\s*=\s*[0-9]',
        ),
      );
      expect(offenders, isEmpty, reason: offenders.join('\n'));
    });

    test('AC-4 - BoxShape.circle n\'apparaît que dans la liste C', () {
      final offenders = _offenders(
        lib,
        RegExp(r'BoxShape\.circle'),
        allowed: _listC,
      );
      expect(offenders, isEmpty, reason: offenders.join('\n'));
    });

    test('AC-4 - aucun StadiumBorder ni rayon elliptique hors ForgeRadius', () {
      final offenders = _offenders(
        outsideTheme,
        RegExp(
          r'StadiumBorder\(|Radius\.elliptical\(|BeveledRectangleBorder\(',
        ),
      );
      expect(offenders, isEmpty, reason: offenders.join('\n'));
    });

    test(
      'AC-4 - les anneaux (BoxShadow à spreadRadius seul) sont des bordures',
      () {
        final offenders = <String>[];
        for (final f in lib) {
          final src = stripComments(f.readAsStringSync());
          for (final args in callArgs(src, RegExp(r'\bBoxShadow\('))) {
            if (args.contains('spreadRadius') && !args.contains('blurRadius')) {
              offenders.add('${f.path} : BoxShadow($args)');
            }
          }
        }
        expect(offenders, isEmpty, reason: offenders.join('\n'));
      },
    );
  });

  group('AC-6 — l\'orange est réservé', () {
    test('AC-6 - hors theme/, seuls les fichiers de la liste A lisent '
        '.pr, .prt ou .prbg', () {
      final offenders = _offenders(
        outsideTheme,
        RegExp(r'\.(pr|prt|prbg)\b'),
        allowed: _listA,
      );
      expect(offenders, isEmpty, reason: offenders.join('\n'));
    });

    test('AC-6 - plus de colorSchemeSeed', () {
      final offenders = _offenders(lib, RegExp(r'colorSchemeSeed|fromSeed\('));
      expect(offenders, isEmpty, reason: offenders.join('\n'));
    });
  });

  group('AC-8 — une source par token', () {
    test(
      'AC-8 - la présentation n\'a aucune couleur littérale hors liste B',
      () {
        final offenders = _offenders(
          presentation,
          RegExp(r'\bColor\(|\bColor\.from|\bColors\.(?!transparent\b)'),
          allowed: _listB,
        );
        expect(offenders, isEmpty, reason: offenders.join('\n'));
      },
    );

    test(
      'AC-8 - chaque exception de la liste B est justifiée en commentaire',
      () {
        for (final p in _listB) {
          final src = File(p).readAsStringSync();
          expect(
            RegExp(r'//.*FT-091').hasMatch(src),
            isTrue,
            reason: '$p : commentaire « FT-091 » attendu près de la couleur',
          );
        }
      },
    );
  });

  group('AC-1 — hl ne sert qu\'au survol', () {
    test('AC-1 - aucune bordure ni aucun filet en hl', () {
      final offenders = <String>[];
      final calls = RegExp(
        r'\b(Border\.all|Border\.symmetric|Border|BorderSide|Divider|'
        r'VerticalDivider)\(',
      );
      for (final f in lib) {
        final src = stripComments(f.readAsStringSync());
        for (final args in callArgs(src, calls)) {
          if (RegExp(r'\.hl\b').hasMatch(args)) {
            offenders.add('${f.path} : (${args.trim()})');
          }
        }
      }
      expect(offenders, isEmpty, reason: offenders.join('\n'));
    });
  });

  test('stripComments garde les chaînes et retire les commentaires', () {
    expect(
      stripComments("a // radius: 8\nb /* Colors.red */ 'https://x' \"//\""),
      "a \nb   'https://x' \"//\"",
    );
  });
}
