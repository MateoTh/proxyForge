// FT-130 L1 : captures des accueils, du sélecteur de jeu, de la bulle
// « Nouveau » et des avis de jeu, en français ou en anglais, rendues par le
// moteur Flutter avec les polices embarquées. Les scènes sont celles du
// test d'écran (`test/l10n/screens_in_english_test.dart`). Hors suite :
// lancé à la main
// (`flutter test tool/qa/ft130_l1_captures_test.dart --dart-define=LANG=en [--dart-define=OUT=…]`),
// il écrit dans refs/langue-affichage/qa/l1/<langue>/ (ou dans OUT).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/decklist_parser.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/display_language.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/game_scope.dart';
import 'package:proxyforge/l10n/app_strings.dart';
import 'package:proxyforge/l10n/app_strings_scope.dart';

import '../../test/l10n/screen_harness.dart';
import '../../test/l10n/screens_in_english_test.dart' as l1;
import '../../test/support/token_print_fakes.dart';
import '../../test/support/web_home_support.dart';

const _lang = String.fromEnvironment('LANG', defaultValue: 'fr');
const _out = String.fromEnvironment(
  'OUT',
  defaultValue: 'refs/langue-affichage/qa/l1/$_lang',
);

final DisplayLanguage _language =
    DisplayLanguage.fromCode(_lang) ?? DisplayLanguage.fr;

/// Scènes capturées (nom de la scène du test → fichier), et celles prises
/// aussi en sombre.
const Map<String, String> _shots = {
  'desktop home magic': 'd1-accueil',
  'desktop home with the example decklist': 'd2-accueil-exemple',
  'desktop home, a Pokémon list in Magic': 'd3-autre-jeu',
  'desktop home, game picker open': 'd4-selecteur',
  'desktop home, « Nouveau » bubble': 'd5-bulle',
  'desktop home, deck .zip accepted': 'd6-deck-zip',
  'web home magic': 'w1-accueil',
  'web home lorcana': 'w2-accueil-lorcana',
  'web home with the example decklist': 'w3-accueil-exemple',
  'web home, large screen': 'w4-grand-ecran',
  'narrow web home 390': 'n1-web-etroit',
  'narrow web home, « Nouveau » bubble 360': 'n2-web-etroit-bulle-360',
  'phone welcome 390': 'm1-accueil-telephone',
  'phone decklist home with the example 390': 'm2-decklist-exemple',
};
const Set<String> _dark = {'d1-accueil', 'w1-accueil', 'm1-accueil-telephone'};

Future<void> _shoot(
  WidgetTester tester,
  Scene scene,
  Brightness brightness,
  String file,
) async {
  tester.view.physicalSize = scene.size * 2;
  tester.view.devicePixelRatio = 2;
  if (scene.phonePadding) {
    tester.view.padding = const FakeViewPadding(top: 94, bottom: 68);
    tester.view.viewPadding = const FakeViewPadding(top: 94, bottom: 68);
  }
  addTearDown(tester.view.reset);
  final cubit = MockForgeCubit();
  whenListen(
    cubit,
    const Stream<ForgeState>.empty(),
    initialState: scene.state,
  );
  when(() => cubit.loadRenderSample()).thenAnswer((_) async {});
  when(() => cubit.firstPrintings(any())).thenAnswer((_) async => {});
  final page = BlocProvider<ForgeCubit>.value(
    value: cubit,
    child: scene.page(),
  );
  final boundary = GlobalKey();
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: forgeTheme(brightness, game: scene.game).copyWith(
        platform: scene.phonePadding
            ? TargetPlatform.iOS
            : TargetPlatform.macOS,
      ),
      builder: (context, child) => RepaintBoundary(
        key: boundary,
        child: GameScope(
          game: scene.game,
          games: GameId.values,
          onSelect: (_) {},
          parsers: scene.parsers,
          parser: scene.parsers[scene.game] ?? const DecklistParser(),
          showIntro: scene.showIntro,
          onDismissIntro: () {},
          child: AppStringsScope(
            strings: AppStrings.forLanguage(_language),
            child: child!,
          ),
        ),
      ),
      home: scene.wrap?.call(page) ?? page,
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
  await scene.after?.call(tester);
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }
  await tester.runAsync(() async {
    final render =
        boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await render.toImage(pixelRatio: 2);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$file.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
}

void main() {
  setUpAll(() async {
    await loadBundledFonts();
    final icons = File(
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
    await (FontLoader(
          'MaterialIcons',
        )..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync()))))
        .load();
    Directory(_out).createSync(recursive: true);
  });

  final names = l1
      .l1Scenes(TokenPrintHarness().build())
      .map((s) => s.name)
      .toList();
  for (final MapEntry(key: name, value: file) in _shots.entries) {
    final i = names.indexOf(name);
    for (final b in [
      Brightness.light,
      if (_dark.contains(file)) Brightness.dark,
    ]) {
      testWidgets('$file ${b.name}', (tester) async {
        expect(i, isNot(-1), reason: 'scene « $name » not found');
        final tokens = TokenPrintHarness().build();
        await tokens.start();
        addTearDown(tokens.close);
        await _shoot(tester, l1.l1Scenes(tokens)[i], b, '$file-${b.name}');
      });
    }
  }
}
