// FT-120 : accueil des cinq jeux, avant / après les retouches (titre, logo).
// Desktop en 1280 × 720 (nouvelle fenêtre) et 800 × 600 (ancienne fenêtre
// macOS), web étroit / téléphone en 390 × 844 ; sombre et clair.
// Hors suite : lancé à la main
// (`flutter test tool/qa/ft120_retouches_captures_test.dart`), il écrit
// dans refs/retouches-accueil/qa/apres/ (ou dans `--dart-define=OUT=…`).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/cache_stats.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/game_scope.dart';

import '../../test/support/forge_fakes.dart';
import '../../test/support/web_home_support.dart';

class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => {
    for (final n in names)
      n: Uri.parse('https://cards.scryfall.io/normal/2ed_162.jpg'),
  };
}

const _imgDir = 'refs/maquette/agrandir-img';
const _out = String.fromEnvironment(
  'OUT',
  defaultValue: 'refs/retouches-accueil/qa/apres',
);

const _games = [
  GameId.magic,
  GameId.pokemon,
  GameId.lorcana,
  GameId.yugioh,
  GameId.riftbound,
];

ForgeState _state() {
  final s = const ForgeState(
    settings: ForgeSettings(
      outputDir: '/Users/moi/proxies',
      model: 'upscayl-standard-4x',
      gameIntroSeen: true,
    ),
    engine: readyEngine,
    cache: CacheStats(path: '', bytes: 14 * 1024 * 1024, imageCount: 19),
  );
  return s.copyWith(
    settings: s.settings.copyWith(
      print: s.settings.print.copyWith(paper: PaperSize.a4),
    ),
    input: const PastedDecklist(''),
  );
}

final _bytes = <String, Uint8List>{};

ImageProvider _thumb(Uri url) => MemoryImage(
  _bytes.putIfAbsent('x', () => File('$_imgDir/2ed_162.jpg').readAsBytesSync()),
);

final _key = GlobalKey();

Future<void> _shoot(WidgetTester tester, String name) async {
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(() async {
      for (final e in find.byType(Image).evaluate()) {
        await precacheImage((e.widget as Image).image, e);
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pump(const Duration(milliseconds: 300));
  }
  await tester.runAsync(() async {
    final boundary =
        _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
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

  for (final (tag, size, narrow) in const [
    ('desktop-1280x720', Size(1280, 720), false),
    ('desktop-800x600', Size(800, 600), false),
    ('etroit-390x844', Size(390, 844), true),
  ]) {
    for (final b in Brightness.values) {
      for (final game in _games) {
        testWidgets('$tag ${game.name} ${b.name}', (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            SystemChannels.platform,
            (_) async => null,
          );
          final cubit = _MockCubit();
          whenListen(
            cubit,
            const Stream<ForgeState>.empty(),
            initialState: _state(),
          );
          await tester.pumpWidget(
            MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: forgeTheme(b, game: game).copyWith(
                platform: narrow ? TargetPlatform.iOS : TargetPlatform.macOS,
              ),
              builder: (context, child) => GameScope(
                game: game,
                games: _games,
                onSelect: (_) {},
                child: RepaintBoundary(key: _key, child: child),
              ),
              home: BlocProvider<ForgeCubit>.value(
                value: cubit,
                child: narrow
                    ? const MobileForgePage(thumbnailImage: _thumb, isWeb: true)
                    : const ForgePage(isWeb: false, thumbnailImage: _thumb),
              ),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          await _shoot(tester, '$tag-${game.name}-${b.name}');
          expect(tester.takeException(), isNull);
          await tester.pump(const Duration(seconds: 3));
        });
      }
    }
  }
}
