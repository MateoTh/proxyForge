import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';

import '../../../../support/forge_fakes.dart';

/// EN-001 AC-3 : partage du PDF produit et de la decklist réécrite via le
/// port `Sharer` (mobile) ; no-op sans port (desktop).
void main() {
  const deck = '1 Sol Ring (C21) 263';
  late ForgeHarness h;

  setUp(() {
    h = ForgeHarness();
    when(() => h.sharer.shareFile(any())).thenAnswer((_) async {});
    when(() => h.sharer.shareText(any())).thenAnswer((_) async {});
  });

  /// Run terminé avec un PDF d'une page.
  Future<void> finishWithPdf(ForgeCubit c) async {
    await c.start();
    c.pasteText(deck);
    c.setOutput(OutputKind.pdf);
    await c.forge();
    h.pipeline.emit(
      const PdfCompleted(
        path: '/out/decklist.pdf',
        pageCount: 1,
        bytes: 1000,
        duplexPages: 0,
        fill: null,
      ),
    );
  }

  group('EN-001 AC-3 — sharePdf', () {
    blocTest<ForgeCubit, ForgeState>(
      'AC-3 - sharePdf shares the produced PDF path',
      build: () => h.build(sharer: h.sharer),
      act: (c) async {
        await finishWithPdf(c);
        await c.sharePdf();
      },
      verify: (_) {
        verify(() => h.sharer.shareFile('/out/decklist.pdf')).called(1);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-3 - sharePdf does nothing without a PDF',
      build: () => h.build(sharer: h.sharer),
      act: (c) async {
        await c.start();
        await c.sharePdf();
      },
      verify: (_) {
        verifyNever(() => h.sharer.shareFile(any()));
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-3 - sharePdf is a no-op without a sharer (desktop)',
      build: () => h.build(),
      act: (c) async {
        await finishWithPdf(c);
        await c.sharePdf();
      },
      verify: (c) {
        expect(c.state.phase, ForgePhase.done);
      },
    );
  });

  group('EN-001 AC-3 — shareDecklist', () {
    blocTest<ForgeCubit, ForgeState>(
      'AC-3 - shareDecklist shares the current (rewritten) decklist text',
      build: () => h.build(sharer: h.sharer),
      act: (c) async {
        await c.start();
        c.pasteText(deck);
        await c.shareDecklist();
      },
      verify: (_) {
        verify(() => h.sharer.shareText(deck)).called(1);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-3 - shareDecklist does nothing when the decklist is empty',
      build: () => h.build(sharer: h.sharer),
      act: (c) async {
        await c.start();
        await c.shareDecklist();
      },
      verify: (_) {
        verifyNever(() => h.sharer.shareText(any()));
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-3 - shareDecklist is a no-op without a sharer (desktop)',
      build: () => h.build(),
      act: (c) async {
        await c.start();
        c.pasteText(deck);
        await c.shareDecklist();
      },
      verify: (c) {
        expect(c.state.hasDecklist, isTrue);
      },
    );
  });
}
