// FT-115 : bandeau de mise à jour au-dessus de la page desktop (accueil vide),
// en 1280 × 800 et 960 × 680, sombre et clair, plus une fenêtre étroite
// (720 × 600). Hors suite : lancé à la main
// (`flutter test tool/qa/ft115_bandeau_captures_test.dart`), il écrit dans
// refs/recherche-maj/qa/ (ou dans `--dart-define=OUT=…`).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/models/cache_stats.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/update/domain/app_version.dart';
import 'package:proxyforge/features/update/presentation/update_cubit.dart';
import 'package:proxyforge/features/update/presentation/update_state.dart';
import 'package:proxyforge/features/update/update_root.dart';

import '../../test/support/forge_fakes.dart';
import '../../test/support/web_home_support.dart';

class _MockForge extends MockCubit<ForgeState> implements ForgeCubit {
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => const {};
}

class _MockUpdate extends MockCubit<UpdateState> implements UpdateCubit {}

const _out = String.fromEnvironment(
  'OUT',
  defaultValue: 'refs/recherche-maj/qa',
);

const _state = ForgeState(
  settings: ForgeSettings(
    outputDir: '/Users/moi/proxies',
    model: 'upscayl-standard-4x',
  ),
  engine: readyEngine,
  cache: CacheStats(path: '', bytes: 14 * 1024 * 1024, imageCount: 19),
  input: PastedDecklist(''),
);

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

  final cases = [
    for (final size in const [Size(1280, 800), Size(960, 680), Size(720, 600)])
      for (final b in Brightness.values) (size, b, ''),
    // Retour de Matéo : sous macOS, la place des pastilles de la fenêtre.
    (const Size(1280, 800), Brightness.light, '-macos'),
  ];
  for (final (size, b, os) in cases) {
    {
      final tag = '${size.width.toInt()}$os';
      testWidgets('bandeau $tag ${b.name}', (tester) async {
        if (os == '-macos') {
          debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
        }
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          (_) async => null,
        );
        final forge = _MockForge();
        whenListen(
          forge,
          const Stream<ForgeState>.empty(),
          initialState: _state,
        );
        final update = _MockUpdate();
        whenListen(
          update,
          const Stream<UpdateState>.empty(),
          initialState: const UpdateAvailable(AppVersion(0, 1, 2)),
        );
        when(update.start).thenAnswer((_) async {});
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: forgeTheme(b),
            home: RepaintBoundary(
              key: _key,
              child: BlocProvider<ForgeCubit>.value(
                value: forge,
                child: updateHome(
                  child: const ForgePage(),
                  enabled: true,
                  create: () => update,
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await _shoot(tester, 'bandeau-$tag-${b.name}');
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 3));
        debugDefaultTargetPlatformOverride = null;
      });
    }
  }
}
