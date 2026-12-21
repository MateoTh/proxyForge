import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/color_correction.dart';
import 'package:proxyforge/features/forge/domain/game/card_format.dart';
import 'package:proxyforge/features/forge/domain/models/border_color.dart';
import 'package:proxyforge/features/forge/domain/models/cached_image.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/l10n/app_strings_en.dart';
import 'package:proxyforge/l10n/app_strings_fr.dart';
import 'package:proxyforge/l10n/en/sheet_texts_en.dart';
import 'package:proxyforge/l10n/fr/sheet_texts_fr.dart';

import '../support/forge_fakes.dart';
import 'copy_scan.dart';

/// Textes et libellés de toutes les pages d'un plan.
List<String> _texts(PrintPlan plan) => [
  for (final page in plan.pages) ...[
    ?page.label,
    for (final t in page.texts) t.text,
  ],
];

/// Les planches à textes (Q1) : planche couleur des petits et des grands
/// papiers, planche de calibrage avec et sans Silhouette.
Map<String, PrintPlan> _plans(PrintPlanner planner) => {
  'colour sheet A4': planner.colorSheetPlan(
    const PrintSettings(paper: PaperSize.a4),
    rows: const [
      ColorSheetRow('Sans', imagePath: '/c/raw.png'),
      ColorSheetRow('×2', imagePath: '/c/x2.png', illustration: 40),
      ColorSheetRow('×4', missing: 'x'),
    ],
    border: BorderColor.black,
    title: 'Kambal (OTJ 211)',
    model: 'realesrgan-x4plus',
  ),
  'colour sheet A4, custom': planner.colorSheetPlan(
    const PrintSettings(
      paper: PaperSize.a4,
      colorPreset: ColorPreset.custom,
      customMidtones: 15,
    ),
    rows: const [ColorSheetRow('Sans', imagePath: '/c/raw.png')],
    border: BorderColor.black,
    title: 'Kambal (OTJ 211)',
    model: 'realesrgan-x4plus',
  ),
  'colour sheet A3': planner.colorSheetPlan(
    const PrintSettings(paper: PaperSize.a3),
    rows: const [
      ColorSheetRow('Sans', imagePath: '/c/raw.png'),
      ColorSheetRow('×4', imagePath: '/c/x4.png'),
    ],
    border: BorderColor.black,
    title: 'Kambal (OTJ 211)',
    model: 'realesrgan-x4plus',
  ),
  'colour sheet A3, no upscale': planner.colorSheetPlan(
    const PrintSettings(paper: PaperSize.a3),
    rows: const [ColorSheetRow('Sans', imagePath: '/c/raw.png')],
    border: BorderColor.black,
    title: 'Kambal (OTJ 211)',
    model: 'realesrgan-x4plus',
  ),
  'calibration A4': planner.calibrationPlan(
    const PrintSettings(paper: PaperSize.a4, duplex: Duplex.longEdge),
  ),
  'calibration A4 Silhouette': planner.calibrationPlan(
    const PrintSettings(
      paper: PaperSize.a4,
      cutLayout: CutLayout.silhouette,
      duplex: Duplex.shortEdge,
    ),
  ),
  'calibration A3 Silhouette': planner.calibrationPlan(
    const PrintSettings(paper: PaperSize.a3, cutLayout: CutLayout.silhouette),
  ),
};

final _resolvedKambal = ResolvedCard(
  key: const CardKey('otj-211'),
  name: 'Kambal, Profiteering Mayor',
  faces: [
    CardFace(side: FaceSide.front, imageUrl: Uri.parse('https://c/k.png')),
  ],
  set: 'otj',
  number: '211',
  borderColor: BorderColor.black,
);

