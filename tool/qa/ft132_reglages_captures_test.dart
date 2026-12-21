// FT-132 : captures des Réglages (organisation B), à poser à côté
// des écrans de la maquette refs/reglages-refonte (RB1 à RB16), sombre et
// clair, rendues par le moteur Flutter avec les polices embarquées : desktop
// en 960 × 680 comme la maquette, web large en 1280 × 800, téléphone et web
// étroit en 390 × 844. Hors suite : lancé
// à la main
// (`flutter test tool/qa/ft132_reglages_captures_test.dart [--dart-define=OUT=…]`),
// il écrit dans refs/reglages-refonte/apres/ (ou dans OUT).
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
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/settings_groups.dart';
import 'package:proxyforge/features/forge/presentation/widgets/corrected_image.dart';

import '../../test/support/forge_fakes.dart';
import '../../test/support/web_home_support.dart';

class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {}

const _desktop = Size(960, 680);
const _web = Size(1280, 800);
const _phone = Size(390, 844);
const _imgDir = 'refs/maquette/agrandir-img';
const _out = String.fromEnvironment(
  'OUT',
  defaultValue: 'refs/reglages-refonte/apres',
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

// Comme la maquette : A4, Massicot, fond perdu 1, recto-verso bord long, dos
// Officiel, couleur Personnalisé (+15, +25 %).
final _base = _state(
  (p) => p.copyWith(
    colorPreset: ColorPreset.custom,
    customMidtones: 15,
    customVibrance: 25,
  ),
);
final _silhouette = _state(
  (p) => p.copyWith(
    cutLayout: CutLayout.silhouette,
    colorPreset: ColorPreset.custom,
    customMidtones: 15,
    customVibrance: 25,
  ),
);
final _noMarks = _state(
  (p) => p.copyWith(
    cardMarks: CardMarks.none,
    colorPreset: ColorPreset.custom,
    customMidtones: 15,
    customVibrance: 25,
  ),
);

// RB2 : détail déplié, valeurs d'exemple de la maquette (5 mm, 0,25 mm).
final _detail = _state(
  (p) => p
      .copyWith(
        colorPreset: ColorPreset.custom,
        customMidtones: 15,
        customVibrance: 25,
      )
      .withCardMarkLength(5)
      .withCardMarkWidth(0.25),
);

/// R3 : captures où la ligne « Détail » est dépliée.
bool _unfold(String name) => name.contains('detail');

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

/// Déplie le détail des traits dès l'ouverture (même grisé, RB16), puis le
/// fait défiler en vue.
Future<void> _openDetail(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 400));
  await tester.ensureVisible(find.byKey(ForgeKeys.cardMarkWidthPlus));
  await tester.pump();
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

  final cases = <(String, ForgeState, SettingsGroup, bool)>[
    ('rb1-impression', _base, SettingsGroup.print, false),
    ('rb4-couleur', _base, SettingsGroup.color, false),
    ('rb5-recto-verso', _base, SettingsGroup.duplex, false),
    ('rb6-fichiers', _base, SettingsGroup.files, false),
    ('rb7-silhouette', _silhouette, SettingsGroup.print, false),
    ('rb12-cartes', _base, SettingsGroup.cards, false),
    ('rb13-langue', _base, SettingsGroup.language, false),
    ('rb16-traits-aucun', _noMarks, SettingsGroup.print, false),
    ('rb2-detail-traits', _detail, SettingsGroup.print, false),
    ('rb16-detail-traits-aucun', _noMarks, SettingsGroup.print, false),
    ('derive-web-detail-traits', _detail, SettingsGroup.print, true),
    ('derive-a-propos', _base, SettingsGroup.about, false),
    ('rb11-web-impression', _base, SettingsGroup.print, true),
    ('rb15-web-recto-verso', _base, SettingsGroup.duplex, true),
    ('derive-web-navigateur', _base, SettingsGroup.files, true),
  ];
  // R2 : téléphone et web étroit (390 × 844), premier niveau puis détail.
  final narrow = <(String, ForgeState, SettingsGroup?, bool)>[
    ('rb8-telephone-premier-niveau', _base, null, false),
    ('rb9-telephone-impression', _base, SettingsGroup.print, false),
    ('rb14-telephone-recto-verso', _base, SettingsGroup.duplex, false),
    ('derive-telephone-detail-traits', _detail, SettingsGroup.print, false),
    ('derive-web-etroit-detail-traits', _detail, SettingsGroup.print, true),
    ('derive-telephone-silhouette', _silhouette, SettingsGroup.print, false),
    ('derive-telephone-cartes', _base, SettingsGroup.cards, false),
    ('derive-telephone-couleur', _base, SettingsGroup.color, false),
    ('derive-telephone-langue', _base, SettingsGroup.language, false),
    ('derive-telephone-fichiers', _base, SettingsGroup.files, false),
    ('derive-telephone-a-propos', _base, SettingsGroup.about, false),
    ('rb10-web-etroit-premier-niveau', _base, null, true),
    ('derive-web-etroit-navigateur', _base, SettingsGroup.files, true),
  ];
  for (final b in Brightness.values) {
    for (final (name, state, group, web) in narrow) {
      testWidgets('$name ${b.name}', (tester) async {
        tester.view.physicalSize = _phone * 2;
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          (_) async => null,
        );
        CardMarkDetail.debugStartOpen = _unfold(name);
        addTearDown(() => CardMarkDetail.debugStartOpen = false);
        final cubit = _MockCubit();
        whenListen(
          cubit,
          const Stream<ForgeState>.empty(),
          initialState: state,
        );
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: forgeTheme(b).copyWith(platform: TargetPlatform.iOS),
            builder: (context, child) =>
                RepaintBoundary(key: _key, child: child),
            home: BlocProvider<ForgeCubit>.value(
              value: cubit,
              child: MobileForgePage(thumbnailImage: _thumb, isWeb: web),
            ),
          ),
        );
        await tester.pump();
        if (group != null) {
          await tester.tap(find.byKey(ForgeKeys.settingsGroup(group)));
          await tester.pump();
        }
        if (_unfold(name)) await _openDetail(tester);
        await _shoot(tester, '$name-${b.name}');
        expect(tester.takeException(), isNull);
      });
    }
  }

  for (final b in Brightness.values) {
    for (final (name, state, group, web) in cases) {
      testWidgets('$name ${b.name}', (tester) async {
        tester.view.physicalSize = (web ? _web : _desktop) * 2;
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          (_) async => null,
        );
        CardMarkDetail.debugStartOpen = _unfold(name);
        addTearDown(() => CardMarkDetail.debugStartOpen = false);
        final cubit = _MockCubit();
        whenListen(
          cubit,
          const Stream<ForgeState>.empty(),
          initialState: state,
        );
        when(() => cubit.loadRenderSample()).thenAnswer((_) async {});
        // La vignette « Après » se calcule hors de l'horloge factice : on la
        // met en cache avant de monter la page.
        if (group == SettingsGroup.color) {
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
              child: ForgePage(thumbnailImage: _thumb, isWeb: web),
            ),
          ),
        );
        if (group != SettingsGroup.print) {
          await tester.tap(find.byKey(ForgeKeys.settingsGroup(group)));
          await tester.pump();
        }
        if (_unfold(name)) await _openDetail(tester);
        await _shoot(tester, '$name-${b.name}');
        expect(tester.takeException(), isNull);
      });
    }
  }
}
