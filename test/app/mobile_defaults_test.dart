import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/app/mobile_defaults.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';

/// EN-001 AC-4 : réglages initiaux de la racine mobile — pas d'upscale, PDF
/// seul, A4 ; FT-050 AC-3 : recto-verso désactivé ; le reste aux défauts
/// desktop.
void main() {
  group('EN-001 AC-4 — mobileInitialSettings', () {
    test('AC-4 - forces skipUpscale, PDF only, A4 and simplex', () {
      final s = mobileInitialSettings('/docs/proxyforge');

      expect(
        s,
        const ForgeSettings(
          outputDir: '/docs/proxyforge',
          skipUpscale: true,
          output: OutputKind.pdf,
          print: PrintSettings(paper: PaperSize.a4, duplex: Duplex.off),
        ),
      );
    });

    test('AC-4 - keeps the desktop defaults for everything else', () {
      final s = mobileInitialSettings('/docs/proxyforge');
      const desktop = ForgeSettings(outputDir: '/docs/proxyforge');

      expect(s.scale, desktop.scale);
      expect(s.output, desktop.output, reason: 'FT-053 : même défaut');
      expect(s.model, desktop.model);
      expect(s.backSuffix, desktop.backSuffix);
      expect(s.print.bleed, desktop.print.bleed);
      expect(s.print.cutMarks, desktop.print.cutMarks);
      expect(s.print.backImagePath, isNull);
      expect(s.print.backPreset, isNull);
    });
  });

  group('FT-050 AC-3/AC-4 — recto-verso désactivé par défaut', () {
    test('AC-3 - Duplex is off by default on mobile', () {
      final s = mobileInitialSettings('/docs/proxyforge');

      expect(s.print.duplex, Duplex.off);
      expect(s.print.paper, PaperSize.a4);
    });

    test('AC-4 - The desktop default is unchanged', () {
      expect(const PrintSettings().duplex, Duplex.longEdge);
    });
  });
}