void main() {
  group('FT-130 L3 (AC-11, Q1) — sheet texts follow the app language', () {
    final fr = _plans(const PrintPlanner(format: CardFormat.magic));
    final frExplicit = _plans(
      const PrintPlanner(format: CardFormat.magic, texts: SheetTextsFr()),
    );
    final en = _plans(
      const PrintPlanner(format: CardFormat.magic, texts: SheetTextsEn()),
    );

    for (final name in fr.keys) {
      test('$name: French by default, unchanged', () {
        expect(_texts(frExplicit[name]!), _texts(fr[name]!));
      });

      test('$name: in English, no French left, same layout', () {
        final frTexts = _texts(fr[name]!);
        final enTexts = _texts(en[name]!);
        expect(enTexts, hasLength(frTexts.length));
        expect(enTexts.where(showsFrench).toList(), isEmpty);
        for (var i = 0; i < frTexts.length; i++) {
          if (showsFrench(frTexts[i])) {
            expect(enTexts[i], isNot(frTexts[i]));
          }
        }
        expect(en[name]!.pages.length, fr[name]!.pages.length);
      });
    }

    test('the English colour sheet reads as English', () {
      final texts = _texts(en['colour sheet A4']!);
      expect(texts.first, 'proxyforge — Color sheet · Kambal (OTJ 211)');
      expect(
        texts.last,
        'A4 · print at 100%, no scaling · upscale realesrgan-x4plus · '
        'laminate before comparing: lamination darkens the midtones.',
      );
      expect(texts, contains('×4: upscale x'));
      expect(
        texts,
        contains('No upscale · Neutral · Midtones 0 · Vibrance 0%'),
      );
    });

    test('the English calibration sheet names its back page', () {
      expect(_texts(en['calibration A4']!), ['Back']);
      expect(
        _texts(en['calibration A4 Silhouette']!),
        contains(startsWith('Silhouette template ')),
      );
    });
  });

  group('FT-130 L3 (AC-11, Q1) — the cubit writes the sheets in the language '
      'shown', () {
    late ForgeHarness h;

    setUp(() {
      h = ForgeHarness();
      registerFallbackValue(const CardKey('x'));
      registerFallbackValue(
        CardFace(side: FaceSide.front, imageUrl: Uri.parse('https://x')),
      );
      when(
        () => h.resolver.resolve(any(), onProgress: any(named: 'onProgress')),
      ).thenAnswer(
        (_) async => ResolveResult(
          resolved: {_resolvedKambal.key: _resolvedKambal},
          notFound: const [],
        ),
      );
      when(() => h.images.fetch(any(), any())).thenAnswer(
        (_) async =>
            const CachedImage(path: '/cache/kambal.png', fromCache: true),
      );
    });

    List<String> written() {
      final captured = verify(
        () => h.pdfWriter.write(
          pdfPath: any(named: 'pdfPath'),
          plan: captureAny(named: 'plan'),
          onProgress: any(named: 'onProgress'),
        ),
      ).captured;
      return _texts(captured.single as PrintPlan);
    }

    for (final (language, strings, unavailable, back) in [
      ('French', const AppStringsFr(), '×2 : upscale indisponible', 'Verso'),
      ('English', const AppStringsEn(), '×2: upscale unavailable', 'Back'),
    ]) {
      blocTest<ForgeCubit, ForgeState>(
        'colour sheet in $language',
        build: () => h.build()..strings = strings,
        act: (c) async {
          c.pasteText('1 Kambal, Profiteering Mayor (OTJ) 211');
          c.setPaper(PaperSize.a4);
          await c.buildColorSheet();
        },
        verify: (_) => expect(written(), contains(unavailable)),
      );

      blocTest<ForgeCubit, ForgeState>(
        'calibration sheet in $language',
        build: () => h.build()..strings = strings,
        act: (c) {
          c.setPaper(PaperSize.a4);
          c.setDuplex(Duplex.longEdge);
          return c.buildCalibrationSheet();
        },
        verify: (_) => expect(written(), [back]),
      );
    }
  });

  group('FT-130 (pivot Q1) — the cubit asks for the proxy sheet in the '
      'language shown', () {
    for (final (language, strings, texts) in [
      ('French', const AppStringsFr(), const SheetTextsFr()),
      ('English', const AppStringsEn(), const SheetTextsEn()),
    ]) {
      test(language, () async {
        final h = ForgeHarness();
        final cubit = h.build()..strings = strings;
        addTearDown(cubit.close);
        await cubit.start();
        cubit.pasteText('1 Sol Ring (C21) 263');
        await cubit.forge();
        expect(h.pipeline.requests.single.sheetTexts, same(texts));
      });
    }
  });
}
