// FT-092 : captures de l'écran Repos desktop recomposé (R1, R2, X1, planche
// par découpe, moteur indisponible, phase Erreur), clair et sombre, rendues
// par le moteur Flutter avec les polices embarquées, dans la fenêtre de la
// maquette (960 × 680, barre de marque comprise). Hors suite : lancé à la
// main (`flutter test tool/qa/ft092_repos_captures_test.dart`), il écrit dans
// refs/maquette/qa/ft092/.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/engine_status.dart';
import 'package:proxyforge/features/forge/domain/models/forge_failure.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';

import '../../test/support/forge_fakes.dart';
import '../../test/support/web_home_support.dart';

class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {}

const _size = Size(960, 680);
const _out = 'refs/maquette/qa/ft092';
final _key = GlobalKey();

const _a4 = PrintSettings(paper: PaperSize.a4, bleed: Bleed.none);

ForgeState _state({
  PrintSettings print = _a4,
  String? text,
  EngineStatus engine = readyEngine,
}) => ForgeState(
  settings: ForgeSettings(outputDir: '/out', print: print),
  engine: engine,
  cache: sampleCache,
  input: text == null ? const NoDecklist() : PastedDecklist(text),
);

/// Deck de démo de la maquette (R2) : 23 cartes, ligne 20 non reconnue.
const _demo =
    '1 Kambal, Profiteering Mayor (OTJ) 211\n'
    '1 Baron Bertram Graywater (OTJ) 195\n'
    '4 Lightning Bolt (2ED) 162\n'
    '1 Valki, God of Lies (KHM) 114\n'
    '2 Adrix and Nev, Twincasters (C21) 336\n'
    '1 Nadier’s Nightblade (CMR) 136\n'
    '1 Jeweled Lotus (CMR) 319\n'
    '1 Arcane Signet (CMR) 297\n'
    '1 Command Tower (CMR) 350\n'
    '1 Hunted Horror (CLB) 758\n'
    '1 Raise the Alarm (CMR) 41\n'
    '1 Blood Artist (AVR) 86\n'
    '1 Zulaport Cutthroat (BFZ) 126\n'
    '1 Vito, Thorn of the Dusk Rose (M21) 127\n'
    '1 Divine Arrow (IKO) 9\n'
    '1 Mayhem Devil (WAR) 204\n'
    '1 Judith, the Scourge Diva (RNA) 185\n'
    '1 Kaya’s Ghostform (WAR) 94\n'
    '1 Slaughter Specialist (PMID) 122p\n'
    'SB: 1 Deadly Dispute';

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

  final shots = <(String, ForgeState)>[
    ('r1', _state()),
    ('r2', _state(text: _demo)),
    ('x1', _state(text: 'https://moxfield.com/decks/kambal-aristocrates')),
    ('defaut-a3', _state(print: const PrintSettings(), text: _demo)),
    (
      'presse-a4',
      _state(
        print: const PrintSettings(
          paper: PaperSize.a4,
          cutLayout: CutLayout.press,
        ),
      ),
    ),
    (
      'silhouette-a3',
      _state(print: const PrintSettings(cutLayout: CutLayout.silhouette)),
    ),
    ('moteur-indisponible', _state(engine: const EngineUnavailable())),
    (
      'erreur',
      _state(text: _demo).copyWith(
        phase: ForgePhase.failed,
        failure: const ScryfallUnreachable(attempts: 3, timeoutSeconds: 30),
      ),
    ),
  ];

  for (final b in Brightness.values) {
    for (final (name, state, size) in [
      for (final (name, state) in shots) (name, state, _size),
      // La fenêtre par défaut de l'app macOS.
      ('r2-800x600', _state(text: _demo), const Size(800, 600)),
    ]) {
      testWidgets('repos $name ${b.name}', (tester) async {
        tester.view.physicalSize = size * 2;
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);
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
                child: const ForgePage(isWeb: false),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 400));
        await tester.runAsync(() async {
          final boundary =
              _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: 2);
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          File('$_out/$name-${b.name}.png')
              .writeAsBytesSync(png!.buffer.asUint8List());
        });
      });
    }
  }
}
