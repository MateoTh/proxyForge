import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/app/desktop_defaults.dart';
import 'package:proxyforge/app/web_defaults.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';

/// EN-005 AC-6 : défauts et réglages imposés du web.
void main() {
  test(
    'AC-6 - Web defaults are the desktop ones, in /out, without upscale',
    () {
      // FT-087 AC-2 : les défauts desktop (A3, sans recto-verso).
      expect(
        webInitialSettings(),
        desktopInitialSettings('/out').copyWith(skipUpscale: true),
      );
      expect(webInitialSettings().print.duplex, Duplex.off);
      expect(webInitialSettings().print.paper, PaperSize.a4);
    },
  );

  test('AC-6 - Saved settings cannot turn upscale on or move the output', () {
    const saved = ForgeSettings(
      outputDir: '/Users/x',
      print: PrintSettings(paper: PaperSize.letter),
    );
    expect(
      enforceWebSettings(saved),
      const ForgeSettings(
        outputDir: '/out',
        skipUpscale: true,
        print: PrintSettings(paper: PaperSize.letter),
      ),
    );
  });
}
