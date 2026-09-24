import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/color_correction.dart';
import 'package:proxyforge/features/forge/domain/models/border_color.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/models/related_part.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';

CardFace face(FaceSide side) =>
    CardFace(side: side, imageUrl: Uri.parse('https://c/${side.name}.png'));

void main() {
  const vivid = ColorCorrection(midtones: 15, vibrance: 25);

  group('PrintSettings — colour preset (FT-060 AC-2)', () {
    test('Defaults to Neutral: the correction is the identity', () {
      const s = PrintSettings();
      expect(s.colorPreset, ColorPreset.neutral);
      expect(s.colorCorrection, ColorCorrection.neutral);
    });

    test('Fixed presets drive the correction', () {
      expect(
        const PrintSettings(colorPreset: ColorPreset.vivid).colorCorrection,
        vivid,
      );
    });

    test('Switching to Custom starts from the preset shown', () {
      final s = const PrintSettings(colorPreset: ColorPreset.vivid)
          .withColorPreset(ColorPreset.custom);
      expect(s.colorPreset, ColorPreset.custom);
      expect(s.customMidtones, 15);
      expect(s.customVibrance, 25);
      expect(s.colorCorrection, vivid);
    });

    test('Custom values survive a round trip through a preset', () {
      final s = const PrintSettings(
        colorPreset: ColorPreset.custom,
        customMidtones: 20,
        customVibrance: 15,
      ).withColorPreset(ColorPreset.bright).withColorPreset(ColorPreset.custom);
      expect(s.customMidtones, 20);
      expect(s.customVibrance, 15);
    });

    test('Custom values are clamped and stepped', () {
      final s = const PrintSettings(colorPreset: ColorPreset.custom)
          .withCustomColor(midtones: 33, vibrance: 12);
      expect(s.customMidtones, 30);
      expect(s.customVibrance, 10);
    });
  });

  group('PrintPlanner — colour on image slots (FT-060 AC-3)', () {
    test('Every slot with an image carries the chosen correction', () {
      final bolt = ResolvedCard(
        key: const CardKey('2ed-162'),
        name: 'Lightning Bolt',
        faces: [face(FaceSide.front)],
      );
      final token = ResolvedCard(
        key: const CardKey('totj-4'),
        name: 'Treasure',
        faces: [face(FaceSide.front)],
        kind: CardKind.token,
      );
      final plan = const PrintPlanner().plan(
        entries: const [
          DeckEntry(
            qty: 2,
            name: 'Lightning Bolt',
            setCode: '2ed',
            number: '162',
          ),
          DeckEntry(qty: 1, name: 'Treasure', setCode: 'totj', number: '4'),
        ],
        resolved: {bolt.key: bolt, token.key: token},
        images: {
          (bolt.key, FaceSide.front): '/i/bolt.png',
          (token.key, FaceSide.front): '/i/token.png',
        },
        settings: const PrintSettings(
          paper: PaperSize.a4,
          colorPreset: ColorPreset.bright,
          backImagePath: '/i/back.jpg',
        ),
      );
      final slots = [for (final p in plan.pages) ...p.slots];
      final withImage = slots.where((s) => s.imagePath != null).toList();
      expect(withImage, hasLength(6), reason: '3 rectos + 3 dos');
      for (final s in withImage) {
        expect(s.color, ColorPreset.bright.fixed);
      }
    });

    test('Neutral slots default to the identity', () {
      const slot = PrintSlot(
        column: 0,
        row: 0,
        tile: RectMm(0, 0, 63, 88),
        card: RectMm(0, 0, 63, 88),
        imagePath: '/x.png',
        bleedColor: BorderColor.black,
      );
      expect(slot.color, ColorCorrection.neutral);
    });
  });

  group('PrintPlanner.colorSheetPlan — FT-060 AC-8', () {
    PrintPlan sheet(PrintSettings settings) =>
        const PrintPlanner().colorSheetPlan(
          settings,
          imagePath: '/i/kambal.png',
          border: BorderColor.black,
          title: 'Kambal, Profiteering Mayor · OTJ 211',
        );

    List<String> texts(PrintPlan plan) => [
      for (final t in plan.pages.single.texts) t.text,
    ];

    test('Three cards outside Custom, A4 landscape, no bleed nor marks', () {
      final plan = sheet(
        const PrintSettings(
          paper: PaperSize.a4,
          colorPreset: ColorPreset.vivid,
        ),
      );
      expect(PrintPlanner.colorSheetFileName, 'proxyforge-planche-couleur.pdf');
      expect(plan.pages, hasLength(1));
      expect(plan.grid.pageWidth, 297);
      expect(plan.grid.pageHeight, 210);
      expect(plan.grid.orientation, PageOrientation.landscape);
      expect(plan.grid.bleed, 0);
      final page = plan.pages.single;
      expect(page.cutMarks, isEmpty);
      expect(page.cornerMarks, isEmpty);
      expect(page.cornerArcs, isEmpty);
      expect(page.label, isNull);
      expect(page.slots, hasLength(3));
      expect(
        [for (final s in page.slots) s.color],
        [
          ColorCorrection.neutral,
          ColorPreset.bright.fixed,
          ColorPreset.vivid.fixed,
        ],
      );
      for (final s in page.slots) {
        expect(s.card.width, 63);
        expect(s.card.height, 88);
        expect(s.tile, s.card);
        expect(s.imagePath, '/i/kambal.png');
      }
      expect(
        texts(plan),
        containsAll(<String>[
          'proxyforge — Planche couleur',
          'Kambal, Profiteering Mayor · OTJ 211',
          'A4 paysage · imprimer à 100 %, sans mise à l’échelle',
          'COULEUR D’IMPRESSION — même carte, taille réelle 63 × 88 mm',
          'Neutre  0 · 0 %',
          'Lumineux  +15 · +10 %',
          'Vif  +15 · +25 %',
          'Plastifiez avant de comparer : la plastification assombrit les '
              'tons moyens.',
        ]),
      );
      expect(texts(plan).any((t) => t.startsWith('Actuel')), isFalse);
    });

    test('Four cards in Custom: the last one is "Actuel"', () {
      final plan = sheet(
        const PrintSettings(
          paper: PaperSize.letter,
          colorPreset: ColorPreset.custom,
          customMidtones: 20,
          customVibrance: 15,
        ),
      );
      final slots = plan.pages.single.slots;
      expect(slots, hasLength(4));
      expect(
        slots.last.color,
        const ColorCorrection(midtones: 20, vibrance: 15),
      );
      expect(texts(plan), contains('Actuel  +20 · +15 %'));
      expect(plan.grid.pageWidth, closeTo(279.4, 1e-9));
    });

    test('Cards are centred as a block with the documented gap', () {
      for (final (paper, n, gap) in [
        (PaperSize.a4, 4, 10.0),
        (PaperSize.a3, 4, 10.0),
        (PaperSize.tabloid, 3, 10.0),
        (PaperSize.letter, 4, (279.4 - 14 - 4 * 63) / 3),
      ]) {
        final plan = sheet(
          PrintSettings(
            paper: paper,
            colorPreset: n == 4 ? ColorPreset.custom : ColorPreset.neutral,
          ),
        );
        final cards = [for (final s in plan.pages.single.slots) s.card];
        final w = plan.grid.pageWidth;
        expect(cards, hasLength(n), reason: paper.label);
        for (var i = 1; i < n; i++) {
          expect(
            cards[i].x - cards[i - 1].right,
            closeTo(gap, 1e-9),
            reason: paper.label,
          );
        }
        final left = cards.first.x;
        final right = w - cards.last.right;
        expect(left, closeTo(right, 1e-9), reason: paper.label);
        expect(left, greaterThanOrEqualTo(7 - 1e-9), reason: paper.label);
        expect(
          cards.first.bottom,
          lessThan(plan.grid.pageHeight - 7),
          reason: paper.label,
        );
      }
    });
  });
}
