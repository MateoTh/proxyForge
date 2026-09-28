import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/color_correction.dart';
import 'package:proxyforge/features/forge/domain/models/border_color.dart';
import 'package:proxyforge/features/forge/domain/models/cached_image.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/models/related_part.dart';
import 'package:proxyforge/features/forge/domain/models/render_sample.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/models/scryfall_error.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';

import '../../../../support/forge_fakes.dart';

const _deck = '''
1 Treasure (TOTJ) 4
1 Kambal, Profiteering Mayor (OTJ) 211
4 Lightning Bolt (2ED) 162
''';

final _frontUrl = Uri.parse('https://cards.scryfall.io/png/front/kambal.png');
final _thumbUrl = Uri.parse(
  'https://cards.scryfall.io/normal/front/kambal.jpg',
);

final _treasure = ResolvedCard(
  key: const CardKey('totj-4'),
  name: 'Treasure',
  faces: [
    CardFace(side: FaceSide.front, imageUrl: Uri.parse('https://c/t.png')),
  ],
  kind: CardKind.token,
);

final _kambal = ResolvedCard(
  key: const CardKey('otj-211'),
  name: 'Kambal, Profiteering Mayor',
  faces: [CardFace(side: FaceSide.front, imageUrl: _frontUrl)],
  thumbnailUrl: _thumbUrl,
  set: 'otj',
  number: '211',
  borderColor: BorderColor.black,
);

