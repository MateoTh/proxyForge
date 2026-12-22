// FT-137 L2 (AC-22) : captures de l'app à poser à côté des écrans ED de la
// maquette refs/editeur-dispositions (ED1 à ED12), rendues par le moteur
// Flutter avec les polices embarquées : desktop en 960 × 680 comme la
// maquette, web large en 1280 × 800, téléphone en 390 × 844. Hors suite :
// lancé à la main
// (`flutter test tool/qa/ft137_l2_captures_test.dart [--dart-define=OUT=…]`),
// il écrit dans refs/editeur-dispositions/captures-app/ (ou dans OUT).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/custom_layout.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/pdf_document.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_colors.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_text.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/done_view.dart';
import 'package:proxyforge/features/forge/presentation/widgets/layouts/layout_keys.dart';
import 'package:proxyforge/l10n/app_strings_fr.dart';

import '../../test/support/forge_fakes.dart';
import '../../test/support/web_home_support.dart';

class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => const {};
}

const _desktop = Size(960, 680);
const _web = Size(1280, 800);
const _phone = Size(390, 844);
const _imgDir = 'refs/maquette/agrandir-img';
const _out = String.fromEnvironment(
  'OUT',
  defaultValue: 'refs/editeur-dispositions/captures-app',
);

final _copie = CustomLayout.copyOf(
  CutLayout.guillotine,
  paper: PaperSize.a4,
  bleed: Bleed.mm1,
  id: 'copie',
  name: 'Massicot — copie',
);
final _coin = CustomLayout.copyOf(
  CutLayout.guillotine,
  paper: PaperSize.a4,
  bleed: Bleed.mm1,
  id: 'coin',
  name: 'Massicot sans le coin',
).toggleBlank((2, 2));
final _serree = CustomLayout.copyOf(
  CutLayout.silhouette,
  paper: PaperSize.a4,
  bleed: Bleed.mm1,
  id: 'serree',
  name: 'Silhouette serrée',
).withOffsetX(-0.05).withOffsetY(0.15);
final _us = CustomLayout.copyOf(
  CutLayout.guillotine,
  paper: PaperSize.letter,
  bleed: Bleed.mm1,
  id: 'us',
  name: 'Massicot US',
);
final _quatre = _copie
    .duplicate(id: 'quatre', name: 'Quatre colonnes')
    .withColumns(4)
    .withRows(3);
final _decale = _copie.duplicate(id: 'decale', name: 'Décalée').withOffsetX(4);
final _presse = CustomLayout.copyOf(
  CutLayout.press,
  paper: PaperSize.a4,
  bleed: Bleed.mm1,
  id: 'presse',
  name: 'Presse — copie',
);
final _hors = _serree.duplicate(id: 'hors', name: 'Hors repères').withGapX(10);
final _letterSil = CustomLayout.copyOf(
  CutLayout.silhouette,
  paper: PaperSize.letter,
  bleed: Bleed.mm1,
  id: 'sil-us',
  name: 'Silhouette US',
);

ForgeState _state({
  PaperSize paper = PaperSize.a4,
  String? active,
  String? editor,
  List<CustomLayout>? layouts,
  LayoutUndo? undo,
}) {
  var print = PrintSettings(
    paper: PaperSize.a4,
    layouts: layouts ?? [_coin, _serree],
  );
  if (active != null) print = print.withLayout(active);
  if (paper != PaperSize.a4) print = print.withPaper(paper);
  return ForgeState(
    settings: ForgeSettings(
      outputDir: '/Users/mateo/Documents/proxyforge',
      model: 'realesrgan-x4plus',
      print: print,
    ),
    engine: readyEngine,
    cache: sampleCache,
    settingsOpen: true,
    layoutEditor: editor,
    layoutUndo: undo,
  );
}

final _all = [_copie, _coin, _serree, _us, _quatre, _decale, _presse, _hors];

final _bytes = <String, List<int>>{};

ImageProvider _thumb(Uri url) {
  var file = url.isScheme('file')
      ? url.toFilePath()
      : '$_imgDir/${url.pathSegments.last}';
  // Une image hors maquette (exemple de l'accueil) : une carte de la maquette.
  if (!File(file).existsSync()) file = '$_imgDir/otj_211.jpg';
  return MemoryImage(
    Uint8List.fromList(
      _bytes.putIfAbsent(file, () => File(file).readAsBytesSync()),
    ),
  );
}

