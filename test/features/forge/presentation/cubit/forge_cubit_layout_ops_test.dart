import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/custom_layout.dart';
import 'package:proxyforge/features/forge/domain/models/layout_source.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';

import '../../../../support/forge_fakes.dart';

/// FT-137 L2 (AC-13, AC-14, AC-17) : créer, dupliquer, choisir, enregistrer
/// et supprimer une disposition perso ; ouvrir et fermer l'éditeur.
void main() {
  late ForgeHarness h;

  setUp(() => h = ForgeHarness());

  final coin = CustomLayout.copyOf(
    CutLayout.guillotine,
    paper: PaperSize.a4,
    bleed: Bleed.mm1,
    id: 'a1',
    name: 'Massicot sans le coin',
  ).toggleBlank((2, 2));
  final serree = CustomLayout.copyOf(
    CutLayout.silhouette,
    paper: PaperSize.a4,
    bleed: Bleed.mm1,
    id: 'b2',
    name: 'Silhouette serrée',
  );

  ForgeState seeded({String? active = 'a1', PaperSize paper = PaperSize.a4}) {
    var print = PrintSettings(paper: PaperSize.a4)
        .saveLayout(coin)
        .saveLayout(serree);
    if (active != null) print = print.withLayout(active);
    if (paper != PaperSize.a4) print = print.withPaper(paper);
    final s = h.build().state;
    return s.copyWith(
      settingsOpen: true,
      settings: s.settings.copyWith(print: print),
    );
  }

  PrintSettings printOf(ForgeCubit c) => c.state.settings.print;

  group('AC-13 - créer', () {
    blocTest<ForgeCubit, ForgeState>(
      'copie d’une fixe : enregistrée, choisie, éditeur ouvert dessus',
      build: () => h.build(),
      seed: () => seeded(active: null),
      act: (c) => c.createLayout(
        const FixedLayoutSource(CutLayout.press),
        name: 'Presse — copie',
      ),
      verify: (c) {
        final p = printOf(c);
        expect(p.layouts, hasLength(3));
        final made = p.layouts.last;
        expect(made.name, 'Presse — copie');
        expect(made.kind, CutLayout.press);
        expect(made.paper, PaperSize.a4);
        expect(made.orientation, PageOrientation.landscape);
        expect(made.gapY, 24);
        expect(p.layoutId, made.id);
        expect(p.cutLayout, CutLayout.press);
        expect(c.state.layoutEditor, made.id);
        expect({for (final l in p.layouts) l.id}, hasLength(3));
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'copie d’une perso : mêmes valeurs, nouvel identifiant',
      build: () => h.build(),
      seed: seeded,
      act: (c) => c.createLayout(
        const CustomLayoutSource('a1'),
        name: 'Sans le coin bis',
      ),
      verify: (c) {
        final made = printOf(c).layouts.last;
        expect(made.id, isNot('a1'));
        expect(made.blanks, {(2, 2)});
        expect(made.gapX, coin.gapX);
        expect(c.state.layoutEditor, made.id);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'D4 : un nom pris est rendu unique (casse ignorée, fixes comprises)',
      build: () => h.build(),
      seed: seeded,
      act: (c) => c
        ..createLayout(
          const FixedLayoutSource(CutLayout.guillotine),
          name: 'massicot sans le coin',
        )
        ..createLayout(
          const FixedLayoutSource(CutLayout.guillotine),
          name: 'Massicot',
        ),
      verify: (c) {
        final names = [for (final l in printOf(c).layouts) l.name];
        expect(names, contains('massicot sans le coin 2'));
        expect(names, contains('Massicot 2'));
      },
    );
  });

  group('dupliquer', () {
    blocTest<ForgeCubit, ForgeState>(
      'une fixe : « Massicot — copie », éditeur ouvert',
      build: () => h.build(),
      seed: () => seeded(active: null),
      act: (c) =>
          c.duplicateLayout(const FixedLayoutSource(CutLayout.guillotine)),
      verify: (c) {
        final made = printOf(c).layouts.last;
        expect(made.name, 'Massicot — copie');
        expect(c.state.layoutEditor, made.id);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'deux fois : « — copie 2 »',
      build: () => h.build(),
      seed: () => seeded(active: null),
      act: (c) => c
        ..duplicateLayout(const FixedLayoutSource(CutLayout.guillotine))
        ..duplicateLayout(const FixedLayoutSource(CutLayout.guillotine)),
      verify: (c) => expect(printOf(c).layouts.last.name, 'Massicot — copie 2'),
    );

    blocTest<ForgeCubit, ForgeState>(
      'une perso grisée : copiée pour le papier en cours (supposition 10)',
      build: () => h.build(),
      seed: () => seeded(active: null, paper: PaperSize.letter),
      act: (c) => c.duplicateLayout(const CustomLayoutSource('a1')),
      verify: (c) {
        final made = printOf(c).layouts.last;
        expect(made.name, 'Massicot sans le coin — copie');
        expect(made.paper, PaperSize.letter);
        expect(made.blanks, {(2, 2)});
        expect(printOf(c).layoutId, made.id);
      },
    );
  });

  group('choisir', () {
    blocTest<ForgeCubit, ForgeState>(
      'une perso du papier : choisie, son type dans cutLayout',
      build: () => h.build(),
      seed: () => seeded(active: null),
      act: (c) => c.selectLayout('b2'),
      verify: (c) {
        expect(printOf(c).layoutId, 'b2');
        expect(printOf(c).cutLayout, CutLayout.silhouette);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'une perso d’un autre papier : rien ne change (grisée)',
      build: () => h.build(),
      seed: () => seeded(active: null, paper: PaperSize.letter),
      act: (c) => c.selectLayout('b2'),
      expect: () => const <ForgeState>[],
    );
  });

  group('AC-14 - éditeur', () {
    blocTest<ForgeCubit, ForgeState>(
      'ouvrir puis fermer',
      build: () => h.build(),
      seed: seeded,
      act: (c) => c
        ..openLayoutEditor('b2')
        ..closeLayoutEditor(),
      verify: (c) {
        expect(c.state.layoutEditor, isNull);
        expect(c.state.settingsOpen, isTrue);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'ouvrir une perso inconnue : rien',
      build: () => h.build(),
      seed: seeded,
      act: (c) => c.openLayoutEditor('zz'),
      expect: () => const <ForgeState>[],
    );

    blocTest<ForgeCubit, ForgeState>(
      'enregistrer : remplacée à sa place, éditeur toujours ouvert',
      build: () => h.build(),
      seed: () => seeded().copyWith(layoutEditor: 'a1'),
      act: (c) => c.saveLayout(coin.withName('Sans le coin').filled()),
      verify: (c) {
        final p = printOf(c);
        expect(p.layouts.first.name, 'Sans le coin');
        expect(p.layouts.first.blanks, isEmpty);
        expect(c.state.layoutEditor, 'a1');
      },
    );
  });

  group('AC-17 - supprimer', () {
    blocTest<ForgeCubit, ForgeState>(
      'la perso en cours : retour à Massicot, sans toast',
      build: () => h.build(),
      seed: () => seeded().copyWith(layoutEditor: 'a1'),
      act: (c) => c.deleteLayout('a1'),
      verify: (c) {
        final p = printOf(c);
        expect(p.layouts, [serree]);
        expect(p.layoutId, isNull);
        expect(p.cutLayout, CutLayout.guillotine);
        expect(c.state.layoutUndo, isNull);
        expect(c.state.layoutEditor, isNull);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'une autre : toast, « Annuler » la remet à sa place',
      build: () => h.build(),
      seed: seeded,
      act: (c) => c
        ..deleteLayout('b2')
        ..undoLayoutDelete(),
      verify: (c) {
        expect(printOf(c).layouts, [coin, serree]);
        expect(printOf(c).layoutId, 'a1');
        expect(c.state.layoutUndo, isNull);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'une autre : le toast nomme la perso, puis se ferme',
      build: () => h.build(),
      seed: seeded,
      act: (c) => c.deleteLayout('b2'),
      verify: (c) {
        expect(c.state.layoutUndo?.layout, serree);
        expect(c.state.layoutUndo?.index, 1);
        expect(printOf(c).layouts, [coin]);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'une autre : toast fermé sans « Annuler », la suppression reste',
      build: () => h.build(),
      seed: seeded,
      act: (c) => c
        ..deleteLayout('b2')
        ..dismissLayoutUndo(),
      verify: (c) {
        expect(c.state.layoutUndo, isNull);
        expect(printOf(c).layouts, [coin]);
      },
    );
  });
}
