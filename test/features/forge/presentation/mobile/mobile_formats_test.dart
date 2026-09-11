import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_formats.dart';

/// FT-044 AC-2 / AC-4 / AC-7 : copy et formats propres au mobile.
void main() {
  const mobile = ForgeSettings(
    outputDir: '/docs/proxyforge',
    skipUpscale: true,
    output: OutputKind.pdf,
    print: PrintSettings(paper: PaperSize.a4),
  );

  group('FT-044 AC-4 — mobileStepTitle', () {
    test(
      'AC-4 - the output step is « Construction du PDF », others unchanged',
      () {
        expect(mobileStepTitle(ForgeStep.parse), 'Parsing de la decklist');
        expect(mobileStepTitle(ForgeStep.resolve), 'Résolution Scryfall');
        expect(mobileStepTitle(ForgeStep.download), 'Téléchargement');
        expect(mobileStepTitle(ForgeStep.upscale), 'Upscale');
        expect(mobileStepTitle(ForgeStep.zip), 'Construction du PDF');
      },
    );
  });

  group('FT-044 AC-4 — runSummaryDetail', () {
    const summary = RunSummary(lineCount: 68, cardCount: 71);

    test('AC-4 - lines, cards, output, paper and duplex', () {
      expect(
        runSummaryDetail(summary, mobile),
        '68 lignes, 71 cartes · PDF A4 recto-verso',
      );
    });

    test('AC-4 - without duplex the suffix disappears', () {
      final off = mobile.copyWith(
        print: mobile.print.copyWith(duplex: Duplex.off),
      );
      expect(runSummaryDetail(summary, off), '68 lignes, 71 cartes · PDF A4');
    });
  });

  group('FT-044 AC-4 — bandDetail', () {
    test('AC-4 - strips the parenthetical', () {
      expect(
        bandDetail('41 / 64 images (23 depuis le cache)'),
        '41 / 64 images',
      );
    });

    test('AC-4 - leaves a detail without parenthesis untouched', () {
      expect(bandDetail('page 5 / 8'), 'page 5 / 8');
      expect(bandDetail(''), '');
    });
  });

  group('FT-044 AC-2 — row values', () {
    test('AC-2 - outputRowValue is « PDF · A4 »', () {
      expect(outputRowValue(mobile), 'PDF · A4');
      expect(
        outputRowValue(
          mobile.copyWith(
            print: mobile.print.copyWith(paper: PaperSize.letter),
          ),
        ),
        'PDF · Letter',
      );
    });

    test('AC-2 - backRowValue follows duplex, preset, custom, none', () {
      const base = PrintSettings(paper: PaperSize.a4);
      expect(backRowValue(base.copyWith(duplex: Duplex.off)), 'Désactivé');
      expect(
        backRowValue(
          base.copyWith(
            backPreset: BackPreset.classic,
            backImagePath: '/cache/backs/classic.jpg',
          ),
        ),
        'Dos Classique',
      );
      expect(
        backRowValue(base.copyWith(backImagePath: '/photos/mine.jpg')),
        'Dos personnalisé',
      );
      expect(backRowValue(base), 'Sans image de dos');
    });

    test('AC-2 - tokens row is the fixed « Détection auto »', () {
      expect(tokensRowValue, 'Détection auto');
    });
  });

  test('AC-1 - the upscale note is the frozen mobile copy', () {
    expect(mobileUpscaleNoteLead, 'Impression en ');
    expect(mobileUpscaleNoteSize, '745×1040');
    expect(
      mobileUpscaleNoteTail,
      ' — l’upscale ×2 à ×4 se fait sur proxyforge Desktop.',
    );
  });

  group('FT-045 AC-6 — Aperçu', () {
    test('AC-6 - previewSubtitle counts unique cards and total', () {
      expect(previewSubtitle(64, 71), '64 cartes uniques · 71 au total');
      expect(previewSubtitle(1, 1), '1 carte unique · 1 au total');
    });

    test('AC-6 - forgeCountLabel', () {
      expect(forgeCountLabel(71), 'Forger 71 cartes');
      expect(forgeCountLabel(1), 'Forger 1 carte');
    });

    test('AC-6 - previewHint with and without modifications', () {
      expect(
        previewHint(0),
        'Toucher une carte pour changer son illustration',
      );
      expect(
        previewHint(1),
        '1 carte modifiée · toucher une carte pour changer son illustration',
      );
      expect(
        previewHint(3),
        '3 cartes modifiées · toucher une carte pour changer son illustration',
      );
    });

    test('AC-6 - sheetMeta follows the load state and the modification', () {
      expect(
        sheetMeta(PrintingsLoad.ready, 6, modified: false, code: 'CMR 136'),
        '6 impressions · ligne de la decklist',
      );
      expect(
        sheetMeta(PrintingsLoad.ready, 6, modified: true, code: 'CMM 641'),
        '6 impressions · CMM 641 choisie',
      );
      expect(
        sheetMeta(PrintingsLoad.loading, 0, modified: false, code: 'CMR 136'),
        'Chargement des impressions…',
      );
      expect(
        sheetMeta(PrintingsLoad.idle, 0, modified: false, code: 'CMR 136'),
        'Chargement des impressions…',
      );
      expect(
        sheetMeta(PrintingsLoad.failed, 0, modified: false, code: 'CMR 136'),
        'Impressions indisponibles',
      );
    });

    test('AC-6 - sheetButtonLabel: Conserver / Utiliser', () {
      expect(
        sheetButtonLabel(modified: false, code: 'CMR 136'),
        'Conserver CMR 136',
      );
      expect(
        sheetButtonLabel(modified: true, code: 'CMM 641'),
        'Utiliser CMM 641',
      );
    });
  });
}
