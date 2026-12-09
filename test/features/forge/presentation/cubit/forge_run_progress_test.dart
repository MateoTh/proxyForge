import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/upscale_job.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';

import '../../../../support/forge_fakes.dart';

/// FT-096 AC-4 / AC-6 : l'état `run` (compteur, barre, images) au fil des
/// événements du pipeline.
void main() {
  late ForgeHarness h;
  late ForgeCubit c;

  setUp(() async {
    h = ForgeHarness();
    c = h.build();
    await c.start();
    c.pasteText('1 Sol Ring (C21) 263');
    await c.forge();
  });

  tearDown(() => c.close());

  const names = ['Bolt', 'Delver', 'Delver', 'Ring'];

  void download(int done, {int hits = 0}) => h.pipeline.emit(
    DownloadProgress(
      done: done,
      total: 4,
      cacheHits: hits,
      path: '/cache/$done.png',
    ),
  );

  void untilDownloaded() {
    h.pipeline.emitAll(const [
      ParseCompleted(lineCount: 3, cardCount: 3, unrecognized: []),
      ResolveProgress(uniqueCount: 3, batchIndex: 1, batchCount: 1),
      ResolveCompleted(notFound: [], found: 3),
      DownloadStarted(names: names),
    ]);
    for (var i = 1; i <= 4; i++) {
      download(i, hits: i > 2 ? 1 : 0);
    }
  }

  test('AC-4 - A new run starts with an empty RunProgress', () {
    expect(c.state.run, const RunProgress());
  });

  test('AC-2 - ResolveCompleted records the cards found', () {
    h.pipeline.emitAll(const [
      ParseCompleted(lineCount: 3, cardCount: 3, unrecognized: []),
      ResolveCompleted(notFound: [], found: 3),
    ]);
    expect(c.state.run.found, 3);
  });

  test('AC-6 - DownloadStarted lists the images, none on disk yet', () {
    h.pipeline.emit(const DownloadStarted(names: names));

    final run = c.state.run;
    expect(run.images.map((i) => i.name), names);
    expect(run.images.every((i) => i.path == null && !i.ready), isTrue);
    expect((run.done, run.total, run.fraction), (0, 4, 0));
  });

  test('AC-4 / AC-6 - DownloadProgress fills the counter and the path', () {
    h.pipeline.emit(const DownloadStarted(names: names));
    download(1);
    download(2, hits: 1);

    final run = c.state.run;
    expect((run.done, run.total), (2, 4));
    expect(run.fraction, 0.5);
    expect(run.cacheHits, 1);
    expect(run.imageCount, 4);
    expect(run.images.map((i) => i.path), [
      '/cache/1.png',
      '/cache/2.png',
      null,
      null,
    ]);
  });

  test(
    'AC-4 - Upscale counts the cached images, the bar follows the image',
    () {
      untilDownloaded();
      h.pipeline.emit(
        const UpscaleStarted(
          model: 'm',
          scale: Scale.x2,
          reused: 1,
          ready: {3},
        ),
      );
      expect((c.state.run.done, c.state.run.total), (1, 4));
      expect(c.state.run.fraction, 0.25);
      expect(c.state.run.images.map((i) => i.ready), [
        false,
        false,
        false,
        true,
      ]);

      h.pipeline.emit(const UpscaleProgress(done: 1, total: 3, fraction: 0.5));
      expect((c.state.run.done, c.state.run.total), (2, 4));
      expect(c.state.run.fraction, closeTo(2.5 / 4, 1e-9));
    },
  );

  test('AC-6 - UpscaleImagesReady marks the images, completion marks all', () {
    untilDownloaded();
    h.pipeline.emitAll(const [
      UpscaleStarted(model: 'm', scale: Scale.x2, reused: 1, ready: {3}),
      UpscaleImagesReady(indexes: {0, 3}),
    ]);
    expect(c.state.run.images.map((i) => i.ready), [true, false, false, true]);

    h.pipeline.emit(const UpscaleCompleted());
    expect(c.state.run.images.every((i) => i.ready), isTrue);
    expect((c.state.run.done, c.state.run.total), (4, 4));
    expect(c.state.run.fraction, 1);
  });

  test('AC-6 - A skipped upscale leaves every image ready', () {
    untilDownloaded();
    h.pipeline.emit(
      const UpscaleSkipped(reason: UpscaleSkipReason.skippedByUser),
    );
    expect(c.state.run.images.every((i) => i.ready), isTrue);
  });

  test('AC-4 - Blend and PDF progress drive the counter', () {
    untilDownloaded();
    h.pipeline.emitAll(const [
      UpscaleStarted(model: 'm', scale: Scale.x2),
      UpscaleCompleted(),
      BlendProgress(done: 1, total: 4, percent: 50),
    ]);
    expect((c.state.run.done, c.state.run.total), (1, 4));
    expect(c.state.run.fraction, 0.25);
    expect(c.state.run.blendPercent, 50);

    h.pipeline.emit(const PdfStarted());
    expect(c.state.run.fraction, isNull);

    h.pipeline.emit(const PdfProgress(done: 3, total: 4));
    expect((c.state.run.done, c.state.run.total), (3, 4));
    expect(c.state.run.fraction, 0.75);
  });

  test('AC-8 - The legacy step details are still fed (web, mobile)', () {
    untilDownloaded();
    expect(c.state.steps[2].detail, '4 / 4 images (1 depuis le cache)');
  });
}
