// FT-130 L2 : captures du flux (En cours, Terminé, Aperçu, impressions,
// zoom, jetons, designs perso, cadrage, Exporter, import d'un deck),
// en français ou en anglais, rendues par le moteur Flutter avec les polices
// embarquées. Les scènes sont celles du test d'écran
// (`test/l10n/flow_scenes.dart`). Hors suite : lancé à la main
// (`flutter test tool/qa/ft130_l2_captures_test.dart --dart-define=LANG=en [--dart-define=OUT=…]`),
// il écrit dans refs/langue-affichage/qa/l2/<langue>/ (ou dans OUT).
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
import '../../test/l10n/flow_scenes.dart';
import '../../test/support/web_home_support.dart';

const _lang = String.fromEnvironment('LANG', defaultValue: 'fr');
const _out = String.fromEnvironment(
  'OUT',
  defaultValue: 'refs/langue-affichage/qa/l2/$_lang',
);

final DisplayLanguage _language =
    DisplayLanguage.fromCode(_lang) ?? DisplayLanguage.fr;

/// Scènes capturées (nom de la scène du test → fichier), et celles prises
/// aussi en sombre.
const Map<String, String> _shots = {
  'desktop running, upscale': 'd01-en-cours',
  'desktop done': 'd02-termine',
  'desktop preview': 'd03-apercu',
  'desktop printings': 'd04-impressions',
  'desktop zoom card': 'd05-zoom',
  'desktop language fallback': 'd06-langue-des-cartes',
  'desktop filters, nothing left': 'd07-filtres',
  'desktop token pair': 'd08-jetons',
  'desktop back picker': 'd09-dos',
  'desktop custom designs in the panel': 'd10-designs-perso',
  'desktop crop': 'd11-cadrage',
  'desktop undo banner': 'd12-annuler',
  'desktop My designs': 'd13-mes-designs',
  'desktop done, export menu': 'd14-exporter',
  'desktop import failed': 'd15-import-refuse',
  'deck import conflicts': 'd16-conflits',
  'web running, download': 'w1-en-cours',
  'web done': 'w2-termine',
  'web preview': 'w3-apercu',
  'web export menu': 'w4-exporter',
  'phone running 390': 'm1-en-cours',
  'phone done 390': 'm2-termine',
  'phone preview 390': 'm3-apercu',
  'phone printings 390': 'm4-impressions',
  'phone crop 390': 'm5-cadrage',
  'narrow web done 360': 'n1-web-etroit-termine',
  'narrow web printings 360': 'n2-web-etroit-impressions',
};
const Set<String> _dark = {'d02-termine', 'd03-apercu', 'm3-apercu'};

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

  final scenes = l2Scenes();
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
