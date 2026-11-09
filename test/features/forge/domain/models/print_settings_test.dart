import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';

void main() {
  group('PrintSettings', () {
    test(
      'AC-7 - Defaults: A3, 1 mm, long edge, marks on the front, no back image',
      () {
        const s = PrintSettings();
        expect(s.paper, PaperSize.a3);
        expect(s.bleed, Bleed.mm1);
        expect(s.duplex, Duplex.longEdge);
        // Défaut « recto » depuis le retour utilisateur du 2026-09-09 (« deux
        // faces » la veille, « au verso » à l'origine).
        expect(s.cutMarks, CutMarks.front);
        expect(s.cutLayout, CutLayout.guillotine);
        expect(s.backImagePath, isNull);
      },
    );

    test('FT-059 AC-1 - cardMarks defaults to straight and propagates', () {
      const s = PrintSettings();
      expect(s.cardMarks, CardMarks.straight);
      expect(
        s.copyWith(cardMarks: CardMarks.rounded).cardMarks,
        CardMarks.rounded,
      );
      expect(s.copyWith().cardMarks, CardMarks.straight);
      expect(s.copyWith(cardMarks: CardMarks.none), isNot(s));
    });

    test('FT-081 AC-12 - cut marks: front or none, never on the back', () {
      expect(CutMarks.values, [CutMarks.front, CutMarks.none]);
      expect(CutMarks.front.onFront, isTrue);
      expect(CutMarks.none.onFront, isFalse);
    });

    test('FT-081 - three cut layouts, Silhouette last', () {
      expect(CutLayout.values, [
        CutLayout.guillotine,
        CutLayout.press,
        CutLayout.silhouette,
      ]);
    });

    test('FT-058 AC-6 - copyWith propagates cutLayout', () {
      const s = PrintSettings();
      expect(s.copyWith(cutLayout: CutLayout.press).cutLayout, CutLayout.press);
      expect(s.copyWith().cutLayout, CutLayout.guillotine);
    });

    test('AC-7 - copyWith propagates and can clear the back image', () {
      const s = PrintSettings(backImagePath: '/b.png');
      expect(s.copyWith().backImagePath, '/b.png');
      expect(s.copyWith(backImagePath: null).backImagePath, isNull);
      expect(
        s.copyWith(paper: PaperSize.letter, bleed: Bleed.none),
        const PrintSettings(
          paper: PaperSize.letter,
          bleed: Bleed.none,
          backImagePath: '/b.png',
        ),
      );
    });

    test('FT-030 AC-1 - Built-in back presets and their setting', () {
      const s = PrintSettings();
      expect(s.backPreset, isNull);
      const chosen = PrintSettings(
        backImagePath: '/cache/backs/proxy.jpg',
        backPreset: BackPreset.proxy,
      );
      expect(chosen.copyWith().backPreset, BackPreset.proxy);
      expect(chosen.copyWith(backPreset: null).backPreset, isNull);
      expect(BackPreset.classic.label, 'Classique');
      expect(BackPreset.classicPlain.label, 'Classique uni');
      expect(BackPreset.proxy.label, 'Proxy');
      expect(BackPreset.classic.assetPath, 'assets/backs/classic.jpg');
      expect(
        BackPreset.classicPlain.assetPath,
        'assets/backs/classic-plain.jpg',
      );
      expect(BackPreset.proxy.assetPath, 'assets/backs/proxy.jpg');
      for (final preset in BackPreset.values) {
        expect(
          File(preset.assetPath).existsSync(),
          isTrue,
          reason: preset.assetPath,
        );
      }
    });

    test('AC-7 - Paper sizes and bleed values are the arbitrated ones', () {
      expect((PaperSize.a4.widthMm, PaperSize.a4.heightMm), (210.0, 297.0));
      expect((PaperSize.a3.widthMm, PaperSize.a3.heightMm), (297.0, 420.0));
      expect(
        (PaperSize.letter.widthMm, PaperSize.letter.heightMm),
        (215.9, 279.4),
      );
      expect(
        (PaperSize.tabloid.widthMm, PaperSize.tabloid.heightMm),
        (279.4, 431.8),
      );
      expect(Bleed.values.map((b) => b.mm), [0.0, 1.0, 2.0, 3.0]);
    });
  });

  group('FlipHinge (FT-056)', () {
    test('AC-1 - Only a horizontal hinge turns the back images upside down', () {
      // Charnière haut/bas (calendrier) : la page verso est posée à l'endroit
      // dans la vue retournée, donc le haut d'un dos « à l'endroit » tombe sur
      // le bord bas du recto. Charnière gauche/droite (livre) : rien à tourner.
      expect(FlipHinge.horizontal.rotatesBacks, isTrue);
      expect(FlipHinge.vertical.rotatesBacks, isFalse);
    });
  });

  group('ForgeSettings (FT-010)', () {
    test(
      'AC-7 (FT-053) - Output defaults to the PDF, print to PrintSettings()',
      () {
        const s = ForgeSettings(outputDir: '/o');
        expect(
          s.output,
          OutputKind.pdf,
          reason: 'FT-053 : PDF seul par défaut',
        );
        expect(s.print, const PrintSettings());
        expect(OutputKind.both.wantsZip && OutputKind.both.wantsPdf, isTrue);
        expect(OutputKind.zip.wantsPdf, isFalse);
        expect(OutputKind.pdf.wantsZip, isFalse);
      },
    );

    test('AC-7 - copyWith propagates output and print', () {
      const s = ForgeSettings(outputDir: '/o');
      final t = s.copyWith(
        output: OutputKind.pdf,
        print: const PrintSettings(paper: PaperSize.a4),
      );
      expect(t.output, OutputKind.pdf);
      expect(t.print.paper, PaperSize.a4);
      expect(t.copyWith(scale: Scale.x4).print.paper, PaperSize.a4);
      expect(t.copyWith(scale: Scale.x4).output, OutputKind.pdf);
    });
  });
}
