import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/cache_stats.dart';
import 'package:proxyforge/features/forge/domain/models/decklist_parse_result.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';
import 'package:proxyforge/features/forge/domain/models/pdf_document.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/formats.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_formats.dart';

/// FT-044 AC-2 / AC-4 / AC-7 : copy et formats propres au mobile.
void main() {
  const mobile = ForgeSettings(
    outputDir: '/docs/proxyforge',
    skipUpscale: true,
    print: PrintSettings(paper: PaperSize.a4),
  );

  group('FT-044 AC-4 — mobileStepTitle', () {
    test('AC-4 - the output step is « Mise en page du PDF » (FT-095)', () {
      expect(mobileStepTitle(ForgeStep.parse), 'Lecture de la decklist');
      expect(mobileStepTitle(ForgeStep.resolve), 'Résolution Scryfall');
      expect(mobileStepTitle(ForgeStep.download), 'Téléchargement');
      expect(mobileStepTitle(ForgeStep.upscale), 'Upscale');
      expect(mobileStepTitle(ForgeStep.pdf), 'Mise en page du PDF');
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
  });

  test('AC-1 - the upscale note is the frozen mobile copy', () {
    expect(mobileUpscaleNoteLead, 'Impression en ');
    expect(mobileUpscaleNoteSize, '745×1040');
    expect(
      mobileUpscaleNoteTail,
      ' — l’upscale ×2 à ×4 se fait sur proxyforge Desktop.',
    );
  });

  // FT-102 : copy de l'Aperçu recomposé (MB5, MB6).
  group('FT-045 AC-6 (FT-102) — Aperçu', () {
    test('AC-6 - mobilePreviewSubtitle counts cards and copies', () {
      expect(mobilePreviewSubtitle(64, 71), '64 cartes · 71 exemplaires');
      expect(mobilePreviewSubtitle(1, 1), '1 carte · 1 exemplaire');
      expect(
        mobilePreviewSubtitle(
          64,
          71,
          language: CardLanguage.fr,
          progress: const LanguageProgress(
            language: CardLanguage.fr,
            done: 34,
            total: 83,
          ),
        ),
        '64 cartes · 71 exemplaires · Français 34 / 83',
      );
    });

    test('AC-6 - mobilePreviewFooter with and without modifications', () {
      expect(
        mobilePreviewFooter(0),
        'Toucher une carte pour changer son illustration',
      );
      expect(mobilePreviewFooter(1), '1 carte modifiée');
      expect(mobilePreviewFooter(3), '3 cartes modifiées');
    });

    test('AC-6 - languageFieldLabel', () {
      expect(
        languageFieldLabel(CardLanguage.fr, preferred: true),
        'Français (préférée)',
      );
      expect(
        languageFieldLabel(CardLanguage.en, only: true),
        'Anglais (seule langue)',
      );
      expect(languageFieldLabel(CardLanguage.de), 'Allemand');
    });
  });

  group('FT-046 AC-7 — Terminé', () {
    const pdf = PdfOutcome(
      path: '/docs/proxyforge/deck-test.pdf',
      pageCount: 8,
      bytes: 24000000,
      paper: 'A4',
      duplexPages: 8,
    );

    test('FT-054 AC-6 - pdfSectionLabel et libellé de partage', () {
      expect(pdfSectionLabel(PdfDocumentKind.duplex), 'RECTO-VERSO');
      expect(pdfSectionLabel(PdfDocumentKind.simplex), 'RECTO');
      expect(pdfSectionLabel(PdfDocumentKind.single), previewSectionLabel);
      expect(sharePdfLabel, 'Partager le PDF');
      expect(sharePdfsLabel, 'Partager les PDF');
    });

    test('AC-7 - pdfSummary: pages, paper, duplex, cards, size', () {
      // `formatBytes` pose une espace insécable avant l'unité.
      expect(
        pdfSummary(pdf, 71),
        '8 pages A4 recto-verso · 71 cartes · ${formatBytes(24000000)}',
      );
      expect(
        pdfSummary(
          const PdfOutcome(
            path: '/x.pdf',
            pageCount: 3,
            bytes: 1000000,
            paper: 'A4',
            duplexPages: 2,
          ),
          5,
        ),
        '3 pages A4 recto-verso p. 1–2 · 5 cartes · ${formatBytes(1000000)}',
      );
      expect(
        pdfSummary(
          const PdfOutcome(
            path: '/x.pdf',
            pageCount: 1,
            bytes: 1000000,
            paper: 'Letter',
            duplexPages: 0,
          ),
          null,
        ),
        '1 page Letter · ${formatBytes(1000000)}',
      );
    });

    test('AC-7 - pageCountLabel', () {
      expect(pageCountLabel(8), '8 pages');
      expect(pageCountLabel(1), '1 page');
    });

    test('AC-7 - pageLabel numbers sheets across duplex and simplex', () {
      final grid = PrintPlanner.grid(PaperSize.a4, Bleed.none);
      const front = PrintPage(side: PageSide.front, slots: [], cutMarks: []);
      const back = PrintPage(side: PageSide.back, slots: [], cutMarks: []);
      final plan = PrintPlan(
        grid: grid,
        pages: const [front, back, front, back, front, front],
        cardCount: 0,
        duplexPageCount: 4,
      );

      expect(pageLabel(plan, 0), 'Recto 1');
      expect(pageLabel(plan, 1), 'Verso 1');
      expect(pageLabel(plan, 2), 'Recto 2');
      expect(pageLabel(plan, 3), 'Verso 2');
      expect(pageLabel(plan, 4), 'Recto 3');
      expect(pageLabel(plan, 5), 'Recto 4');
    });

    test('AC-7 - mobileWarnings drops the upscale warning', () {
      const w = ForgeWarnings(
        unrecognized: [UnrecognizedLine(lineNumber: 1, raw: 'Deck')],
        upscaleSkipped: UpscaleSkipReason.skippedByUser,
      );

      final m = mobileWarnings(w);

      expect(m.upscaleSkipped, isNull);
      expect(m.unrecognized, w.unrecognized);
      expect(m.count, 1);
      expect(
        mobileWarnings(
          const ForgeWarnings(upscaleSkipped: UpscaleSkipReason.skippedByUser),
        ).isEmpty,
        isTrue,
      );
    });

    test('AC-7 - ignoredCardLabel', () {
      expect(
        ignoredCardLabel('Slaughter Specialist'),
        'Slaughter Specialist — carte ignorée',
      );
    });
  });

  group('FT-047 AC-7 — Réglages', () {
    test('AC-7 - bleedValueLabel', () {
      expect(bleedValueLabel(Bleed.none), '0 mm');
      expect(bleedValueLabel(Bleed.mm1), '1 mm');
      expect(bleedValueLabel(Bleed.mm2), '2 mm');
      expect(bleedValueLabel(Bleed.mm3), '3 mm');
    });

    test('FT-055 AC-4 - duplexNote states the axis of the current paper', () {
      const a4 = PrintSettings(paper: PaperSize.a4);
      expect(
        duplexNote(a4),
        'Bord long : retournement par le côté (livre), versos en miroir '
        'gauche/droite.',
      );
      expect(
        duplexNote(a4.copyWith(duplex: Duplex.shortEdge)),
        'Bord court : retournement par le haut (calendrier), versos en miroir '
        'haut/bas.',
      );
      // A3 : paysage, les axes s'échangent.
      expect(
        duplexNote(const PrintSettings()),
        'Bord long : retournement par le haut (calendrier), versos en miroir '
        'haut/bas.',
      );
      expect(
        duplexNote(a4.copyWith(duplex: Duplex.off)),
        'Sans recto-verso, aucun verso n’est imprimé.',
      );
    });

    test('AC-7 - outputDirLabel keeps the last two segments', () {
      expect(
        outputDirLabel(
          '/data/user/0/dev.thiebaultmateo.proxyforge/app_flutter/Documents/proxyforge',
        ),
        'Documents/proxyforge',
      );
      expect(outputDirLabel('/proxyforge'), 'proxyforge');
      expect(
        outputDirLabel(r'C:\Users\me\Documents\proxyforge'),
        'Documents/proxyforge',
      );
    });

    test('AC-7 - cacheSummary', () {
      expect(
        cacheSummary(
          const CacheStats(path: '/c', bytes: 312000000, imageCount: 412),
        ),
        '${formatBytes(312000000)} · 412 images',
      );
      expect(
        cacheSummary(const CacheStats(path: '/c', bytes: 0, imageCount: 1)),
        '${formatBytes(0)} · 1 image',
      );
      expect(cacheSummary(null), 'Inconnu');
    });
  });
}