void main() {
  late ForgeHarness h;

  setUp(() {
    h = ForgeHarness();
    registerFallbackValue(const CardKey('x'));
    registerFallbackValue(
      CardFace(side: FaceSide.front, imageUrl: Uri.parse('https://x')),
    );
    when(() => h.resolver.resolve(any(), onProgress: any(named: 'onProgress')))
        .thenAnswer(
          (_) async => ResolveResult(
            resolved: {_treasure.key: _treasure, _kambal.key: _kambal},
            notFound: const [],
          ),
        );
    when(() => h.images.fetch(any(), any())).thenAnswer(
      (_) async =>
          const CachedImage(path: '/cache/kambal.png', fromCache: true),
    );
  });

  group('Colour settings — FT-060 AC-2', () {
    blocTest<ForgeCubit, ForgeState>(
      'Presets and custom values land in the print settings',
      build: () => h.build(),
      act: (c) {
        c.setColorPreset(ColorPreset.vivid);
        c.setColorPreset(ColorPreset.custom);
        c.setCustomMidtones(20);
        c.setCustomVibrance(15);
      },
      verify: (c) {
        final print = c.state.settings.print;
        expect(print.colorPreset, ColorPreset.custom);
        expect(
          print.colorCorrection,
          const ColorCorrection(midtones: 20, vibrance: 15),
        );
      },
    );
  });

  group('Render sample — FT-060 AC-5', () {
    blocTest<ForgeCubit, ForgeState>(
      'No decklist: stays "none", no network',
      build: () => h.build(),
      act: (c) => c.loadRenderSample(),
      expect: () => const <ForgeState>[],
      verify: (c) {
        expect(c.state.renderSample, const RenderSampleNone());
        verifyNever(
          () => h.resolver.resolve(any(), onProgress: any(named: 'onProgress')),
        );
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'The first non-extra card is retained',
      build: () => h.build(),
      act: (c) async {
        c.pasteText(_deck);
        await c.loadRenderSample();
      },
      skip: 1,
      expect: () => [
        isA<ForgeState>().having(
          (s) => s.renderSample,
          'loading',
          const RenderSampleLoading(),
        ),
        isA<ForgeState>().having(
          (s) => s.renderSample,
          'ready',
          RenderSampleReady(
            RenderSample(
              key: const CardKey('otj-211'),
              name: 'Kambal, Profiteering Mayor',
              code: 'OTJ 211',
              thumbnailUrl: _thumbUrl,
              front: CardFace(side: FaceSide.front, imageUrl: _frontUrl),
              borderColor: BorderColor.black,
            ),
          ),
        ),
      ],
      verify: (c) {
        final entries =
            verify(
                  () => h.resolver.resolve(
                    captureAny(),
                    onProgress: any(named: 'onProgress'),
                  ),
                ).captured.single
                as List<DeckEntry>;
        expect(entries, hasLength(3), reason: 'au plus 5 entrées');
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'A second call for the same decklist does not resolve again',
      build: () => h.build(),
      act: (c) async {
        c.pasteText(_deck);
        await c.loadRenderSample();
        await c.loadRenderSample();
      },
      verify: (c) {
        verify(
          () => h.resolver.resolve(any(), onProgress: any(named: 'onProgress')),
        ).called(1);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'Changing the decklist forgets the sample',
      build: () => h.build(),
      act: (c) async {
        c.pasteText(_deck);
        await c.loadRenderSample();
        c.pasteText('1 Sol Ring (C21) 263');
      },
      verify: (c) => expect(c.state.renderSample, const RenderSampleNone()),
    );

    blocTest<ForgeCubit, ForgeState>(
      'No eligible card or a Scryfall error: failed',
      build: () {
        when(
          () => h.resolver.resolve(any(), onProgress: any(named: 'onProgress')),
        ).thenThrow(
          const ScryfallNetworkError(attempts: 3, timeoutSeconds: 30),
        );
        return h.build();
      },
      act: (c) async {
        c.pasteText(_deck);
        await c.loadRenderSample();
      },
      verify: (c) => expect(c.state.renderSample, isA<RenderSampleFailed>()),
    );
  });

  group('Colour sheet — FT-060 AC-10', () {
    const path = '/out/proxyforge-planche-couleur.pdf';

    PrintPlan capturedPlan() {
      final captured = verify(
        () => h.pdfWriter.write(
          pdfPath: captureAny(named: 'pdfPath'),
          plan: captureAny(named: 'plan'),
          onProgress: any(named: 'onProgress'),
        ),
      ).captured;
      expect(captured.first, path);
      return captured[1] as PrintPlan;
    }

    List<String> texts(PrintPlan plan) => [
      for (final t in plan.pages.single.texts) t.text,
    ];

    blocTest<ForgeCubit, ForgeState>(
      'Writes the sheet in the output folder, then opens it',
      build: () => h.build(),
      act: (c) async {
        c.pasteText(_deck);
        c.setPaper(PaperSize.a4);
        c.setColorPreset(ColorPreset.vivid);
        await c.buildColorSheet();
      },
      verify: (c) {
        expect(c.state.colorSheet, const ColorSheetReady(path));
        final plan = capturedPlan();
        final slots = plan.pages.single.slots;
        expect(slots, hasLength(9));
        expect(slots.where((s) => s.row == 0).map((s) => s.imagePath).toSet(), {
          '/cache/kambal.png',
        });
        // Moteur pas encore détecté (`start` non appelé) : indisponible.
        expect(slots.where((s) => s.row > 0 && s.imagePath != null), isEmpty);
        expect(
          texts(plan),
          containsAll(<String>[
            '×2 : upscale indisponible',
            '×4 : upscale indisponible',
          ]),
        );
        verify(
          () => h.images.fetch(
            const CardKey('otj-211'),
            CardFace(side: FaceSide.front, imageUrl: _frontUrl),
          ),
        ).called(1);
        verify(() => h.revealer.open(path)).called(1);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'FT-061 AC-4 - Engine ready: ×2 then ×4, cached, nine cards',
      build: () => h.build(),
      act: (c) async {
        await c.start();
        c.pasteText(_deck);
        c.setPaper(PaperSize.a4);
        await c.buildColorSheet();
      },
      expect: () => contains(
        isA<ForgeState>().having(
          (s) => s.colorSheet,
          'upscaling',
          const ColorSheetRunning(upscaling: true),
        ),
      ),
      verify: (c) {
        expect(c.state.colorSheet, const ColorSheetReady(path));
        expect([for (final j in h.runner.jobs) j.scale], [Scale.x2, Scale.x4]);
        final slots = capturedPlan().pages.single.slots;
        String? image(int row) =>
            slots.firstWhere((s) => s.row == row).imagePath;
        expect(image(0), '/cache/kambal.png');
        expect(image(1), '/ucache/realesrgan-x4plus-x2/otj-211.png');
        expect(image(2), '/ucache/realesrgan-x4plus-x4/otj-211.png');
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'FT-061 AC-4 - "Ne pas upscaler": no engine run, rows say why',
      build: () => h.build(),
      act: (c) async {
        await c.start();
        c.setSkipUpscale(true);
        c.pasteText(_deck);
        c.setPaper(PaperSize.a4);
        await c.buildColorSheet();
      },
      verify: (c) {
        expect(h.runner.jobs, isEmpty);
        expect(
          texts(capturedPlan()),
          containsAll(<String>[
            '×2 : upscale désactivé',
            '×4 : upscale désactivé',
          ]),
        );
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'FT-067 AC-1 - A3 (default paper), Échelle ×2 (default): one ×2 run, '
      'sixteen cards and the strip',
      build: () => h.build(),
      act: (c) async {
        await c.start();
        c.pasteText(_deck);
        await c.buildColorSheet();
      },
      expect: () => contains(
        isA<ForgeState>().having(
          (s) => s.colorSheet,
          'upscaling',
          const ColorSheetRunning(upscaling: true, scales: '×2'),
        ),
      ),
      verify: (c) {
        expect(c.state.settings.print.paper, PaperSize.a3);
        expect(c.state.settings.scale, Scale.x2);
        expect([for (final j in h.runner.jobs) j.scale], [Scale.x2]);
        final plan = capturedPlan();
        final page = plan.pages.single;
        expect(page.slots, hasLength(16));
        expect(page.slots.map((s) => s.imagePath).toSet(), {
          '/ucache/realesrgan-x4plus-x2/otj-211.png',
        });
        expect(page.swatches, hasLength(18));
        expect(
          texts(plan)
              .any((t) => t.contains('· upscale ×2 realesrgan-x4plus ·')),
          isTrue,
        );
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'FT-067 AC-1 - A3 with Échelle ×3: one ×3 run',
      build: () => h.build(),
      act: (c) async {
        await c.start();
        c.pasteText(_deck);
        c.setScale(Scale.x3);
        await c.buildColorSheet();
      },
      verify: (c) {
        expect([for (final j in h.runner.jobs) j.scale], [Scale.x3]);
        expect(
          capturedPlan().pages.single.slots.map((s) => s.imagePath).toSet(),
          {'/ucache/realesrgan-x4plus-x3/otj-211.png'},
        );
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'Goes through "running" before "ready"',
      build: () => h.build(),
      act: (c) async {
        c.pasteText(_deck);
        await c.buildColorSheet();
      },
      verify: (c) {
        expect(c.state.colorSheet, isA<ColorSheetReady>());
      },
      expect: () => contains(
        isA<ForgeState>().having(
          (s) => s.colorSheet,
          'running',
          const ColorSheetRunning(),
        ),
      ),
    );

    blocTest<ForgeCubit, ForgeState>(
      'An image failure is surfaced and nothing is opened',
      build: () {
        when(() => h.images.fetch(any(), any()))
            .thenThrow(const FileSystemException('introuvable'));
        return h.build();
      },
      act: (c) async {
        c.pasteText(_deck);
        await c.buildColorSheet();
      },
      verify: (c) {
        expect(c.state.colorSheet, isA<ColorSheetFailed>());
        expect(
          (c.state.colorSheet! as ColorSheetFailed).reason,
          contains('introuvable'),
        );
        verifyNever(() => h.revealer.open(any()));
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'A press while writing is ignored',
      build: () => h.build(),
      act: (c) async {
        c.pasteText(_deck);
        await Future.wait([c.buildColorSheet(), c.buildColorSheet()]);
      },
      verify: (c) {
        verify(
          () => h.pdfWriter.write(
            pdfPath: any(named: 'pdfPath'),
            plan: any(named: 'plan'),
            onProgress: any(named: 'onProgress'),
          ),
        ).called(1);
      },
    );
  });

  group('Preview print colours — FT-060 AC-12', () {
    blocTest<ForgeCubit, ForgeState>(
      'The toggle flips the preview flag, off by default',
      build: () => h.build(),
      act: (c) async {
        await c.start();
        c.pasteText(_deck);
        await c.openPreview();
        expect(c.state.preview!.printColors, isFalse);
        c.togglePreviewPrintColors();
      },
      verify: (c) => expect(c.state.preview!.printColors, isTrue),
    );
  });
}
