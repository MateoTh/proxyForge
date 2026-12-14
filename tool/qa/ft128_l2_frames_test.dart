// FT-128 L2 : enregistrements du lot « retours de l'app » (MA5 à MA9),
// image par image à 60 i/s sur l'horloge des tests (durées exactes), dans la
// vraie page (desktop 1280 × 720 avec ForgePage, téléphone 390 × 844 avec
// MobileForgePage), sombre et clair, mouvement normal et « moins de
// mouvement ».
//
// Scénario, enchaîné : accueil, collage d'une decklist de plusieurs lignes
// (MA7, les chiffres roulent), puis une ligne non reconnue tapée (MA7,
// l'avis tremble ; filet en moins de mouvement) ; desktop : un fichier
// survole la carte decklist (MA9, deux cycles de respiration) ; En cours :
// des images arrivent, seules ou ensemble, la barre avance (MA5) ;
// Terminé : planches, coche, boutons (MA6) ; Aperçu : une action annulable,
// le bandeau monte et son filet se vide ~1,5 s, puis « Annuler » (MA8).
//
// Hors suite : lancé à la main
// (`flutter test tool/qa/ft128_l2_frames_test.dart`) ; il écrit les images
// dans `--dart-define=FRAMES=…` (par défaut build/ft128-frames-l2/) ; le
// script tool/qa/ft128_encode.sh en fait des MP4 :
// `sh tool/qa/ft128_encode.sh build/ft128-frames-l2 refs/micro-animations/qa/l2`.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bloc_test/bloc_test.dart';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/border_color.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_keys.dart';
import 'package:proxyforge/features/forge/presentation/motion/done_motion.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';

import '../../test/support/forge_fakes.dart';
import '../../test/support/web_home_support.dart';

class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => const {};
}

const _imgDir = 'refs/maquette/agrandir-img';
const _frames = String.fromEnvironment(
  'FRAMES',
  defaultValue: 'build/ft128-frames-l2',
);

/// Une image par 1/60 s.
const _frame = Duration(microseconds: 16667);

const _files = [
  'otj_211', 'otj_195', '2ed_162', 'khm_114', 'war_204', 'c21_336', //
  'cmr_136', 'cmr_319', 'cmr_297', 'cmr_350', 'cmr_41', 'iko_9', //
  'm21_127', 'mh3_275', 'rna_185', 'sta_42', 'war_94', 'avr_86', 'bfz_126',
];

final _images = <String, MemoryImage>{};

ImageProvider _thumb(Uri url) {
  final name = url.pathSegments.last.replaceAll('-', '_');
  return _images.putIfAbsent(name, () {
    final file = File('$_imgDir/$name');
    return MemoryImage(
      (file.existsSync() ? file : File('$_imgDir/2ed_162.jpg'))
          .readAsBytesSync(),
    );
  });
}

// --- Accueil (MA7) ---------------------------------------------------------

const _deck =
    '4 Lightning Bolt (2ED) 162\n'
    '2 Counterspell (7ED) 67\n'
    '1 Sol Ring (C21) 263\n'
    '1 Kambal, Profiteering Mayor (OTJ) 211\n'
    '1 Baron Bertram Graywater (OTJ) 195\n'
    '1 Valki, God of Lies (KHM) 114\n'
    '1 Jeweled Lotus (CMR) 319\n'
    '4 Swords to Plowshares\n'
    '1 Arcane Signet\n'
    '1 Command Tower\n'
    '8 Plains\n'
    '8 Mountain';

const _fault = 'SB: 1 Deadly Dispute';

ForgeState _base(bool phone) => phone
    ? const ForgeState(
        settings: ForgeSettings(outputDir: '/docs', skipUpscale: true),
        engine: readyEngine,
        cache: sampleCache,
      )
    : const ForgeState(
        settings: ForgeSettings(
          outputDir: '/out',
          model: 'upscayl-standard-4x',
        ),
        engine: readyEngine,
        cache: sampleCache,
      );

ForgeState _home(bool phone, String text) => _base(
  phone,
).copyWith(input: text.isEmpty ? const NoDecklist() : PastedDecklist(text));

// --- En cours (MA5) --------------------------------------------------------

StepProgress _step(ForgeStep step, StepStatus status, [String detail = '']) =>
    StepProgress(step: step, status: status, detail: detail);

ForgeState _running(bool phone, int downloaded, {int count = 12}) =>
    _base(phone).copyWith(
      phase: ForgePhase.running,
      input: const PastedDecklist('$_deck\n$_fault'),
      summary: const RunSummary(lineCount: 12, cardCount: 33),
      steps: [
        _step(ForgeStep.parse, StepStatus.done, '12 lignes, 33 cartes'),
        _step(ForgeStep.resolve, StepStatus.done),
        _step(ForgeStep.download, StepStatus.active),
        if (!phone) _step(ForgeStep.upscale, StepStatus.todo),
        _step(ForgeStep.pdf, StepStatus.todo),
      ],
      run: RunProgress(
        images: [
          for (var i = 0; i < count; i++)
            RunImage(
              name: 'Carte ${i + 1}',
              path: i < downloaded ? '/cache/${_files[i]}.jpg' : null,
            ),
        ],
        done: downloaded,
        total: count,
        fraction: downloaded / count,
        found: count,
        imageCount: count,
      ),
    );

