// FT-108 : captures de l'écran decklist de l'app (W8), sombre et clair,
// rendues par le moteur Flutter avec les polices embarquées, en 390 × 844
// et 375 × 667. Hors suite : lancé à la main (`flutter test
// tool/qa/ft108_mobile_decklist_captures_test.dart [--dart-define=OUT=…]`),
// il écrit dans refs/maquette/qa/ft108/ (ou dans OUT).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/app/mobile_shell_page.dart';
import 'package:proxyforge/features/forge/domain/models/engine_status.dart';
import 'package:proxyforge/features/forge/domain/models/forge_failure.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_keys.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/token_print/domain/models/token_print_prefs.dart';
import 'package:proxyforge/features/token_print/presentation/cubit/token_print_cubit.dart';
import 'package:proxyforge/features/token_print/presentation/mobile/token_print_keys.dart';

import '../../test/support/forge_fakes.dart';
import '../../test/support/token_print_fakes.dart';
import '../../test/support/web_home_support.dart';

class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => {
    for (final n in names)
      n: Uri.parse('https://cards.scryfall.io/normal/front/2ed_162.jpg'),
  };
}

const _imgDir = 'refs/maquette/agrandir-img';
const _out = String.fromEnvironment(
  'OUT',
  defaultValue: 'refs/maquette/qa/ft108',
);

const _decklist = '''1 Kambal, Profiteering Mayor (OTJ) 211
1 Baron Bertram Graywater (OTJ) 195
4 Lightning Bolt (2ED) 162
1 Valki, God of Lies (KHM) 114
2 Adrix and Nev, Twincasters (C21) 336
1 Nadier’s Nightblade (CMR) 136
1 Jeweled Lotus (CMR) 319
1 Arcane Signet (CMR) 297
1 Command Tower (CMR) 350
1 Hunted Horror (CLB) 758
1 Raise the Alarm (CMR) 41
1 Blood Artist (AVR) 86
1 Zulaport Cutthroat (BFZ) 126
1 Vito, Thorn of the Dusk Rose (M21) 127
1 Divine Arrow (IKO) 9
1 Mayhem Devil (WAR) 204
1 Judith, the Scourge Diva (RNA) 185
1 Kaya’s Ghostform (WAR) 94
SB: 1 Deadly Dispute''';

const _base = ForgeState(
  settings: ForgeSettings(
    outputDir: '/docs/proxyforge',
    skipUpscale: true,
    print: PrintSettings(
      paper: PaperSize.a4,
      backPreset: BackPreset.classic,
      backImagePath: '/cache/backs/classic.jpg',
    ),
  ),
  engine: EngineUnavailable(),
  cache: sampleCache,
);

final _collee = _base.copyWith(input: const PastedDecklist(_decklist));

final _erreur = _collee.copyWith(
  phase: ForgePhase.failed,
  failure: const ScryfallUnreachable(attempts: 3, timeoutSeconds: 30),
);

final _bytes = <String, Uint8List>{};

ImageProvider _thumb(Uri url) {
  final last = url.pathSegments.last;
  final file = File('$_imgDir/$last').existsSync() ? last : '2ed_162.jpg';
  return MemoryImage(
    _bytes.putIfAbsent(file, () => File('$_imgDir/$file').readAsBytesSync()),
  );
}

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
    final image = await boundary.toImage(pixelRatio: 2);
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

  for (final (label, size, top, bottom) in [
    ('390', const Size(390, 844), 94.0, 68.0),
    ('375', const Size(375, 667), 40.0, 0.0),
  ]) {
    for (final b in Brightness.values) {
      for (final (name, state, scroll) in [
        ('vide', _base, false),
        ('collee', _collee, false),
        ('collee-bas', _collee, true),
        ('erreur', _erreur, false),
      ]) {
        testWidgets('$name $label ${b.name}', (tester) async {
          tester.view.physicalSize = size * 2;
          tester.view.devicePixelRatio = 2;
          tester.view.padding = FakeViewPadding(top: top, bottom: bottom);
          tester.view.viewPadding = FakeViewPadding(top: top, bottom: bottom);
          addTearDown(tester.view.reset);
          final cubit = _MockCubit();
          whenListen(
            cubit,
            const Stream<ForgeState>.empty(),
            initialState: state,
          );
          final tokens = TokenPrintHarness(
            prefs: const TokenPrintPrefs(
              printer: SavedPrinter(id: 'a', name: 'GB03'),
            ),
          ).build();
          await tokens.start();
          await tester.pumpWidget(
            MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: forgeTheme(b).copyWith(platform: TargetPlatform.iOS),
              builder: (context, child) =>
                  RepaintBoundary(key: _key, child: child),
              home: MultiBlocProvider(
                providers: [
                  BlocProvider<ForgeCubit>.value(value: cubit),
                  BlocProvider<TokenPrintCubit>.value(value: tokens),
                ],
                child: const MobileShellPage(thumbnailImage: _thumb),
              ),
            ),
          );
          await tester.pump();
          await tester.tap(find.byKey(TokenPrintKeys.deckEntry));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          if (scroll) {
            await tester.drag(
              find.byKey(MobileKeys.webHeroTitle),
              const Offset(0, -2000),
            );
            await tester.pump(const Duration(milliseconds: 400));
          }
          expect(tester.takeException(), isNull);
          await _shoot(tester, '$name-$label-${b.name}');
        });
      }
    }
  }
}
