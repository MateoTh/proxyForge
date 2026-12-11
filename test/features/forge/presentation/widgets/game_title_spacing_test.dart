import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/presentation/game_copy.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/game_scope.dart';
import 'package:proxyforge/features/forge/presentation/widgets/game_title.dart';

import '../../../../support/web_home_support.dart';

/// Les jeux du catalogue (One Piece est reporté, FT-117).
const _games = [
  GameId.magic,
  GameId.pokemon,
  GameId.lorcana,
  GameId.yugioh,
  GameId.riftbound,
];

/// Bande d'encre (haut, bas) de [text] dans [style], par rapport au haut de
/// sa boîte de texte : les pixels réellement peints, accents et jambages
/// compris.
Future<(double, double)> _inkBand(String text, TextStyle style) async {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
  )..layout();
  final width = painter.width.ceil() + 4;
  final height = (painter.height * 2).ceil();
  final margin = (height / 4).floorToDouble();
  final recorder = ui.PictureRecorder();
  painter.paint(Canvas(recorder), Offset(0, margin));
  final image = await recorder.endRecording().toImage(width, height);
  final data = (await image.toByteData())!;
  int? top, bottom;
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      if (data.getUint8((y * width + x) * 4 + 3) > 40) {
        top ??= y;
        bottom = y;
        break;
      }
    }
  }
  return (top! - margin, bottom! + 1 - margin);
}

double _baseline(TextStyle style, String text) => (TextPainter(
  text: TextSpan(text: text, style: style),
  textDirection: TextDirection.ltr,
)..layout()).computeDistanceToActualBaseline(TextBaseline.alphabetic);

/// FT-120 A : le titre de l'accueil, trois lignes qui ne se touchent plus.
void main() {
  Future<void> pumpTitle(WidgetTester tester, GameId game, double size) async {
    await tester.runAsync(loadBundledFonts);
    await tester.pumpWidget(
      MaterialApp(
        theme: forgeTheme(Brightness.light, game: game),
        home: Scaffold(
          body: Center(
            child: GameScope(
              game: game,
              games: _games,
              onSelect: (_) {},
              child: GameTitle(size: size),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  /// Les trois lignes : haut de la boîte, style, bande d'encre absolue.
  Future<List<(double, double)>> bands(WidgetTester tester, GameId game) async {
    final texts = [gameTitleLead, gameCopy(game).name, gameTitleAccent];
    final result = <(double, double)>[];
    for (final text in texts) {
      final finder = find.text(text);
      final top = tester.getRect(finder).top;
      final style = tester.renderObject<RenderParagraph>(finder).text.style!;
      final band = (await tester.runAsync(() => _inkBand(text, style)))!;
      result.add((top + band.$1, top + band.$2));
    }
    return result;
  }

  for (final size in const [84.0, 44.0]) {
    for (final game in _games) {
      final name = gameCopy(game).name;
      testWidgets(
        'FT-120 AC-1 $name, ${size.round()} : les lignes ne se touchent pas',
        (tester) async {
          await pumpTitle(tester, game, size);
          final b = await bands(tester, game);
          expect(
            b[1].$1 - b[0].$2,
            greaterThanOrEqualTo(1),
            reason: '« Vos proxies » / $name',
          );
          expect(
            b[2].$1 - b[1].$2,
            greaterThanOrEqualTo(1),
            reason: '$name / « prêts à imprimer. »',
          );
        },
      );

      testWidgets(
        'FT-120 AC-2 $name, ${size.round()} : chevron en place, pastille '
        'sur le seul nom',
        (tester) async {
          await pumpTitle(tester, game, size);
          final nameFinder = find.text(name);
          final style = tester
              .renderObject<RenderParagraph>(nameFinder)
              .text
              .style!;
          final baseline =
              tester.getRect(nameFinder).top + _baseline(style, name);
          final chevron = tester.getRect(
            find.descendant(
              of: find.byKey(GameTitle.pickerKey),
              matching: find.byType(Icon),
            ),
          );
          // Inchangé depuis FT-114 : 0,049 × corps au-dessus de la base.
          expect(chevron.bottom - baseline, closeTo(-.049 * size, .5));

          final pill = tester.getRect(find.byKey(GameTitle.pickerKey));
          // Le soulignement reste celui du nom (FT-114), dans la pastille.
          expect(style.decoration, TextDecoration.underline);
          expect(style.decorationThickness, 1);
          final nameRect = tester.getRect(nameFinder);
          expect(pill.top, lessThanOrEqualTo(nameRect.top));
          expect(pill.bottom, greaterThanOrEqualTo(nameRect.bottom));
          final b = await bands(tester, game);
          expect(pill.top, greaterThanOrEqualTo(b[0].$2), reason: 'ligne 1');
          expect(pill.bottom, lessThanOrEqualTo(b[2].$1), reason: 'ligne 3');
        },
      );
    }
  }
}
