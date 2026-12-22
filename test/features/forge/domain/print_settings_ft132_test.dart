// FT-132 R0 (AC-1) : valeurs nouvelles des réglages d'impression — détail
// des traits aux cartes (placement, longueur, épaisseur, couleur) et cartes
// à deux côtés ; défauts, bornes et pas.
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';

void main() {
  group('FT-132 AC-1 défauts', () {
    test('les traits aux cartes sont dehors, 2,5 mm, 0,1 mm, noirs', () {
      const s = PrintSettings();
      expect(s.cardMarkPlacement, CardMarkPlacement.outside);
      expect(s.cardMarkLength, 2.5);
      expect(s.cardMarkWidth, 0.1);
      expect(s.cardMarkColor, CardMarkColor.black);
    });

    test('les cartes à deux côtés valent « Les deux »', () {
      expect(const PrintSettings().twoSided, TwoSidedPrint.both);
    });

    test('bornes et pas sont exposés', () {
      expect(PrintSettings.cardMarkLengthMin, 1);
      expect(PrintSettings.cardMarkLengthMax, 6);
      expect(PrintSettings.cardMarkLengthStep, 0.5);
      expect(PrintSettings.cardMarkWidthMin, 0.05);
      expect(PrintSettings.cardMarkWidthMax, 0.5);
      expect(PrintSettings.cardMarkWidthStep, 0.05);
    });
  });

  group('FT-132 AC-1 bornes et pas', () {
    test('la longueur est bornée à [1 ; 6] et arrondie au demi-millimètre', () {
      const s = PrintSettings();
      expect(s.withCardMarkLength(7.3).cardMarkLength, 6);
      expect(s.withCardMarkLength(0.2).cardMarkLength, 1);
      expect(s.withCardMarkLength(3.2).cardMarkLength, 3);
      expect(s.withCardMarkLength(3.3).cardMarkLength, 3.5);
    });

    test("l'épaisseur est bornée à [0,05 ; 0,5] et arrondie à 0,05", () {
      const s = PrintSettings();
      expect(s.withCardMarkWidth(0.62).cardMarkWidth, 0.5);
      expect(s.withCardMarkWidth(0.01).cardMarkWidth, 0.05);
      expect(s.withCardMarkWidth(0.13).cardMarkWidth, 0.15);
      // Pas de reste flottant : 3 × 0,05 vaut exactement 0,15.
      expect(s.withCardMarkWidth(0.1 + 0.05).cardMarkWidth, 0.15);
    });

    test('copyWith porte les cinq valeurs et les garde ailleurs', () {
      final s = const PrintSettings().copyWith(
        cardMarkPlacement: CardMarkPlacement.both,
        cardMarkColor: CardMarkColor.gray,
        twoSided: TwoSidedPrint.back,
      );
      expect(s.cardMarkPlacement, CardMarkPlacement.both);
      expect(s.cardMarkColor, CardMarkColor.gray);
      expect(s.twoSided, TwoSidedPrint.back);
      final t = s.copyWith(paper: PaperSize.a4);
      expect(t.cardMarkPlacement, CardMarkPlacement.both);
      expect(t.twoSided, TwoSidedPrint.back);
      expect(t, isNot(const PrintSettings(paper: PaperSize.a4)));
    });
  });
}
