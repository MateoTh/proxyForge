import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/pdf_result.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';

import '../../../../support/forge_fakes.dart';

/// FT-046 AC-1 : le plan d'impression porté par `PdfCompleted` est rangé dans
/// `PdfOutcome.plan` (vignettes mobiles), sans toucher à l'égalité des
/// événements ni des sorties.
void main() {
  late ForgeHarness h;

  setUp(() => h = ForgeHarness());

  final plan = PrintPlan(
    grid: PrintPlanner.grid(PaperSize.a4, Bleed.none),
    pages: const [
      PrintPage(side: PageSide.front, slots: [], cutMarks: []),
      PrintPage(side: PageSide.back, slots: [], cutMarks: []),
    ],
    cardCount: 9,
    duplexPageCount: 2,
  );

  blocTest<ForgeCubit, ForgeState>(
    'AC-1 - PdfCompleted.plan lands in PdfOutcome.plan',
    build: () => h.build(),
    act: (c) async {
      await c.start();
      c.pasteText('1 Sol Ring (C21) 263');
      c.setOutput(OutputKind.pdf);
      await c.forge();
      h.pipeline.emit(
        PdfCompleted(
          documents: [
            PdfResult(
              path: '/out/decklist.pdf',
              pageCount: 2,
              bytes: 1000,
              duplexPages: 2,
              plan: plan,
            ),
          ],
        ),
      );
    },
    verify: (c) {
      expect(c.state.phase, ForgePhase.done);
      expect(c.state.outcome?.pdf?.plan, plan);
    },
  );

  test('AC-1 - plan is not part of PdfCompleted equality', () {
    final withPlan = PdfCompleted(
      documents: [
        PdfResult(
          path: '/out/decklist.pdf',
          pageCount: 2,
          bytes: 1000,
          duplexPages: 2,
          plan: plan,
        ),
      ],
    );
    const withoutPlan = PdfCompleted(
      documents: [
        PdfResult(
          path: '/out/decklist.pdf',
          pageCount: 2,
          bytes: 1000,
          duplexPages: 2,
        ),
      ],
    );

    expect(withPlan, withoutPlan);
  });
}
