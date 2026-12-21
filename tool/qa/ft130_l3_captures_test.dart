// FT-130 L3 : captures des Réglages (desktop, web, téléphone, web étroit,
// feuilles), du bandeau de mise à jour et de l'impression thermique,
// en français ou en anglais, rendues par le moteur Flutter avec les polices
// embarquées. Les scènes sont celles du test d'écran
// (`test/l10n/settings_scenes.dart`). Hors suite : lancé à la main
// (`flutter test tool/qa/ft130_l3_captures_test.dart --dart-define=LANG=en [--dart-define=OUT=…]`),
// il écrit dans refs/langue-affichage/qa/l3/<langue>/ (ou dans OUT).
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
import '../../test/l10n/settings_scenes.dart';
import '../../test/support/web_home_support.dart';

const _lang = String.fromEnvironment('LANG', defaultValue: 'fr');
const _out = String.fromEnvironment(
  'OUT',
  defaultValue: 'refs/langue-affichage/qa/l3/$_lang',
);

final DisplayLanguage _language =
    DisplayLanguage.fromCode(_lang) ?? DisplayLanguage.fr;

/// Scènes capturées (nom de la scène du test → fichier), et celles prises
/// aussi en sombre.
const Map<String, String> _shots = {
  'desktop settings print guillotine': 'd01-impression',
  'desktop settings print silhouette': 'd02-impression-silhouette',
  'desktop settings render ready': 'd03-rendu',
  'desktop settings render custom': 'd04-rendu-perso',
  'desktop settings render upscale off': 'd05-rendu-sans-upscale',
  'desktop settings installation ready': 'd06-installation',
  'desktop settings installation no engine': 'd07-installation-sans-moteur',
  'desktop update banner': 'd08-mise-a-jour',
  'web settings print': 'w1-impression',
  'web settings browser': 'w2-ce-navigateur',
  'phone 390 settings': 'm1-reglages',
  'phone 390 settings bottom': 'm2-reglages-bas',
  'phone 390 settings sheet back': 'm3-feuille-dos',
  'phone 390 settings sheet language': 'm4-feuille-langue',
  'phone 390 settings sheet cut layout': 'm5-feuille-decoupe',
  'phone 390 tokens results': 't1-jetons-recherche',
  'phone 390 tokens series': 't2-jetons-serie',
  'phone 390 tokens preview': 't3-jetons-apercu',
  'phone 390 tokens picker done': 't4-jetons-imprimante',
  'phone 390 tokens picker bluetoothOff': 't5-jetons-bluetooth',
  'phone 390 tokens print running': 't6-jetons-impression',
  'phone 390 tokens print failed disconnected': 't7-jetons-connexion',
  'phone 390 tokens print done': 't8-jetons-imprimes',
  'phone 390 tokens strip': 't9-jetons-bande',
  'phone 390 tokens print settings': 't10-jetons-reglages',
  'narrow web 360 settings': 'n1-web-etroit-reglages',
  'narrow web 360 settings bottom': 'n2-web-etroit-reglages-bas',
};
const Set<String> _dark = {'d01-impression', 'm1-reglages', 't2-jetons-serie'};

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

  final scenes = l3Scenes();
  final names = scenes.map((s) => s.name).toList();
  for (final MapEntry(key: name, value: file) in _shots.entries) {
    final i = names.indexOf(name);
    for (final b in [
      Brightness.light,
      if (_dark.contains(file)) Brightness.dark,
    ]) {
      testWidgets('$file ${b.name}', (tester) async {
        expect(i, isNot(-1), reason: 'scene « $name » not found');
        await _shoot(tester, scenes[i], b, '$file-${b.name}');
      });
    }
  }
}
