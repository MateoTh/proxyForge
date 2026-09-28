import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/models/border_color.dart';
import 'package:proxyforge/features/forge/domain/models/cached_image.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/illustration_box.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/domain/ports/illustration_blender.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';

import '../../../../support/forge_fakes.dart';

const _box = IllustrationBox(
  frame: '2015',
  x: 0.0767,
  y: 0.1129,
  width: 0.8476,
  height: 0.4429,
);

const _deck = '''
1 Kambal, Profiteering Mayor (OTJ) 211
1 Sol Ring (C21) 263
''';

final _kambal = ResolvedCard(
  key: const CardKey('otj-211'),
  name: 'Kambal, Profiteering Mayor',
  faces: [
    CardFace(side: FaceSide.front, imageUrl: Uri.parse('https://c/k.png')),
  ],
  set: 'otj',
  number: '211',
  borderColor: BorderColor.black,
  illustration: _box,
);

final _ring = ResolvedCard(
  key: const CardKey('c21-263'),
  name: 'Sol Ring',
  faces: [
    CardFace(side: FaceSide.front, imageUrl: Uri.parse('https://c/r.png')),
  ],
  set: 'c21',
  number: '263',
);

class _Blender implements IllustrationBlender {
  final List<(String, String, int)> calls = [];

  @override
  Future<String> blend({
    required CardKey key,
    required FaceSide side,
    required String rawPath,
    required String upscaledPath,
    required IllustrationBox box,
    required int percent,
    required String engine,
    required String model,
    required Scale scale,
  }) async {
    calls.add((rawPath, upscaledPath, percent));
    return '/blend/${key.value}-$percent.png';
  }
}

void main() {
  late ForgeHarness h;
  late _Blender blender;

  setUp(() {
    h = ForgeHarness();
    blender = _Blender();
    registerFallbackValue(const CardKey('x'));
    registerFallbackValue(
      CardFace(side: FaceSide.front, imageUrl: Uri.parse('https://x')),
    );
    when(() => h.resolver.resolve(any(), onProgress: any(named: 'onProgress')))
        .thenAnswer(
          (_) async => ResolveResult(
            resolved: {_kambal.key: _kambal, _ring.key: _ring},
            notFound: const [],
          ),
        );
    when(() => h.images.fetch(any(), any())).thenAnswer(
      (_) async =>
          const CachedImage(path: '/cache/kambal.png', fromCache: true),
    );
  });

  group('FT-063 AC-2 setting', () {
    test('Defaults to 100 %', () {
      expect(const ForgeSettings(outputDir: '/o').illustrationUpscale, 100);
    });

    blocTest<ForgeCubit, ForgeState>(
      'Values are stepped by 10 and clamped',
      build: () => h.build(),
      act: (c) => c
        ..setIllustrationUpscale(33)
        ..setIllustrationUpscale(140)
        ..setIllustrationUpscale(-5),
      expect: () => [
        for (final v in [30, 100, 0])
          isA<ForgeState>().having(
            (s) => s.settings.illustrationUpscale,
            'illustration',
            v,
          ),
      ],
    );
  });

  group('FT-063 AC-6 preview badge', () {
    blocTest<ForgeCubit, ForgeState>(
      'Unrecognised frames are flagged on their tile',
      build: () => h.build(),
      act: (c) async {
        await c.start();
        c.pasteText(_deck);
        await c.openPreview();
      },
      verify: (c) {
        final cards = c.state.preview!.cards;
        expect(
          cards.singleWhere((x) => x.name == 'Sol Ring').unknownFrame,
          isTrue,
        );
        expect(
          cards.singleWhere((x) => x.name.startsWith('Kambal')).unknownFrame,
          isFalse,
        );
      },
    );

    test('Changing printing carries the new frame', () {
      const card = PreviewCard(
        key: CardKey('c21-263'),
        originalKey: CardKey('c21-263'),
        name: 'Sol Ring',
        set: 'c21',
        number: '263',
        qty: 1,
        dfc: false,
        unknownFrame: true,
      );
      expect(
        card
            .withPrinting(
              set: 'cmr',
              number: '319',
              thumbnailUrl: null,
              unknownFrame: false,
            )
            .unknownFrame,
        isFalse,
      );
    });
  });

  group('FT-063 AC-7 colour sheet', () {
    PrintPlan written() =>
        verify(
              () => h.pdfWriter.write(
                pdfPath: any(named: 'pdfPath'),
                plan: captureAny(named: 'plan'),
                onProgress: any(named: 'onProgress'),
              ),
            ).captured.single
            as PrintPlan;

    blocTest<ForgeCubit, ForgeState>(
      'Below 100 %, the upscaled rows are blended and say so',
      build: () => h.build(illustrationBlender: blender),
      act: (c) async {
        await c.start();
        c.pasteText(_deck);
        c.setPaper(PaperSize.a3);
        c.setIllustrationUpscale(30);
        await c.buildColorSheet();
      },
      verify: (c) {
        expect(blender.calls, [
          ('/cache/kambal.png', '/ucache/realesrgan-x4plus-x2/otj-211.png', 30),
        ]);
        final page = written().pages.single;
        expect(page.slots.map((s) => s.imagePath).toSet(), {
          '/blend/otj-211-30.png',
        });
        expect(
          page.texts.where((t) => t.boxed).first.text,
          '×2 · illustration 30 % · Tons 0 · Vibrance 0 %',
        );
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      '100 %: no blend',
      build: () => h.build(illustrationBlender: blender),
      act: (c) async {
        await c.start();
        c.pasteText(_deck);
        await c.buildColorSheet();
      },
      verify: (c) {
        expect(blender.calls, isEmpty);
        expect(
          written().pages.single.texts.where((t) => t.boxed).first.text,
          '×2 · Tons 0 · Vibrance 0 %',
        );
      },
    );
  });

  group('FT-069 AC-3 blend progress in step 4', () {
    StepProgress upscale(ForgeState s) =>
        s.steps.singleWhere((x) => x.step == ForgeStep.upscale);

    blocTest<ForgeCubit, ForgeState>(
      'Active with the current card, then done',
      build: () => h.build(),
      act: (c) async {
        await c.start();
        c.pasteText(_deck);
        c.setIllustrationUpscale(50);
        await c.forge();
        h.pipeline
          ..emit(const UpscaleCompleted())
          ..emit(const BlendProgress(done: 32, total: 75, percent: 50));
        await Future<void>.delayed(Duration.zero);
        final mid = upscale(c.state);
        expect(mid.status, StepStatus.active);
        expect(
          mid.detail,
          'realesrgan-x4plus, ×2 · illustration 50 % · 33 / 75',
        );
        expect(mid.fraction, closeTo(32 / 75, 1e-9));
        h.pipeline.emit(const BlendProgress(done: 75, total: 75, percent: 50));
        await Future<void>.delayed(Duration.zero);
      },
      verify: (c) {
        final end = upscale(c.state);
        expect(end.status, StepStatus.done);
        expect(end.detail, 'realesrgan-x4plus, ×2 · illustration 50 %');
      },
    );
  });
}
