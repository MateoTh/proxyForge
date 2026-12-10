import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';

import '../../../../support/forge_fakes.dart';

import 'package:proxyforge/features/forge/domain/game/game_id.dart';

void main() {
  late ForgeHarness h;

  setUp(() => h = ForgeHarness());

  group('EN-004 AC-2 — lecture au démarrage', () {
    blocTest<ForgeCubit, ForgeState>(
      'Saved settings replace the initial ones; the built-in back is rebuilt',
      build: () {
        h.settings.saved = const ForgeSettings(
          outputDir: '/Users/me/Proxys',
          model: 'realesrgan-x4plus-anime',
          print: PrintSettings(
            paper: PaperSize.letter,
            backImagePath: '/stale/classic.jpg',
            backPreset: BackPreset.classic,
          ),
        );
        return h.build();
      },
      act: (c) => c.start(),
      verify: (c) {
        final s = c.state.settings;
        expect(s.outputDir, '/Users/me/Proxys');
        expect(s.print.paper, PaperSize.letter);
        expect(s.model, 'realesrgan-x4plus-anime');
        expect(s.print.backPreset, BackPreset.classic);
        expect(s.print.backImagePath, '/cache/backs/classic.jpg');
        verify(
          () => h.backs.materialize(BackPreset.classic, game: GameId.magic),
        ).called(1);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'A model the engine no longer has falls back to the default',
      build: () {
        h.settings.saved = const ForgeSettings(
          outputDir: '/out',
          model: 'gone-model',
        );
        return h.build();
      },
      act: (c) => c.start(),
      verify: (c) => expect(c.state.settings.model, 'realesrgan-x4plus'),
    );

    blocTest<ForgeCubit, ForgeState>(
      'Nothing saved keeps the initial settings',
      build: () => h.build(),
      act: (c) => c.start(),
      verify: (c) {
        expect(c.state.settings.outputDir, initialSettings.outputDir);
        expect(c.state.settings.print, initialSettings.print);
      },
    );
  });

  group('EN-004 AC-3 — écriture à chaque changement', () {
    blocTest<ForgeCubit, ForgeState>(
      'Choosing a paper saves the new settings once',
      build: () => h.build(),
      act: (c) async {
        await c.start();
        h.settings.writes.clear();
        c.setPaper(PaperSize.a4);
        await Future<void>.delayed(Duration.zero);
      },
      verify: (c) {
        expect(h.settings.writes, hasLength(1));
        expect(h.settings.writes.single.print.paper, PaperSize.a4);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'A change that is not a setting writes nothing',
      build: () => h.build(),
      act: (c) async {
        await c.start();
        h.settings.writes.clear();
        c.pasteText('4 Lightning Bolt');
        c.openSettings();
        await Future<void>.delayed(Duration.zero);
      },
      verify: (c) => expect(h.settings.writes, isEmpty),
    );

    blocTest<ForgeCubit, ForgeState>(
      'A write error never surfaces',
      build: () {
        h.settings.error = StateError('disque plein');
        return h.build();
      },
      act: (c) async {
        await c.start();
        c.setPaper(PaperSize.a4);
        await Future<void>.delayed(Duration.zero);
      },
      verify: (c) => expect(c.state.settings.print.paper, PaperSize.a4),
      errors: () => isEmpty,
    );
  });
}
