// FT-100 : captures du panneau Réglages desktop (S1 à S5), sombre et clair,
// (FT-132 : les onglets sont devenus des groupes ; voir l'outil ft132),
// rendues par le moteur Flutter avec les polices embarquées, en 960 × 680
// comme la maquette. Hors suite : lancé à la main
// (`flutter test tool/qa/ft100_reglages_captures_test.dart [--dart-define=OUT=…]`),
// il écrit dans refs/maquette/qa/ft100/ (ou dans OUT).
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/color_correction.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/models/render_sample.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/settings_groups.dart';
import 'package:proxyforge/features/forge/presentation/widgets/corrected_image.dart';
import 'package:proxyforge/features/forge/presentation/widgets/settings_panel.dart';

import '../../test/support/forge_fakes.dart';
import '../../test/support/web_home_support.dart';

class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {}

const _size = Size(960, 680);
const _imgDir = 'refs/maquette/agrandir-img';
const _out = String.fromEnvironment(
  'OUT',
  defaultValue: 'refs/maquette/qa/ft100',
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
1 Zulaport Cutthroat (BFZ) 126''';

final _sample = RenderSample(
  key: const CardKey('otj-211'),
  name: 'Kambal, Profiteering Mayor',
  code: 'OTJ 211',
  thumbnailUrl: Uri.parse('https://c/normal/otj_211.jpg'),
  front: CardFace(
    side: FaceSide.front,
    imageUrl: Uri.parse('https://c/png/otj_211.png'),
  ),
);

ForgeState _state(
  PrintSettings Function(PrintSettings) edit, {
  CardLanguage language = CardLanguage.en,
}) {
  const base = ForgeState(
    settings: ForgeSettings(
      outputDir: '~/Documents/proxyforge',
      model: 'realesrgan-x4plus',
    ),
    engine: readyEngine,
    cache: sampleCache,
    settingsOpen: true,
    input: PastedDecklist(_decklist),
  );
  return base.copyWith(
    renderSample: RenderSampleReady(_sample),
    settings: base.settings.copyWith(
      preferredLanguage: language,
      print: edit(
        base.settings.print.copyWith(
          paper: PaperSize.a4,
          backPreset: BackPreset.classic,
          backImagePath: '/cache/backs/classic.jpg',
        ),
      ),
    ),
  );
}

final _s1 = _state((p) => p);
final _s2 = _state(
  (p) => p.copyWith(cutLayout: CutLayout.silhouette, cutMarks: CutMarks.none),
  language: CardLanguage.fr,
);
final _s3 = _state((p) => p);
final _s4 = _state(
  (p) => p.copyWith(
    colorPreset: ColorPreset.custom,
    customMidtones: 15,
    customVibrance: 25,
  ),
);
final _s5 = _state((p) => p);

final _bytes = <String, Uint8List>{};

ImageProvider _thumb(Uri url) {
  final last = url.pathSegments.last;
  final file = File('$_imgDir/$last').existsSync() ? last : 'otj_211.jpg';
  return MemoryImage(
    _bytes.putIfAbsent(file, () => File('$_imgDir/$file').readAsBytesSync()),
  );
}

final _key = GlobalKey();

Future<void> _shoot(WidgetTester tester, String name) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(() async {
      for (final e in find.byType(Image).evaluate()) {
        final image = (e.widget as Image).image;
        if (image is CorrectedImage) continue;
        await precacheImage(image, e);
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

  for (final b in Brightness.values) {
    for (final (name, state, tab) in [
      ('s1-deck-massicot', _s1, SettingsGroup.print),
      ('s1b-deck-bas', _s1, SettingsGroup.print),
      ('s2-deck-silhouette-fr', _s2, SettingsGroup.print),
      ('s2b-deck-silhouette-fr-bas', _s2, SettingsGroup.print),
      ('s3-rendu', _s3, SettingsGroup.color),
      ('s4-rendu-perso', _s4, SettingsGroup.color),
      ('s5-installation', _s5, SettingsGroup.files),
    ]) {
      testWidgets('$name ${b.name}', (tester) async {
        tester.view.physicalSize = _size * 2;
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        final cubit = _MockCubit();
        whenListen(
          cubit,
          const Stream<ForgeState>.empty(),
          initialState: state,
        );
        when(() => cubit.loadRenderSample()).thenAnswer((_) async {});
        // La vignette « Après » se calcule hors de l'horloge factice : on la
        // met en cache avant de monter la page.
        if (tab == SettingsGroup.color) {
          await tester.runAsync(() async {
            final done = Completer<void>();
            CorrectedImage(
                  _thumb(_sample.thumbnailUrl!),
                  state.settings.print.colorCorrection,
                )
                .resolve(ImageConfiguration.empty)
                .addListener(
                  ImageStreamListener(
                    (_, _) => done.isCompleted ? null : done.complete(),
                    onError: (_, _) =>
                        done.isCompleted ? null : done.complete(),
                  ),
                );
            await done.future.timeout(const Duration(seconds: 10));
          });
        }
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: forgeTheme(b).copyWith(platform: TargetPlatform.macOS),
            builder: (context, child) =>
                RepaintBoundary(key: _key, child: child),
            home: BlocProvider<ForgeCubit>.value(
              value: cubit,
              child: const ForgePage(thumbnailImage: _thumb, isWeb: false),
            ),
          ),
        );
        if (tab != SettingsGroup.print) {
          await tester.tap(find.byKey(ForgeKeys.settingsGroup(tab)));
          await tester.pump();
        }
        if (name.contains('-bas')) {
          await tester.drag(
            find.descendant(
              of: find.byType(SettingsPanel),
              matching: find.byType(SingleChildScrollView),
            ),
            const Offset(0, -1000),
          );
          await tester.pump();
        }
        await _shoot(tester, '$name-${b.name}');
      });
    }
  }
}
