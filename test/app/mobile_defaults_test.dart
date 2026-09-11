import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/app/mobile_defaults.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';

/// EN-001 AC-4 : réglages initiaux de la racine mobile — pas d'upscale, PDF
/// seul, A4 ; le reste aux défauts desktop.
void main() {
  group('EN-001 AC-4 — mobileInitialSettings', () {
    test('AC-4 - forces skipUpscale, PDF only and A4', () {
      final s = mobileInitialSettings('/docs/proxyforge');

      expect(
        s,
        const ForgeSettings(
          outputDir: '/docs/proxyforge',
          skipUpscale: true,
          output: OutputKind.pdf,
          print: PrintSettings(paper: PaperSize.a4),
        ),
      );
    });

    test('AC-4 - keeps the desktop defaults for everything else', () {
      final s = mobileInitialSettings('/docs/proxyforge');
      const desktop = ForgeSettings(outputDir: '/docs/proxyforge');

      expect(s.scale, desktop.scale);
      expect(s.model, desktop.model);
      expect(s.backSuffix, desktop.backSuffix);
      expect(s.print.bleed, desktop.print.bleed);
      expect(s.print.duplex, desktop.print.duplex);
      expect(s.print.cutMarks, desktop.print.cutMarks);
      expect(s.print.backImagePath, isNull);
      expect(s.print.backPreset, isNull);
    });
  });
}