// --- Terminé (MA6) ---------------------------------------------------------

const _a4 = PrintSettings(paper: PaperSize.a4, bleed: Bleed.none);

/// Un nouvel objet à chaque appel : la séquence ne se joue que pour un
/// résultat jamais montré.
ForgeOutcome _outcome() {
  final grid = PrintPlanner.grid(_a4.paper, _a4.bleed);
  return ForgeOutcome(
    pdfs: [
      PdfOutcome(
        path: '/out/deck-test.pdf',
        pageCount: 3,
        bytes: 8000000,
        paper: 'A4',
        duplexPages: 0,
        plan: PrintPlan(
          grid: grid,
          cardCount: 22,
          pages: [
            for (var sheet = 0; sheet < 3; sheet++)
              PrintPage(
                side: PageSide.front,
                cutMarks: const [],
                slots: [
                  for (var row = 0; row < grid.rows; row++)
                    for (var column = 0; column < grid.columns; column++)
                      () {
                        final i = sheet * 9 + row * 3 + column;
                        return PrintSlot(
                          column: column,
                          row: row,
                          tile: grid.tile(column, row),
                          card: grid.card(column, row),
                          imagePath: i < 22
                              ? '/cache/${_files[i % _files.length]}.jpg'
                              : null,
                          bleedColor: BorderColor.black,
                        );
                      }(),
                ],
              ),
          ],
        ),
      ),
    ],
  );
}

ForgeState _done(bool phone) => _base(phone).copyWith(
  settings: _base(phone).settings.copyWith(print: _a4),
  phase: ForgePhase.done,
  input: const PastedDecklist('$_deck\n$_fault'),
  summary: const RunSummary(lineCount: 12, cardCount: 22),
  outcome: _outcome(),
);

// --- Aperçu (MA8) ----------------------------------------------------------

PreviewCard _card(String set, String number, String name, {int qty = 1}) =>
    PreviewCard(
      key: CardKey('$set-$number'),
      originalKey: CardKey('$set-$number'),
      name: name,
      set: set,
      number: number,
      qty: qty,
      dfc: false,
      thumbnailUrl: Uri.parse('https://c/normal/$set-$number.jpg'),
      identity: 'O-$set$number',
    );

final _cards = [
  _card('otj', '211', 'Kambal, Profiteering Mayor'),
  _card('otj', '195', 'Baron Bertram Graywater'),
  _card('2ed', '162', 'Lightning Bolt', qty: 4),
  _card('khm', '114', 'Valki, God of Lies'),
  _card('cmr', '319', 'Jeweled Lotus'),
  _card('c21', '336', 'Sol Ring'),
];

PreviewState _preview({PreviewUndo? undo}) => PreviewState(
  summary: const RunSummary(lineCount: 6, cardCount: 9),
  cards: _cards,
  undo: undo,
);

ForgeState _previewState(bool phone, {PreviewUndo? undo}) =>
    _base(phone).copyWith(
      phase: ForgePhase.preview,
      input: const FileDecklist(name: 'deck-test.txt', text: '…'),
      preview: _preview(undo: undo),
    );

PreviewUndo get _undo => PreviewUndo(
  kind: PreviewUndoKind.appliedToAll,
  name: 'Lightning Bolt',
  qty: 4,
  code: 'CLB 758',
  previousText: '',
  previous: _preview(),
);

// --- Scénario --------------------------------------------------------------

enum _Act { state, dropEnter, dropExit, undoTap }

/// Les étapes : (nom, geste, état éventuel, durée filmée).
List<(String, _Act, ForgeState?, Duration)> _script(bool phone) {
  Duration ms(int v) => Duration(milliseconds: v);
  return [
    ('accueil', _Act.state, _home(phone, ''), ms(400)),
    ('collage', _Act.state, _home(phone, _deck), ms(1400)),
    ('entree', _Act.state, _home(phone, '$_deck\n'), ms(200)),
    ('fautive', _Act.state, _home(phone, '$_deck\n$_fault'), ms(900)),
    if (!phone) ...[
      ('survol', _Act.dropEnter, null, ms(2700)),
      ('sortie', _Act.dropExit, null, ms(500)),
    ],
    ('en-cours', _Act.state, _running(phone, 2), ms(500)),
    ('une', _Act.state, _running(phone, 3), ms(450)),
    ('trois', _Act.state, _running(phone, 6), ms(450)),
    ('une-encore', _Act.state, _running(phone, 7), ms(450)),
    ('deux', _Act.state, _running(phone, 9), ms(450)),
    ('fin', _Act.state, _running(phone, 12), ms(600)),
    ('termine', _Act.state, _done(phone), ms(1500)),
    ('apercu', _Act.state, _previewState(phone), ms(500)),
    ('action', _Act.state, _previewState(phone, undo: _undo), ms(1700)),
    ('annuler', _Act.undoTap, _previewState(phone), ms(700)),
  ];
}