final _key = GlobalKey();

Future<void> _shoot(
  WidgetTester tester,
  String name, {
  bool images = true,
}) async {
  // Les images en miroir de FT-131 (BleedImage) ne se chargent pas sous
  // l'horloge factice : la planche (ED8) est capturée sans elles.
  for (var i = 0; i < (images ? 4 : 0); i++) {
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

Future<void> _pump(
  WidgetTester tester,
  ForgeState state,
  Brightness b, {
  Size size = _desktop,
  bool web = false,
  bool phone = false,
}) async {
  tester.view.physicalSize = size * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (_) async => null,
  );
  final cubit = _MockCubit();
  whenListen(cubit, const Stream<ForgeState>.empty(), initialState: state);
  when(() => cubit.loadRenderSample()).thenAnswer((_) async {});
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: forgeTheme(
        b,
      ).copyWith(platform: phone ? TargetPlatform.iOS : TargetPlatform.macOS),
      builder: (context, child) => RepaintBoundary(key: _key, child: child),
      home: BlocProvider<ForgeCubit>.value(
        value: cubit,
        child: phone
            ? MobileForgePage(thumbnailImage: _thumb, isWeb: web)
            : ForgePage(thumbnailImage: _thumb, isWeb: web),
      ),
    ),
  );
  await tester.pump();
}

Future<void> _hover(WidgetTester tester, Key key) async {
  final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
  await gesture.addPointer(location: Offset.zero);
  addTearDown(gesture.removePointer);
  await gesture.moveTo(tester.getCenter(find.byKey(key)));
  await tester.pump();
}

