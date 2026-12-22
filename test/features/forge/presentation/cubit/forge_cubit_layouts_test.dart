import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/custom_layout.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';

import '../../../../support/forge_fakes.dart';

/// FT-137 L1 (AC-8, Q13) : le cubit passe par la résolution du domaine —
/// changer de papier ou choisir une fixe oublie la perso choisie.
void main() {
  late ForgeHarness h;

  setUp(() => h = ForgeHarness());

  final serree = CustomLayout.copyOf(
    CutLayout.silhouette,
    paper: PaperSize.a4,
    bleed: Bleed.mm1,
    id: 'b2',
    name: 'Silhouette serrée',
  );

  ForgeState seeded() => h.build().state.copyWith(
    settings: h.build().state.settings.copyWith(
      print: const PrintSettings(paper: PaperSize.a4)
          .saveLayout(serree)
          .withLayout('b2'),
    ),
  );

  blocTest<ForgeCubit, ForgeState>(
    'Q13 - changer de papier : la fixe du même type, la perso reste listée',
    build: () => h.build(),
    seed: seeded,
    act: (c) => c.setPaper(PaperSize.letter),
    verify: (c) {
      final p = c.state.settings.print;
      expect(p.paper, PaperSize.letter);
      expect(p.layoutId, isNull);
      expect(p.cutLayout, CutLayout.silhouette);
      expect(p.layouts, [serree]);
    },
  );

  blocTest<ForgeCubit, ForgeState>(
    'choisir une fixe oublie la perso',
    build: () => h.build(),
    seed: seeded,
    act: (c) => c.setCutLayout(CutLayout.guillotine),
    verify: (c) {
      expect(c.state.settings.print.layoutId, isNull);
      expect(c.state.settings.print.cutLayout, CutLayout.guillotine);
    },
  );
}
