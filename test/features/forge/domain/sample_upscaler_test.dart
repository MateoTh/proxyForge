import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/upscale_job.dart';
import 'package:proxyforge/features/forge/domain/sample_upscaler.dart';

import '../../../support/forge_fakes.dart' show readyEngine;
import '../../../support/orchestrator_fakes.dart';

void main() {
  const key = CardKey('otj-211');
  const model = 'realesrgan-x4plus';

  group('SampleUpscaler — FT-061 AC-3', () {
    test('Already cached: the engine is not started', () async {
      final cache = FakeUpscaleCache(
        entries: {
          FakeUpscaleCache.id(key, FaceSide.front, model, Scale.x2):
              '/ucache/x2.png',
        },
      );
      final runner = FakeRunner();
      final ws = FakeWorkspaceFactory(FakeWorkspace());
      final path =
          await SampleUpscaler(
            cache: cache,
            runner: runner,
            workspaces: ws,
          ).upscale(
            key: key,
            side: FaceSide.front,
            rawPath: '/raw/otj-211.png',
            engine: readyEngine,
            model: model,
            scale: Scale.x2,
          );
      expect(path, '/ucache/x2.png');
      expect(runner.jobs, isEmpty);
      expect(ws.created, 0);
    });

    test('Computed, then stored in the cache', () async {
      final workspace = FakeWorkspace(existing: {'/work/upscaled/otj-211.png'});
      final cache = FakeUpscaleCache();
      final runner = FakeRunner();
      final path =
          await SampleUpscaler(
            cache: cache,
            runner: runner,
            workspaces: FakeWorkspaceFactory(workspace),
          ).upscale(
            key: key,
            side: FaceSide.front,
            rawPath: '/raw/otj-211.png',
            engine: readyEngine,
            model: model,
            scale: Scale.x4,
          );
      expect(path, '/ucache/$model-x4/otj-211.png');
      expect(workspace.copies, [('/raw/otj-211.png', 'otj-211.png')]);
      expect(runner.jobs.single.scale, Scale.x4);
      expect(runner.jobs.single.model, model);
      expect(cache.stores, [
        ('$model-x4/otj-211.png', '/work/upscaled/otj-211.png'),
      ]);
      expect(workspace.disposed, 1);
    });

    test(
      'Engine failure or missing output: null, workspace released',
      () async {
        for (final (outcome, existing) in [
          (const UpscaleFailed('boom'), {'/work/upscaled/otj-211.png'}),
          (const UpscaleSucceeded(), <String>{}),
        ]) {
          final workspace = FakeWorkspace(existing: existing);
          final cache = FakeUpscaleCache();
          final path =
              await SampleUpscaler(
                cache: cache,
                runner: FakeRunner(outcome: outcome),
                workspaces: FakeWorkspaceFactory(workspace),
              ).upscale(
                key: key,
                side: FaceSide.front,
                rawPath: '/raw/otj-211.png',
                engine: readyEngine,
                model: model,
                scale: Scale.x2,
              );
          expect(path, isNull);
          expect(cache.stores, isEmpty);
          expect(workspace.disposed, 1);
        }
      },
    );
  });
}