final _boundary = GlobalKey();

DropTarget _target(WidgetTester tester) => tester.widget<DropTarget>(
  find.descendant(
    of: find.byKey(ForgeKeys.webDropTarget),
    matching: find.byType(DropTarget),
  ),
);

DropEventDetails _at(WidgetTester tester) {
  final center = tester.getCenter(find.byKey(ForgeKeys.webDropTarget));
  return DropEventDetails(localPosition: Offset.zero, globalPosition: center);
}

Future<void> _record(
  WidgetTester tester, {
  required String name,
  required bool phone,
  required Brightness brightness,
  required bool reduced,
}) async {
  // Outil de QA hors suite (comme un test) : la séquence de Terminé rejouée.
  // ignore: invalid_use_of_visible_for_testing_member
  DoneSequence.forgetShown();
  final size = phone ? const Size(390, 844) : const Size(1280, 720);
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  if (reduced) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(reduceMotion: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }
  final script = _script(phone);
  final states = StreamController<ForgeState>();
  addTearDown(states.close);
  final cubit = _MockCubit();
  whenListen(cubit, states.stream, initialState: script.first.$3!);
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: forgeTheme(
        brightness,
      ).copyWith(platform: phone ? TargetPlatform.iOS : TargetPlatform.macOS),
      builder: (context, child) =>
          RepaintBoundary(key: _boundary, child: child),
      home: BlocProvider<ForgeCubit>.value(
        value: cubit,
        child: phone
            ? MobileForgePage(
                thumbnailImage: _thumb,
                isWeb: false,
                onHome: () {},
              )
            : ForgePage(thumbnailImage: _thumb, isWeb: false),
      ),
    ),
  );
  // Toutes les images décodées avant de filmer.
  final context = tester.element(find.byType(MaterialApp));
  for (final f in _files) {
    _thumb(Uri.parse('https://c/normal/$f.jpg'));
  }
  for (final c in _cards) {
    _thumb(c.thumbnailUrl!);
  }
  await tester.runAsync(() async {
    for (final image in _images.values) {
      await precacheImage(image, context);
    }
  });
  await tester.pump(const Duration(milliseconds: 100));

  final dir = Directory('$_frames/$name')..createSync(recursive: true);
  for (final f in dir.listSync()) {
    f.deleteSync();
  }
  var n = 0;
  Future<void> film(Duration length) async {
    final count = (length.inMicroseconds / _frame.inMicroseconds).round();
    for (var i = 0; i < count; i++) {
      await tester.pump(_frame);
      await tester.runAsync(() async {
        final boundary =
            _boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await boundary.toImage();
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        File('${dir.path}/${(n++).toString().padLeft(4, '0')}.png')
            .writeAsBytesSync(png!.buffer.asUint8List());
      });
    }
  }

  var first = true;
  for (final (step, act, state, length) in script) {
    switch (act) {
      case _Act.dropEnter:
        _target(tester).onDragEntered!(_at(tester));
      case _Act.dropExit:
        _target(tester).onDragExited!(_at(tester));
      case _Act.undoTap:
        await tester.tap(
          find.byKey(phone ? MobileKeys.undoButton : ForgeKeys.undoButton),
        );
      case _Act.state:
        break;
    }
    if (state != null && !first) {
      states.add(state);
      // Le Cubit livre l'état (micro-tâche).
      await tester.pump(Duration.zero);
    }
    first = false;
    // À 1280 × 720, l'avis est sous le pli : la page défile jusqu'à lui
    // (comme le ferait l'utilisateur), sans attendre la fin du tremblement.
    if (step == 'fautive' && !phone) {
      final page = tester.state<ScrollableState>(
        find
            .ancestor(
              of: find.byKey(ForgeKeys.webDropTarget),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      page.position.jumpTo(page.position.maxScrollExtent);
    }
    await film(length);
  }
  expect(tester.takeException(), isNull);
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
  });

  for (final phone in [false, true]) {
    for (final b in Brightness.values) {
      for (final reduced in [false, true]) {
        final name =
            '${phone ? '390x844' : '1280x720'}-${b.name}'
            '${reduced ? '-moins-de-mouvement' : ''}';
        testWidgets('L2 $name', timeout: const Timeout(Duration(minutes: 20)), (
          tester,
        ) async {
          await _record(
            tester,
            name: name,
            phone: phone,
            brightness: b,
            reduced: reduced,
          );
        });
      }
    }
  }
}
