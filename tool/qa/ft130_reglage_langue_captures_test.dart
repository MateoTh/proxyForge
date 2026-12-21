// FT-130 : captures du réglage « Langue de l'app » — onglet Installation
// (desktop), onglet Ce navigateur (web large), Réglages du téléphone et du
// web étroit (bas de la liste, puis la feuille de choix), sombre et clair,
// rendues par le moteur Flutter avec les polices embarquées. Hors suite :
// lancé à la main
// (`flutter test tool/qa/ft130_reglage_langue_captures_test.dart [--dart-define=OUT=…]`),
// il écrit dans refs/langue-affichage/qa/ (ou dans OUT).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/models/cache_stats.dart';
import 'package:proxyforge/features/forge/domain/models/display_language.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/widgets/settings_groups.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/settings_panel.dart';
import 'package:proxyforge/l10n/app_strings.dart';
import 'package:proxyforge/l10n/app_strings_scope.dart';

import '../../test/support/forge_fakes.dart';
import '../../test/support/web_home_support.dart';

class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {}

const _desktop = Size(960, 680);
const _phone = Size(390, 844);
const _out = String.fromEnvironment(
  'OUT',
  defaultValue: 'refs/langue-affichage/qa',
);

/// `--dart-define=LANG=en` : captures en anglais (QA de L0).
const _lang = String.fromEnvironment('LANG', defaultValue: 'fr');

/// Le libellé de la ligne, s'il existe (prototype « après », puis L0).
const _rowLabel = _lang == 'en' ? 'App language' : 'Langue de l’app';

const _state = ForgeState(
  settings: ForgeSettings(
    outputDir: '~/Documents/proxyforge',
    model: 'upscayl-standard-4x',
    print: PrintSettings(
      paper: PaperSize.a4,
      bleed: Bleed.mm1,
      duplex: Duplex.longEdge,
      backPreset: BackPreset.classic,
    ),
  ),
  engine: readyEngine,
  cache: CacheStats(path: '/c', bytes: 312000000, imageCount: 412),
  settingsOpen: true,
  input: PastedDecklist('1 Sol Ring (C21) 263'),
);

ImageProvider _thumb(Uri url) => MemoryImage(
  File('refs/maquette/agrandir-img/otj_211.jpg').readAsBytesSync(),
);

final _key = GlobalKey();

Future<void> _shoot(WidgetTester tester, String name) async {
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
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

Future<_MockCubit> _mount(
  WidgetTester tester,
  Brightness b, {
  required bool phone,
  required bool web,
}) async {
  tester.view.physicalSize = (phone ? _phone : _desktop) * 2;
  tester.view.devicePixelRatio = 2;
  if (phone && !web) {
    tester.view.padding = const FakeViewPadding(top: 94, bottom: 68);
    tester.view.viewPadding = const FakeViewPadding(top: 94, bottom: 68);
  }
  addTearDown(tester.view.reset);
  final cubit = _MockCubit();
  whenListen(cubit, const Stream<ForgeState>.empty(), initialState: _state);
  when(() => cubit.loadRenderSample()).thenAnswer((_) async {});
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: forgeTheme(
        b,
      ).copyWith(platform: phone ? TargetPlatform.iOS : TargetPlatform.macOS),
      builder: (context, child) => RepaintBoundary(
        key: _key,
        child: AppStringsScope(
          strings: AppStrings.forLanguage(
            DisplayLanguage.fromCode(_lang) ?? DisplayLanguage.fr,
          ),
          child: child!,
        ),
      ),
      home: BlocProvider<ForgeCubit>.value(
        value: cubit,
        child: phone
            ? MobileForgePage(thumbnailImage: _thumb, isWeb: web, onHome: () {})
            : ForgePage(thumbnailImage: _thumb, isWeb: web),
      ),
    ),
  );
  await tester.pump();
  return cubit;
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
    for (final (name, web) in [
      ('d1-installation', false),
      ('w1-ce-navigateur', true),
    ]) {
      testWidgets('$name ${b.name}', (tester) async {
        await _mount(tester, b, phone: false, web: web);
        await tester.tap(
          find.byKey(ForgeKeys.settingsGroup(SettingsGroup.language)),
        );
        await tester.pump();
        expect(find.byType(SettingsPanel), findsOneWidget);
        await _shoot(tester, '$name-${b.name}');
      });
    }

    for (final (name, web) in [
      ('m1-reglages', false),
      ('n1-web-etroit-reglages', true),
    ]) {
      testWidgets('$name ${b.name}', (tester) async {
        await _mount(tester, b, phone: true, web: web);
        await tester.drag(
          find.byType(SingleChildScrollView).last,
          const Offset(0, -2000),
        );
        await tester.pump();
        await _shoot(tester, '$name-bas-${b.name}');
        final row = find.text(_rowLabel);
        if (row.evaluate().isEmpty) return;
        await tester.tap(row);
        await tester.pumpAndSettle();
        await _shoot(tester, '$name-feuille-${b.name}');
      });
    }
  }
}
