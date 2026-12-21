import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';

import 'print_planner_test.dart'
    show deck, images, planner, a4Simplex, vertical;

/// FT-132 R3 (AC-14, AC-15) : le plan trace les traits aux cartes avec leur
/// détail (placement, longueur, épaisseur, couleur), indépendamment des
/// traits de coupe.
void main() {
  PrintPlan run(PrintSettings settings) {
    final (entries, resolved) = deck(1);
    return planner.plan(
      entries: entries,
      resolved: resolved,
      images: images(resolved.values),
      settings: settings,
    );
  }

  double length(CutSegment s) =>
      vertical(s) ? (s.to.y - s.from.y).abs() : (s.to.x - s.from.x).abs();

  group('FT-132 AC-14 — détail des traits', () {
    test('defaults: 2,5 mm straight marks, outside, 0,1 mm, black', () {
      final page = run(a4Simplex).pages.single;
      expect(page.cornerMarks, hasLength(8));
      expect(page.cornerMarks.map(length), everyElement(closeTo(2.5, 1e-9)));
      expect(page.cornerStyle, const CornerMarkStyle());
      expect(page.cornerStyle.placement, CardMarkPlacement.outside);
      expect(page.cornerStyle.widthMm, 0.1);
      expect(page.cornerStyle.color, CardMarkColor.black);
    });

    test('the length drives straight marks and rounded tails', () {
      final straight = run(a4Simplex.copyWith(cardMarkLength: 4)).pages.single;
      expect(straight.cornerMarks.map(length), everyElement(closeTo(4, 1e-9)));
      final rounded = run(
        a4Simplex.copyWith(cardMarks: CardMarks.rounded, cardMarkLength: 1.5),
      ).pages.single;
      expect(rounded.cornerArcs, hasLength(4));
      expect(rounded.cornerMarks.map(length), everyElement(closeTo(1.5, 1e-9)));
      final longer = run(
        a4Simplex.copyWith(cardMarks: CardMarks.rounded, cardMarkLength: 3),
      ).pages.single;
      expect(longer.cornerMarks.map(length), everyElement(closeTo(3, 1e-9)));
    });

    test('placement, width and color reach the page', () {
      final page = run(
        a4Simplex.copyWith(
          cardMarkPlacement: CardMarkPlacement.inside,
          cardMarkWidth: 0.25,
          cardMarkColor: CardMarkColor.white,
        ),
      ).pages.single;
      expect(
        page.cornerStyle,
        const CornerMarkStyle(
          placement: CardMarkPlacement.inside,
          widthMm: 0.25,
          color: CardMarkColor.white,
        ),
      );
    });
  });

  group('FT-132 AC-15 — indépendants des traits de coupe (E2)', () {
    test('without cut marks, the corner marks stay', () {
      final page = run(a4Simplex.copyWith(cutMarks: CutMarks.none))
          .pages
          .single;
      expect(page.cornerMarks, hasLength(8));
      final rounded = run(
        a4Simplex.copyWith(
          cutMarks: CutMarks.none,
          cardMarks: CardMarks.rounded,
        ),
      ).pages.single;
      expect(rounded.cornerArcs, hasLength(4));
    });

    test('Silhouette still drops them (E1)', () {
      final page = run(a4Simplex.copyWith(cutLayout: CutLayout.silhouette))
          .pages
          .first;
      expect(page.cornerMarks, isEmpty);
      expect(page.cornerArcs, isEmpty);
    });

    test('the calibration sheet follows the same rule', () {
      final plan = planner.calibrationPlan(
        a4Simplex.copyWith(cutMarks: CutMarks.none),
      );
      expect(plan.pages.first.cornerMarks, isNotEmpty);
      expect(plan.pages.last.cornerMarks, isEmpty, reason: 'jamais au verso');
    });
  });
}
