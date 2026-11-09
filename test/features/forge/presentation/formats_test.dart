import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/forge_failure.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/domain/models/related_part.dart';
import 'package:proxyforge/features/forge/presentation/formats.dart';

void main() {
  group('formats', () {
    test('AC-8 - Bytes', () {
      expect(formatBytes(412000000), '412\u00a0Mo');
      expect(formatBytes(1300000000), '1,3\u00a0Go');
      expect(formatBytes(0), '0\u00a0Mo');
      expect(formatBytes(999999999), '1000\u00a0Mo');
    });

    test('AC-8 - Not-found chip', () {
      expect(
        notFoundChip(
          const NotFoundCard(
            name: 'Slaughter Specialist',
            setCode: 'pmid',
            number: '122p',
          ),
        ),
        '(PMID) 122p',
      );
      expect(
        notFoundChip(const NotFoundCard(name: 'Fire // Ice')),
        'Fire // Ice',
      );
    });
  });

  test('AC-8 (FT-006) - Output write failure copy', () {
    const f = OutputWriteFailed(path: '/out/deck.zip', reason: 'Disk full');
    expect(failureTitle(f), 'Écriture impossible');
    expect(
      failureBody(f),
      'Le ZIP n’a pas pu être écrit dans /out/deck.zip : Disk full.',
    );
    expect(f.retryable, isTrue);
  });

  group('Aperçu (FT-009)', () {
    Printing p({
      List<String> frames = const [],
      String border = 'black',
      bool promo = false,
    }) => Printing(
      set: 'cmm',
      setName: 'Commander Masters',
      number: '641',
      lang: 'en',
      name: 'x',
      printedName: null,
      artist: 'a',
      frameEffects: frames,
      releasedAt: DateTime(2023),
      paper: true,
      digital: false,
      thumbnailUrl: Uri.parse('https://c/x.jpg'),
      layout: 'normal',
      borderColor: border,
      promo: promo,
    );

    test('AC-7 - warningsSummary pluralizes and joins', () {
      expect(
        warningsSummary(unrecognized: 2, notFound: 1),
        '2 lignes non reconnues, 1 introuvable',
      );
      expect(
        warningsSummary(unrecognized: 1, notFound: 0),
        '1 ligne non reconnue',
      );
      expect(warningsSummary(unrecognized: 0, notFound: 2), '2 introuvables');
      expect(warningsSummary(unrecognized: 0, notFound: 0), '');
    });

    test('AC-4 - modifiedLabel', () {
      expect(modifiedLabel(0), '');
      expect(modifiedLabel(1), '1 carte modifiée');
      expect(modifiedLabel(3), '3 cartes modifiées');
    });

    test('AC-3 - printingsMeta', () {
      expect(printingsMeta(6), '6 impressions');
      expect(printingsMeta(1), '1 impression');
      expect(printingsMeta(0), '0 impression');
    });

    test('AC-5 - frameLabel priority', () {
      expect(
        frameLabel(p(frames: ['inverted', 'extendedart'])),
        'Cadre inversé',
      );
      expect(frameLabel(p(frames: ['extendedart'])), 'Bordure étendue');
      expect(frameLabel(p(border: 'borderless')), 'Sans bordure');
      expect(frameLabel(p(promo: true)), 'Promo');
      expect(frameLabel(p()), isNull);
    });

    test('AC-2 - cardCode', () {
      expect(cardCode('cmr', '136'), 'CMR 136');
      expect(cardCode('plst', 'BLC-184'), 'PLST BLC-184');
    });
  });

  group('formats (FT-012)', () {
    test('AC-6 - outputLabel and settingsSummary suffix', () {
      expect(outputLabel(OutputKind.zip), 'ZIP');
      expect(outputLabel(OutputKind.pdf), 'PDF');
      expect(outputLabel(OutputKind.both), 'ZIP + PDF');
      const s = ForgeSettings(
        outputDir: '/o',
        model: 'upscayl-standard-4x',
        output: OutputKind.both,
      );
      expect(settingsSummary(s), '×2 · upscayl-standard-4x · ZIP + PDF');
      expect(
        settingsSummary(const ForgeSettings(outputDir: '/o')),
        '×2 · PDF',
        reason: 'FT-053 : le défaut ne produit que le PDF',
      );
      expect(
        settingsSummary(s.copyWith(output: OutputKind.pdf, model: null)),
        '×2 · PDF',
      );
    });

    test(
      'AC-2 / AC-3 (FT-053) - Output copy names the content, not a service',
      () {
        expect(outputSegmentLabel(OutputKind.zip), "ZIP d'images");
        expect(outputSegmentLabel(OutputKind.pdf), 'PDF imprimable');
        expect(outputSegmentLabel(OutputKind.both), 'Les deux');
        for (final copy in [
          ...OutputKind.values.map(outputSegmentLabel),
          ...OutputKind.values.map(outputLabel),
          outputHelp,
          suffixConventionNote,
          zipOnlyBackNote,
        ]) {
          expect(copy.toLowerCase(), isNot(contains('proxxied')), reason: copy);
        }
      },
    );

    test('AC-6 - gridIndication is computed from PrintPlanner.grid', () {
      expect(
        gridIndication(const PrintSettings()),
        '2 × (3 × 3) → 18 cartes par feuille · paysage',
      );
      expect(
        gridIndication(const PrintSettings(paper: PaperSize.a4)),
        '3 × 3 → 9 cartes par feuille · portrait',
      );
      // FT-016 : A3 à 3 mm = deux A4 paysage empilés.
      expect(
        gridIndication(const PrintSettings(bleed: Bleed.mm3)),
        '2 × (4 × 2) → 16 cartes par feuille · portrait',
      );
      expect(
        gridIndication(
          const PrintSettings(paper: PaperSize.a4, bleed: Bleed.mm3),
        ),
        '4 × 2 → 8 cartes par feuille · paysage',
      );
    });

    test('FT-059 AC-5 - Traits aux cartes labels', () {
      expect(cardMarksRowLabel, 'Traits aux cartes');
      expect(CardMarks.values.map(cardMarksLabel), [
        'Aucun',
        'Droits',
        'Arrondis',
      ]);
    });

    test('FT-081 AC-8 - Silhouette label, tooltip, grid, notes', () {
      expect(CutLayout.values.map(cutLayoutLabel), [
        'Massicot',
        'Presse',
        'Silhouette',
      ]);
      expect(
        cutLayoutTooltip(CutLayout.silhouette),
        'Repères Silhouette, 4 × 2 par A4 ou Letter. La machine découpe avec '
        'le gabarit SCM.',
      );
      const a4 = PrintSettings(
        paper: PaperSize.a4,
        cutLayout: CutLayout.silhouette,
      );
      expect(gridIndication(a4), '4 × 2 → 8 cartes par feuille · paysage');
      expect(
        gridIndication(a4.copyWith(paper: PaperSize.a3)),
        '2 × (4 × 2) → 16 cartes par feuille · portrait',
      );
      expect(
        printNote(a4),
        'Bord long : retournement par le haut (calendrier), versos en miroir '
        'haut/bas · Silhouette : repères au recto, gabarit '
        'a4-standard-v5.studio3 (Silhouette Card Maker), machine « Cameo 5 » '
        'dans Studio.',
      );
      expect(
        printNote(a4.copyWith(paper: PaperSize.a3)),
        'Bord long : retournement par le côté (livre), versos en miroir '
        'gauche/droite · Silhouette : repères au recto, gabarit '
        'a4-standard-v5.studio3 (Silhouette Card Maker), machine « Cameo 5 » '
        'dans Studio.',
      );
      expect(
        printNote(a4.copyWith(paper: PaperSize.letter, duplex: Duplex.off)),
        'Silhouette : repères au recto, gabarit letter-standard-v6.studio3 '
        '(Silhouette Card Maker), machine « Cameo 5 » dans Studio.',
      );
      expect(
        silhouetteTemplatesNote,
        'Gabarits : github.com/Alan-Cha/silhouette-card-maker, dossier '
        'cutting_templates.',
      );
    });

    test('FT-058 AC-6 - gridIndication and hinge follow cutLayout', () {
      expect(cutLayoutLabel(CutLayout.guillotine), 'Massicot');
      expect(cutLayoutLabel(CutLayout.press), 'Presse');
      expect(cutLayoutRowLabel, 'Découpe');
      expect(
        cutLayoutTooltip(CutLayout.guillotine),
        // FT-059 : « traits aux cartes » n'est plus propre au Massicot.
        'Grille serrée. Pour couper au massicot.',
      );
      expect(
        cutLayoutTooltip(CutLayout.press),
        'Deux bandes de quatre, écartées. Trait à 1 cm pour aligner la presse.',
      );
      expect(
        gridIndication(
          const PrintSettings(paper: PaperSize.a4, cutLayout: CutLayout.press),
        ),
        '4 × 2 → 8 cartes par feuille · paysage',
      );
      expect(
        gridIndication(const PrintSettings(cutLayout: CutLayout.press)),
        '2 × (4 × 2) → 16 cartes par feuille · portrait',
      );
      expect(
        duplexFlipPhrase(const PrintSettings(cutLayout: CutLayout.press)),
        'Bord long : retournement par le côté (livre), versos en miroir '
        'gauche/droite',
      );
    });

    test(
      'AC-6 - pdfOutcomeDetail: sheets, paper, duplex section, singular',
      () {
        const duplex = PdfOutcome(
          path: '/o/d.pdf',
          pageCount: 8,
          bytes: 52000000,
          paper: 'A3',
          duplexPages: 8,
        );
        expect(duplex.sheets, 4);
        expect(
          pdfOutcomeDetail(duplex),
          '— 4 feuilles · A3 · recto-verso, 52\u00a0Mo',
        );
        // FT-015 : section recto-verso partielle.
        const mixed = PdfOutcome(
          path: '/o/d.pdf',
          pageCount: 3,
          bytes: 1000000,
          paper: 'A4',
          duplexPages: 2,
        );
        expect(mixed.sheets, 2);
        expect(
          pdfOutcomeDetail(mixed),
          '— 2 feuilles · A4 · recto-verso p. 1–2, 1\u00a0Mo',
        );
        const simplex = PdfOutcome(
          path: '/o/d.pdf',
          pageCount: 1,
          bytes: 1000000,
          paper: 'A4',
          duplexPages: 0,
        );
        expect(pdfOutcomeDetail(simplex), '— 1 feuille · A4, 1\u00a0Mo');
        const six = PdfOutcome(
          path: '/o/d.pdf',
          pageCount: 6,
          bytes: 1000000,
          paper: 'A4',
          duplexPages: 0,
        );
        expect(pdfOutcomeDetail(six), '— 6 feuilles · A4, 1\u00a0Mo');
        const empty = PdfOutcome(
          path: '/o/d.pdf',
          pageCount: 0,
          bytes: 0,
          paper: 'A4',
          duplexPages: 0,
        );
        expect(pdfOutcomeDetail(empty), '— 0 feuille · A4, 0\u00a0Mo');
      },
    );

    test('AC-6 - zipNote and step title', () {
      expect(zipNote(71), 'ZIP · 71 fichiers');
      expect(zipNote(1), 'ZIP · 1 fichier');
      expect(stepTitle(ForgeStep.zip), 'Fichiers de sortie');
    });
  });

  test('AC-4 (FT-014) - upscaleProgressDetail counts the current card', () {
    expect(
      upscaleProgressDetail('upscayl-standard-4x', Scale.x2, 16, 185),
      'upscayl-standard-4x, ×2 · 17 / 185',
    );
    expect(upscaleProgressDetail('m', Scale.x4, 185, 185), 'm, ×4 · 185 / 185');
  });

  group('formats (FT-017)', () {
    test('AC-4 - sheetFillText', () {
      expect(
        sheetFillText(
          const SheetFill(
            cards: 100,
            perSheet: 18,
            sheets: 6,
            free: 8,
            paper: 'A3',
          ),
        ),
        '100 cartes, 6 feuilles A3 de 18 places : 8 places libres sur la '
        'dernière. Ajoutez 8 cartes pour la remplir.',
      );
      expect(
        sheetFillText(
          const SheetFill(
            cards: 5,
            perSheet: 18,
            sheets: 1,
            free: 13,
            paper: 'A3',
          ),
        ),
        '5 cartes, 1 feuille A3 de 18 places : 13 places libres. '
        'Ajoutez 13 cartes pour la remplir.',
      );
      expect(
        sheetFillText(
          const SheetFill(
            cards: 17,
            perSheet: 18,
            sheets: 1,
            free: 1,
            paper: 'A3',
          ),
        ),
        '17 cartes, 1 feuille A3 de 18 places : 1 place libre. '
        'Ajoutez 1 carte pour la remplir.',
      );
    });

    test('AC-4 - warningsSummary mentions free slots', () {
      expect(
        warningsSummary(unrecognized: 2, notFound: 1, freeSlots: 8),
        '2 lignes non reconnues, 1 introuvable, 8 places libres',
      );
      expect(
        warningsSummary(unrecognized: 0, notFound: 0, freeSlots: 1),
        '1 place libre',
      );
      expect(warningsSummary(unrecognized: 0, notFound: 0), '');
    });
  });

  test('cutMarksLabel (FT-012, pivot 2026-09-09, FT-081)', () {
    expect(CutMarks.values.map(cutMarksLabel), ['Recto', 'Aucun']);
    expect(cutMarksHelp, 'Recto : on découpe côté image.');
  });

  group('Section Jetons (FT-022 temps 2)', () {
    test('tokenCountSuffix', () {
      expect(tokenCountSuffix(0), '');
      expect(tokenCountSuffix(1), ' · 1 jeton');
      expect(tokenCountSuffix(6), ' · 6 jetons');
    });

    test('tokenSectionMeta', () {
      expect(
        tokenSectionMeta(tokens: 6, pairs: 3, duplex: true),
        '6 jetons · 3 cartes recto-verso',
      );
      expect(tokenSectionMeta(tokens: 6, pairs: 0, duplex: false), '6 jetons');
      expect(
        tokenSectionMeta(tokens: 1, pairs: 1, duplex: true),
        '1 jeton · 1 carte recto-verso',
      );
      expect(tokenSectionMeta(tokens: 2, pairs: 0, duplex: true), '2 jetons');
    });

    test('kind chip, mode, codes, panel copy', () {
      expect(tokenKindLabel(CardKind.token), isNull);
      expect(tokenKindLabel(CardKind.emblem), 'Emblème');
      expect(tokenKindLabel(CardKind.dungeon), 'Donjon');
      expect(tokenKindLabel(CardKind.helper), 'Aide');
      expect(tokenModeLabel(TokenMode.single), 'Simple face');
      expect(tokenModeLabel(TokenMode.duplex), 'Recto-verso');
      expect(tokenCodes('tafr', '15', 'tmkc', '3'), 'TAFR 15 · TMKC 3');
      expect(tokenCodes('tafr', '15', null, null), 'TAFR 15');
      expect(backPickerTitle('Treasure'), 'Au dos de Treasure');
      expect(backPickerCount(2), '× 2 cartes');
      expect(backPickerCount(1), '× 1 carte');
      expect(busyWithLabel('Food'), 'au dos de Food');
    });
  });

  group('Réglages v2 (FT-032)', () {
    test('FT-055 AC-3 - duplexEdgeLabel spells both edges out', () {
      expect(duplexEdgeLabel(Duplex.longEdge), 'Bord long');
      expect(duplexEdgeLabel(Duplex.shortEdge), 'Bord court');
    });

    test(
      'FT-055 AC-3 - printNote states the axis applied to the current paper',
      () {
        // A3 à 1 mm : paysage, donc le bord long est le bord haut/bas.
        const a3 = PrintSettings();
        expect(
          printNote(a3),
          'Bord long : retournement par le haut (calendrier), versos en '
          'miroir haut/bas · Recto : on découpe côté image.'
          ' · Repères d’angle au recto.',
        );
        expect(
          printNote(a3.copyWith(duplex: Duplex.shortEdge)),
          'Bord court : retournement par le côté (livre), versos en miroir '
          'gauche/droite · Recto : on découpe côté image.'
          ' · Repères d’angle au recto.',
        );

        // A4 à 1 mm : portrait, le bord long est le bord gauche/droite.
        const a4 = PrintSettings(paper: PaperSize.a4);
        expect(
          printNote(a4),
          'Bord long : retournement par le côté (livre), versos en miroir '
          'gauche/droite · Recto : on découpe côté image.'
          ' · Repères d’angle au recto.',
        );
        expect(
          printNote(
            a4.copyWith(duplex: Duplex.shortEdge, cutMarks: CutMarks.none),
          ),
          'Bord court : retournement par le haut (calendrier), versos en '
          'miroir haut/bas · Aucun trait de coupe.'
          ' · Repères d’angle au recto.',
        );
        expect(
          printNote(a4.copyWith(duplex: Duplex.off)),
          'Désactivé : le verso occupe l’emplacement suivant.',
        );
      },
    );

    test('FT-057 AC-6 - calibrationNote says what the sheet is and where', () {
      expect(calibrationButtonLabel, 'Planche de calibrage');
      expect(
        calibrationNote(null),
        'Feuille d’essai recto-verso, sans carte : à imprimer pour caler la '
        'machine.',
      );
      expect(
        calibrationNote(const CalibrationRunning()),
        'Écriture de la planche…',
      );
      expect(
        calibrationNote(
          const CalibrationReady('/out/proxyforge-calibrage.pdf'),
        ),
        'Planche écrite : proxyforge-calibrage.pdf',
      );
      expect(
        calibrationNote(
          const CalibrationReady(r'C:\out\proxyforge-calibrage.pdf'),
        ),
        'Planche écrite : proxyforge-calibrage.pdf',
        reason: 'le nom seul, quel que soit le séparateur',
      );
      expect(
        calibrationNote(const CalibrationFailed('disque plein')),
        'Planche impossible : disque plein',
      );
    });

    test('AC-4 - backNote priority: ZIP, duplex off, custom, preset, none', () {
      expect(
        backNote(zipOnly: true, duplexOff: true, custom: false),
        'Sans PDF, les réglages d’impression ne s’appliquent pas.',
      );
      expect(
        backNote(zipOnly: false, duplexOff: true, custom: true),
        'Sans recto-verso, aucun verso n’est imprimé.',
      );
      expect(backNote(zipOnly: false, duplexOff: false, custom: true), isNull);
      expect(
        backNote(
          zipOnly: false,
          duplexOff: false,
          custom: false,
          preset: BackPreset.classicPlain,
        ),
        'Dos Classique uni sur tous les versos vides.',
      );
      // FT-054 : sans dos, les cartes à verso partent dans un fichier à part.
      expect(
        backNote(zipOnly: false, duplexOff: false, custom: false),
        'Aucune — les cartes à verso partent dans un second PDF, recto-verso.',
      );
      expect(settingsTabLabel(SettingsTab.deck), 'Deck');
      expect(settingsTabLabel(SettingsTab.installation), 'Installation');
    });
  });

  group('Réglage upscale (FT-043)', () {
    test('AC-3 - Deliberate skip has its own copy, distinct from failures', () {
      expect(
        upscaleSkippedLead(UpscaleSkipReason.skippedByUser),
        'Upscale désactivé dans les réglages, le ZIP contient les images '
        'brutes ',
      );
      expect(
        upscaleSkippedLead(UpscaleSkipReason.notInstalled),
        isNot(upscaleSkippedLead(UpscaleSkipReason.skippedByUser)),
      );
    });
  });

  test('FT-065 - Copy of the split', () {
    expect(splitLegend(const [5, 6]), '11 = 5 + 6');
    expect(splitLegend(const [4, 4, 3]), '11 = 4 + 4 + 3');
    expect(applyToLabel, 'Appliquer à');
    expect(applyOfLabel(11), 'sur 11');
    expect(singleCopyLabel, '1 exemplaire');
    expect(groupHeader('BLB 262'), '· groupe BLB 262');
    expect(applyTooltip(6, total: 11), 'Appliquer à 6 exemplaires');
    expect(applyTooltip(11, total: 11), 'Appliquer à tous les exemplaires');
    expect(applyTooltip(1, total: 5), 'Appliquer à 1 exemplaire');
    expect(regroupLabel, 'Tout regrouper');
    expect(
      regroupTooltip(11, 'OTJ 272'),
      'Remettre les 11 exemplaires sur OTJ 272',
    );
    expect(undoLabel, 'Annuler');
    const previous = PreviewState(
      summary: RunSummary(lineCount: 0, cardCount: 0),
    );
    expect(
      undoMessage(
        const PreviewUndo(
          kind: PreviewUndoKind.merged,
          name: 'Plains',
          qty: 7,
          code: 'BLB 262',
          previousText: '',
          previous: previous,
        ),
      ),
      'Groupes fusionnés : 7 × BLB 262',
    );
    expect(
      undoMessage(
        const PreviewUndo(
          kind: PreviewUndoKind.regrouped,
          name: 'Plains',
          qty: 11,
          code: 'OTJ 272',
          previousText: '',
          previous: previous,
        ),
      ),
      'Plains regroupé : 11 × OTJ 272',
    );
    expect(
      sheetApplyNote(6, total: 11, code: 'OTJ 272'),
      'Touchez une impression pour y placer 6 exemplaires ; '
      'les 5 autres gardent OTJ 272.',
    );
    expect(
      sheetApplyNote(1, total: 2, code: 'OTJ 272'),
      'Touchez une impression pour y placer 1 exemplaire ; '
      "l'autre garde OTJ 272.",
    );
  });
}
