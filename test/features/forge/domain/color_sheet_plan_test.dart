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
  const vivid = ColorCorrection(midtones: 15, vibrance: 40);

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
      expect(s.customVibrance, 40);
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

  group('PrintPlanner.colorSheetPlan — FT-061 3 × 3', () {
    const rows = [
      ColorSheetRow('Sans', imagePath: '/i/raw.png'),
      ColorSheetRow('×2', imagePath: '/u/x2.png'),
      ColorSheetRow('×4', imagePath: '/u/x4.png'),
    ];

    PrintPlan sheet(
      PrintSettings settings, {
      List<ColorSheetRow> sheetRows = rows,
    }) => const PrintPlanner().colorSheetPlan(
      settings,
      rows: sheetRows,
      border: BorderColor.black,
      title: 'Kambal, Profiteering Mayor · OTJ 211',
      model: 'realesrgan-x4plus',
    );

    List<String> texts(PrintPlan plan) => [
      for (final t in plan.pages.single.texts) t.text,
    ];

    test('AC-1 - Nine cards, upscale in rows, colour in columns, A4 portrait', () {
      final plan = sheet(
        const PrintSettings(
          paper: PaperSize.a4,
          colorPreset: ColorPreset.vivid,
        ),
      );
      expect(PrintPlanner.colorSheetFileName, 'proxyforge-planche-couleur.pdf');
      expect(plan.pages, hasLength(1));
      expect(plan.grid.pageWidth, 210);
      expect(plan.grid.pageHeight, 297);
      expect(plan.grid.orientation, PageOrientation.portrait);
      expect(plan.grid.bleed, 0);
      final page = plan.pages.single;
      expect(page.cutMarks, isEmpty);
      expect(page.cornerMarks, isEmpty);
      expect(page.label, isNull);
      expect(page.slots, hasLength(9));
      const colors = [
        ColorCorrection.neutral,
        ColorCorrection(midtones: 15, vibrance: 15),
        ColorCorrection(midtones: 15, vibrance: 40),
      ];
      for (final s in page.slots) {
        expect(s.imagePath, rows[s.row].imagePath);
        expect(s.color, colors[s.column]);
        expect(s.card.width, 63);
        expect(s.card.height, 88);
        expect(s.tile, s.card);
      }
      expect(
        texts(plan),
        containsAll(<String>[
          'proxyforge — Planche couleur · Kambal, Profiteering Mayor · OTJ 211',
          'Neutre  0 · 0 %',
          'Lumineux  +15 · +15 %',
          'Vif  +15 · +40 %',
          'Sans',
          '×2',
          '×4',
          'A4 · imprimer à 100 %, sans mise à l’échelle · upscale '
              'realesrgan-x4plus · plastifiez avant de comparer : la '
              'plastification assombrit les tons moyens.',
        ]),
      );
    });

    test('AC-1 - Custom turns the third column into "Actuel"', () {
      final plan = sheet(
        const PrintSettings(
          paper: PaperSize.a4,
          colorPreset: ColorPreset.custom,
          customMidtones: 20,
          customVibrance: 15,
        ),
      );
      final third = plan.pages.single.slots.where((s) => s.column == 2);
      for (final s in third) {
        expect(s.color, const ColorCorrection(midtones: 20, vibrance: 15));
      }
      expect(texts(plan), contains('Actuel  +20 · +15 %'));
      expect(texts(plan).any((t) => t.startsWith('Vif')), isFalse);
    });

    test('AC-1 - Block centred, 3 mm between columns, 1.5 mm between rows', () {
      // FT-066 : A3 et Tabloid portent la planche 4 × 4.
      for (final paper in [PaperSize.a4, PaperSize.letter]) {
        final plan = sheet(PrintSettings(paper: paper));
        final w = plan.grid.pageWidth;
        final h = plan.grid.pageHeight;
        expect(w, lessThan(h), reason: '${paper.label} en portrait');
        final slots = plan.pages.single.slots;
        RectMm at(int c, int r) =>
            slots.firstWhere((s) => s.column == c && s.row == r).card;
        expect(at(1, 0).x - at(0, 0).right, closeTo(3, 1e-9));
        expect(at(0, 1).y - at(0, 0).bottom, closeTo(1.5, 1e-9));
        expect(at(0, 0).x, closeTo(w - at(2, 0).right, 1e-9));
        expect(at(0, 0).x, greaterThanOrEqualTo(7), reason: paper.label);
        expect(at(2, 2).bottom, lessThan(h), reason: paper.label);
      }
    });

    test('AC-2 - A row without its image is empty and says why', () {
      final plan = sheet(
        const PrintSettings(paper: PaperSize.a4),
        sheetRows: const [
          ColorSheetRow('Sans', imagePath: '/i/raw.png'),
          ColorSheetRow('×2', missing: 'désactivé'),
          ColorSheetRow('×4', missing: 'désactivé'),
        ],
      );
      final slots = plan.pages.single.slots;
      expect(slots, hasLength(9));
      expect(slots.where((s) => s.imagePath != null), hasLength(3));
      expect(slots.where((s) => s.row > 0 && s.imagePath != null), isEmpty);
      expect(
        texts(plan),
        containsAll(<String>[
          '×2 : upscale désactivé',
          '×4 : upscale désactivé',
        ]),
      );
    });
  });
}
