// FT-135 : captures des états du bandeau de mise à jour (E0 à E6, et E3
// bloqué par la forge ou l'Aperçu), en français et en anglais, clair et
// sombre, à 1280 × 720, plus 800 × 600 pour les textes les plus longs. Hors
// suite : lancé à la main
// (`flutter test tool/qa/ft135_bandeau_captures_test.dart`), il écrit dans
// refs/maj-windows/qa/ (ou dans `--dart-define=OUT=…`), avec index.html.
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
import 'package:proxyforge/features/forge/domain/models/cache_stats.dart';
import 'package:proxyforge/features/forge/domain/models/display_language.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/widgets/game_scope.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/update/domain/app_version.dart';
import 'package:proxyforge/features/update/presentation/update_cubit.dart';
import 'package:proxyforge/features/update/presentation/update_state.dart';
import 'package:proxyforge/features/update/update_root.dart';
import 'package:proxyforge/l10n/app_strings.dart';
import 'package:proxyforge/l10n/app_strings_scope.dart';

import '../../test/l10n/flow_scenes.dart';
import '../../test/l10n/screen_harness.dart' show MockForgeCubit;
import '../../test/support/forge_fakes.dart';
import '../../test/support/images.dart';
import '../../test/support/web_home_support.dart';

class _MockUpdate extends MockCubit<UpdateState> implements UpdateCubit {}

const _out = String.fromEnvironment('OUT', defaultValue: 'refs/maj-windows/qa');

const _home = ForgeState(
  settings: ForgeSettings(
    outputDir: '/Users/moi/proxies',
    model: 'upscayl-standard-4x',
  ),
  engine: readyEngine,
  cache: CacheStats(path: '', bytes: 14 * 1024 * 1024, imageCount: 19),
  input: PastedDecklist(''),
);

const _v = AppVersion(0, 1, 10);

final _states = <(String, String, UpdateState, ForgeState Function())>[
  ('e0', 'E0 disponible (portable)', const UpdateAvailable(_v), () => _home),
  (
    'e1',
    'E1 disponible (installée)',
    const UpdateAvailable(_v, automatic: true),
    () => _home,
  ),
  ('e2', 'E2 téléchargement', const UpdateDownloading(_v, 42), () => _home),
  ('e3', 'E3 prêt', const UpdateReady(_v), () => _home),
  (
    'e3-forge',
    'E3 bloqué par la forge',
    const UpdateReady(_v),
    () => runningDownload,
  ),
  (
    'e3-apercu',
    'E3 bloqué par l’Aperçu',
    const UpdateReady(_v),
    () => previewGrid,
  ),
  ('e4', 'E4 échec', const UpdateFailed(_v), () => _home),
  (
    'e4-sans-reessai',
    'E4 échec sans réessai',
    const UpdateFailed(_v, canRetry: false),
    () => _home,
  ),
  (
    'e5',
    'E5 échec constaté au lancement',
    const UpdateFailed(_v, atLaunch: true),
    () => _home,
  ),
  ('e6', 'E6 à jour', const UpdateDone(_v), () => _home),
];

final _key = GlobalKey();

Future<void> _shoot(WidgetTester tester, String name) async {
  await tester.pump(const Duration(milliseconds: 300));
  await tester.runAsync(() async {
    final boundary =
        _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
}

void main() {
  final shots = <(String, String)>[];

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

  tearDownAll(() {
    final rows = StringBuffer();
    for (final (file, label) in shots) {
      rows.writeln(
        '<figure><figcaption>$label</figcaption>'
        '<div class="crop"><img src="$file.png"></div></figure>',
      );
    }
    File('$_out/index.html').writeAsStringSync('''
<!DOCTYPE html>
<html lang="fr"><head><meta charset="utf-8">
<title>FT-135 — états du bandeau de mise à jour</title>
<style>
body{font:14px system-ui;margin:24px;background:#eee}
figure{margin:0 0 20px}
figcaption{margin-bottom:6px;color:#333}
.crop{height:120px;overflow:hidden;border:1px solid #bbb;display:inline-block}
.crop img{display:block}
</style></head><body>
<h1>FT-135 — états du bandeau (haut de fenêtre, 120 px)</h1>
<p>Fichiers PNG complets à côté de cette page.</p>
$rows
</body></html>
''');
  });

  final cases = [
    for (final s in _states)
      for (final lang in DisplayLanguage.values)
        for (final b in Brightness.values) (s, lang, b, const Size(1280, 720)),
    for (final s in _states.where(
      (s) => const {'e2', 'e3-apercu', 'e4', 'e5'}.contains(s.$1),
    ))
      for (final lang in DisplayLanguage.values)
        (s, lang, Brightness.light, const Size(800, 600)),
  ];

  for (final ((id, label, state, forgeState), lang, b, size) in cases) {
    final name = '$id-${lang.name}-${b.name}-${size.width.toInt()}';
    testWidgets(name, (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (_) async => null,
      );
      final forge = MockForgeCubit();
      whenListen(
        forge,
        const Stream<ForgeState>.empty(),
        initialState: forgeState(),
      );
      when(() => forge.loadRenderSample()).thenAnswer((_) async {});
      when(() => forge.firstPrintings(any()))
          .thenAnswer((_) async => <String, Uri>{});
      final update = _MockUpdate();
      whenListen(
        update,
        const Stream<UpdateState>.empty(),
        initialState: state,
      );
      when(update.start).thenAnswer((_) async {});
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: forgeTheme(b),
          builder: (context, child) => GameScope(
            game: GameId.magic,
            games: GameId.values,
            onSelect: (_) {},
            parsers: const {},
            parser: const DecklistParser(),
            showIntro: false,
            onDismissIntro: () {},
            child: AppStringsScope(
              strings: AppStrings.forLanguage(lang),
              child: child!,
            ),
          ),
          home: RepaintBoundary(
            key: _key,
            child: BlocProvider<ForgeCubit>.value(
              value: forge,
              child: updateHome(
                child: const ForgePage(thumbnailImage: fakeThumbnail),
                enabled: true,
                create: () => update,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await _shoot(tester, name);
      shots.add((
        name,
        '$label — ${lang.name.toUpperCase()}, ${b == Brightness.light ? 'clair' : 'sombre'}, ${size.width.toInt()} × ${size.height.toInt()}',
      ));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    });
  }
}
