import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/cache_stats.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/decklist_parse_result.dart';
import 'package:proxyforge/features/forge/domain/models/related_part.dart';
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
      expect(
        previewSubtitle(
          64,
          71,
          language: CardLanguage.fr,
          progress: const LanguageProgress(
            language: CardLanguage.fr,
            done: 34,
            total: 83,
          ),
        ),
        '64 cartes uniques · 71 au total · Français 34 / 83',
      );
    });

    test('AC-6 - forgeCountLabel', () {
      expect(forgeCountLabel(71), 'Forger 71 cartes');
      expect(forgeCountLabel(1), 'Forger 1 carte');
    });

    test('AC-6 - previewHint with and without modifications', () {
      expect(previewHint(0), 'Toucher une carte pour changer son illustration');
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

    test('AC-8 (FT-048) - detectedCountLabel', () {
      expect(detectedCountLabel(5), '5 détectés');
      expect(detectedCountLabel(1), '1 détecté');
      expect(detectedCountLabel(0), '0 détecté');
    });

    test('AC-8 (FT-048) - forgeTokensLabel', () {
      expect(forgeTokensLabel(71, 12), 'Forger 71 cartes + 12 jetons');
      expect(forgeTokensLabel(71, 1), 'Forger 71 cartes + 1 jeton');
      expect(forgeTokensLabel(71, 0), 'Forger 71 cartes');
      expect(forgeTokensLabel(1, 0), 'Forger 1 carte');
    });

    test('AC-8 (FT-048) - tokensRowValueFor follows the // Jetons section', () {
      expect(tokensRowValueFor(null), 'Détection auto');
      expect(tokensRowValueFor('1 Sol Ring (C21) 263'), 'Détection auto');
      expect(
        tokensRowValueFor(
          '1 Sol Ring (C21) 263\n\n// Jetons\n1 Treasure (TAFR) 15',
        ),
        'Depuis la decklist',
      );
    });

    test('AC-8 (FT-048) - creatorsLabel: creators, kind, then code', () {
      const kambal = CardKey('otj-211');
      const bolt = CardKey('sta-42');
      const treasureKey = CardKey('tafr-15');
      const emblemKey = CardKey('tmom-1');
      const foodKey = CardKey('tmid-3');
      PreviewCard card(CardKey key, String name, String set, String number) =>
          PreviewCard(
            key: key,
            originalKey: key,
            name: name,
            set: set,
            number: number,
            qty: 1,
            dfc: false,
          );
      final treasure = PreviewToken(
        card: card(treasureKey, 'Treasure', 'tafr', '15'),
        kind: CardKind.token,
        enabled: true,
        creators: {kambal, bolt},
      );
      final emblem = PreviewToken(
        card: card(emblemKey, 'Emblem', 'tmom', '1'),
        kind: CardKind.emblem,
        enabled: true,
      );
      final food = PreviewToken(
        card: card(foodKey, 'Food', 'tmid', '3'),
        kind: CardKind.token,
        enabled: false,
      );
      final preview = PreviewState(
        summary: const RunSummary(lineCount: 2, cardCount: 5),
        cards: [
          card(kambal, 'Kambal, Profiteering Mayor', 'otj', '211'),
          card(bolt, 'Lightning Bolt', 'sta', '42'),
        ],
        tokens: [treasure, emblem, food],
      );

      expect(
        creatorsLabel(preview, treasure),
        'Kambal, Profiteering Mayor · Lightning Bolt',
      );
      expect(creatorsLabel(preview, emblem), 'Emblème');
      expect(creatorsLabel(preview, food), 'TMID 3');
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

  group('FT-049 AC-8 — tokenBackLabel', () {
    const treasureKey = CardKey('tafr-15');
    const foodKey = CardKey('tmid-3');
    const coinKey = CardKey('tdfc-1');
    PreviewToken token(CardKey key, String name, {bool dfc = false}) =>
        PreviewToken(
          card: PreviewCard(
            key: key,
            originalKey: key,
            name: name,
            set: key.value.split('-').first,
            number: key.value.split('-').last,
            qty: 1,
            dfc: dfc,
          ),
          kind: CardKind.token,
          enabled: true,
        );
    final treasure = token(treasureKey, 'Treasure');
    final food = token(foodKey, 'Food');
    final coin = token(coinKey, 'Coin', dfc: true);

    test('AC-8 - no back → « Ajouter un dos »', () {
      final p = PreviewState(
        summary: const RunSummary(lineCount: 1, cardCount: 1),
        tokens: [treasure],
      );
      expect(tokenBackLabel(p, treasure), 'Ajouter un dos');
    });

    test('AC-8 - pinned back → « Dos : Food »', () {
      final p = PreviewState(
        summary: const RunSummary(lineCount: 1, cardCount: 1),
        tokens: [treasure, food],
        tokenPins: {treasureKey: foodKey},
      );
      expect(tokenBackLabel(p, treasure), 'Dos : Food');
    });

    test('AC-8 - double-faced token → « Déjà recto-verso »', () {
      final p = PreviewState(
        summary: const RunSummary(lineCount: 1, cardCount: 1),
        tokens: [coin],
      );
      expect(tokenBackLabel(p, coin), 'Déjà recto-verso');
    });
  });
}
