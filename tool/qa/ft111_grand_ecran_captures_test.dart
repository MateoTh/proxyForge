// FT-111 : accueil sur grand écran (web large), vide et decklist collée,
// en 1280 × 800, 1440 × 900, 1920 × 1080 et 2560 × 1440, sombre et clair.
// Hors suite : lancé à la main
// (`flutter test tool/qa/ft111_grand_ecran_captures_test.dart`), il écrit
// dans refs/maquette/qa/ft111/ (ou dans `--dart-define=OUT=…`).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/cache_stats.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/web/web_formats.dart';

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
  defaultValue: 'refs/maquette/qa/ft111',
);

/// Le desktop : moteur prêt, sortie dans un dossier.
ForgeState _web() {
  final s = const ForgeState(
    settings: ForgeSettings(
      outputDir: '/Users/moi/proxies',
      model: 'upscayl-standard-4x',
    ),
    engine: readyEngine,
    cache: CacheStats(path: '', bytes: 14 * 1024 * 1024, imageCount: 19),
  );
  return s.copyWith(
    settings: s.settings.copyWith(
      print: s.settings.print.copyWith(
        paper: PaperSize.a4,
        bleed: Bleed.none,
        duplex: Duplex.longEdge,
      ),
    ),
    input: const PastedDecklist(webExampleDecklist),
  );
}

final _vide = _web().copyWith(input: const PastedDecklist(''));

final _collee = _web().copyWith(
  input: const PastedDecklist(
    '1 Kambal, Profiteering Mayor (OTJ) 211\n4 Lightning Bolt (2ED) 162\n'
    '1 Valki, God of Lies (KHM) 114\n2 Forest\nSB: 1 Deadly Dispute',
  ),
);

final _bytes = <String, Uint8List>{};

ImageProvider _thumb(Uri url) => MemoryImage(
  _bytes.putIfAbsent(url.pathSegments.last, () {
    final f = File('$_imgDir/${url.pathSegments.last}');
    return f.existsSync()
        ? f.readAsBytesSync()
        : File('$_imgDir/2ed_162.jpg').readAsBytesSync();
  }),
);

final _key = GlobalKey();

Future<void> _shoot(WidgetTester tester, String name) async {
  for (var i = 0; i < 4; i++) {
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

  final cases = <(String, ForgeState)>[
    ('accueil-vide', _vide),
    ('accueil-collee', _collee),
  ];
  for (final size in const [
    Size(1280, 800),
    Size(1440, 900),
    Size(1920, 1080),
    Size(2560, 1440),
  ]) {
    for (final b in Brightness.values) {
      for (final (name, state) in cases) {
        final tag = '${size.width.toInt()}';
        testWidgets('$name $tag ${b.name}', (tester) async {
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
            initialState: state,
          );
          await tester.pumpWidget(
            MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: forgeTheme(b),
              home: RepaintBoundary(
                key: _key,
                child: BlocProvider<ForgeCubit>.value(
                  value: cubit,
                  child: ForgePage(
                    isWeb: true,
                    thumbnailImage: _thumb,
                    onWindowsDownload: () {},
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          await _shoot(tester, '$name-$tag-${b.name}');
          expect(tester.takeException(), isNull);
          await tester.pump(const Duration(seconds: 3));
        });
      }
    }
  }
}
