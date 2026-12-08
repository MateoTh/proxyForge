import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/app/desktop_defaults.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';

/// FT-087 AC-1 : le desktop part en A3, sans recto-verso.
void main() {
  test('AC-1 - Desktop starts in A3 without duplex', () {
    final s = desktopInitialSettings('/docs/proxyforge');

    expect(s.outputDir, '/docs/proxyforge');
    expect(s.print.paper, PaperSize.a3);
    expect(s.print.duplex, Duplex.off);
    expect(s.skipUpscale, isFalse);
    expect(s.output, OutputKind.pdf);
    expect(
      s,
      const ForgeSettings(
        outputDir: '/docs/proxyforge',
        print: PrintSettings(paper: PaperSize.a3, duplex: Duplex.off),
      ),
    );
  });
}