/// ED8 : la planche 1 d'un deck de 22 cartes en « Massicot sans le coin »,
/// dessinée par la planche de Terminé.
PrintPlan _plan22() {
  final pictures = [
    for (final f in Directory(_imgDir).listSync().whereType<File>())
      if (f.path.endsWith('.jpg') && !f.path.contains('small')) f.path,
  ]..sort();
  final entries = <DeckEntry>[];
  final resolved = <CardKey, ResolvedCard>{};
  final images = <(CardKey, FaceSide), String>{};
  for (var i = 0; i < 22; i++) {
    final key = CardKey('c-$i');
    resolved[key] = ResolvedCard(
      key: key,
      name: 'C$i',
      faces: [
        CardFace(side: FaceSide.front, imageUrl: Uri.parse('https://c/f.png')),
      ],
    );
    images[(key, FaceSide.front)] = File(pictures[i % pictures.length])
        .absolute
        .path;
    entries.add(DeckEntry(qty: 1, name: 'C$i', setCode: 'c', number: '$i'));
  }
  return const PrintPlanner().plan(
    entries: entries,
    resolved: resolved,
    images: images,
    settings: const PrintSettings(paper: PaperSize.a4)
        .saveLayout(_coin)
        .withLayout('coin'),
  );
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

  // (nom, état, geste avant la capture)
  final desktop = <(String, ForgeState, Future<void> Function(WidgetTester)?)>[
    ('ED1-liste', _state(), null),
    ('ED1b-perso-choisie', _state(active: 'coin'), null),
    (
      'ED11-letter-grisees',
      _state(paper: PaperSize.letter, layouts: [_coin, _serree, _us]),
      null,
    ),
    (
      'ED6d-fixe-survolee',
      _state(active: 'coin'),
      (t) => _hover(t, LayoutKeys.fixed(CutLayout.press)),
    ),
    (
      'ED2-creation',
      _state(),
      (t) async {
        await t.tap(find.byKey(LayoutKeys.newLayout));
        await t.pump(const Duration(milliseconds: 400));
      },
    ),
    (
      'ED6c-toast',
      _state(
        active: 'coin',
        layouts: [_coin],
        undo: LayoutUndo(layout: _serree, index: 1),
      ),
      (t) => t.pump(const Duration(milliseconds: 400)),
    ),
    ('ED3-editeur', _state(layouts: _all, editor: 'copie'), null),
    (
      'ED3b-champ-en-saisie',
      _state(layouts: _all, editor: 'copie'),
      (t) async {
        await t.tap(find.byKey(LayoutKeys.field(LayoutField.gapX)));
        await t.enterText(
          find.byKey(LayoutKeys.field(LayoutField.gapX)),
          '1,2',
        );
        await t.pump();
      },
    ),
    ('ED4-emplacement-vide', _state(layouts: _all, editor: 'coin'), null),
    ('ED5-erreur', _state(layouts: _all, editor: 'quatre'), null),
    ('ED5b-avertissement', _state(layouts: _all, editor: 'decale'), null),
    (
      'ED6-renommer',
      _state(layouts: _all, editor: 'coin'),
      (t) async {
        await t.tap(find.byKey(LayoutKeys.editorName));
        await t.pump();
      },
    ),
    (
      'ED6b-supprimer-en-cours',
      _state(layouts: _all, active: 'coin', editor: 'coin'),
      (t) async {
        await t.tap(find.byKey(LayoutKeys.editorDelete));
        await t.pump(const Duration(milliseconds: 400));
      },
    ),
    ('ED7-silhouette', _state(layouts: _all, editor: 'serree'), null),
    ('ED7b-hors-reperes', _state(layouts: _all, editor: 'hors'), null),
    // L3 (H5) : le toast après l'export du fichier de coupe.
    (
      'ED7c-toast-coupe',
      _state(
        layouts: _all,
        editor: 'serree',
      ).copyWith(cutFileNotice: CutFileNotice.saved),
      (t) => t.pump(const Duration(milliseconds: 400)),
    ),
    ('ED10-presse', _state(layouts: _all, editor: 'presse'), null),
    (
      'ED12-silhouette-letter',
      _state(paper: PaperSize.letter, layouts: [_letterSil], editor: 'sil-us'),
      null,
    ),
  ];

  for (final b in Brightness.values) {
    for (final (name, state, gesture) in desktop) {
      testWidgets('$name ${b.name}', (tester) async {
        await _pump(tester, state, b);
        if (gesture != null) await gesture(tester);
        await _shoot(tester, '$name-${b.name}');
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('ED3w-editeur-web-large ${b.name}', (tester) async {
      await _pump(
        tester,
        _state(layouts: _all, editor: 'coin'),
        b,
        size: _web,
        web: true,
      );
      await _shoot(tester, 'ED3w-editeur-web-large-${b.name}');
      expect(tester.takeException(), isNull);
    });

    testWidgets('ED9-telephone ${b.name}', (tester) async {
      await _pump(
        tester,
        _state(
          active: 'coin',
          layouts: [
            _coin,
            _serree,
            CustomLayout.copyOf(
              CutLayout.guillotine,
              paper: PaperSize.a3,
              bleed: Bleed.mm1,
              id: 'a3',
              name: 'Grande planche',
            ),
          ],
        ),
        b,
        size: _phone,
        phone: true,
      );
      await tester.tap(find.text('Impression').first);
      await tester.pump(const Duration(milliseconds: 400));
      await _shoot(tester, 'ED9-telephone-${b.name}');
      expect(tester.takeException(), isNull);
    });

    testWidgets('ED8-planche ${b.name}', (tester) async {
      tester.view.physicalSize = const Size(560, 640) * 2;
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final plan = _plan22();
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: forgeTheme(b),
          builder: (context, child) => RepaintBoundary(key: _key, child: child),
          home: Builder(
            builder: (context) => Scaffold(
              backgroundColor: ForgeColors.of(context).bg,
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 12,
                  children: [
                    Text(
                      '${plan.pages.length} planches · 22 cartes · '
                      '${plan.grid.perPage} cartes par planche',
                      style: ForgeText.mono(
                        ForgeSize.caption,
                        color: ForgeColors.of(context).fg3,
                      ),
                    ),
                    DoneSheet(
                      index: 0,
                      shortSide: 400,
                      sheet: DoneSheetRef(
                        pdfIndex: 0,
                        pageNumber: 1,
                        kind: PdfDocumentKind.single,
                        grid: plan.grid,
                        page: plan.pages.first,
                      ),
                      caption: const AppStringsFr().doneSheetCaption(
                        1,
                        PdfDocumentKind.single,
                      ),
                      layout: CutLayout.guillotine,
                      thumbnailImage: _thumb,
                      onOpen: () {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await _shoot(tester, 'ED8-planche-${b.name}', images: false);
      tester.takeException();
    });
  }
}
