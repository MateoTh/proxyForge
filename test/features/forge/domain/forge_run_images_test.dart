import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/forge_orchestrator.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/models/upscale_job.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_request.dart';

import '../../../support/forge_fakes.dart' show readyEngine;
import '../../../support/orchestrator_fakes.dart';
import '../../../support/game_fakes.dart';

/// FT-096 AC-2 / AC-3 : le pipeline nomme les images du run et dit
/// lesquelles sont upscalées (grille de l'écran En cours).

CardFace _face(String file, [FaceSide side = FaceSide.front]) =>
    CardFace(side: side, imageUrl: Uri.parse('https://c/$file.png'));

final _bolt = ResolvedCard(
  key: const CardKey('2ed-162'),
  name: 'Lightning Bolt',
  faces: [_face('bolt')],
);
final _delver = ResolvedCard(
  key: const CardKey('isd-51'),
  name: 'Delver of Secrets // Insectile Aberration',
  faces: [_face('d1'), _face('d2', FaceSide.back)],
);
final _ring = ResolvedCard(
  key: const CardKey('c21-263'),
  name: 'Sol Ring',
  faces: [_face('ring')],
);

const _deck =
    '1 Lightning Bolt (2ED) 162\n'
    '1 Delver of Secrets (ISD) 51\n'
    '1 Sol Ring (C21) 263';

const _outputs = {
  '/work/upscaled/2ed-162.png',
  '/work/upscaled/isd-51.png',
  '/work/upscaled/isd-51-back.png',
  '/work/upscaled/c21-263.png',
};

class _Rig {
  _Rig({
    FakeRunner? runner,
    FakeUpscaleCache? upscaleCache,
    Set<String>? existing,
  }) : runner = runner ?? FakeRunner(),
       upscaleCache = upscaleCache ?? FakeUpscaleCache(),
       workspace = FakeWorkspace(existing: existing ?? {..._outputs});

  final FakeRunner runner;
  final FakeUpscaleCache upscaleCache;
  final FakeWorkspace workspace;

  Stream<ForgeEvent> run() =>
      ForgeOrchestrator(
        game: testGame(
          resolver: FakeResolver(
            result: ResolveResult(
              resolved: {
                _bolt.key: _bolt,
                _delver.key: _delver,
                _ring.key: _ring,
              },
              notFound: const [],
            ),
          ),
          tokenResolver: FakeTokenResolver(),
        ),
        cache: FakeCache(),
        workspaces: FakeWorkspaceFactory(workspace),
        runner: runner,
        pdfWriter: FakePdfWriter(),
        upscaleCache: upscaleCache,
        textWriter: FakeTextWriter(),
      ).run(
        const ForgeRequest(
          text: _deck,
          settings: ForgeSettings(
            outputDir: '/out',
            model: 'upscayl-standard-4x',
          ),
          baseName: 'deck',
          engine: readyEngine,
        ),
      );
}

void main() {
  group('FT-096 AC-2 — le pipeline nomme les images', () {
    test('AC-2 - DownloadStarted lists one name per image, in order', () async {
      final events = await _Rig().run().toList();

      final started = events.whereType<DownloadStarted>().single;
      expect(started.names, [
        'Lightning Bolt',
        'Delver of Secrets // Insectile Aberration',
        'Delver of Secrets // Insectile Aberration',
        'Sol Ring',
      ]);
      final i = events.indexOf(started);
      expect(events[i - 1], isA<ResolveCompleted>());
      expect(events[i + 1], isA<DownloadProgress>());
    });

    test('AC-2 - Each DownloadProgress carries the image path', () async {
      final events = await _Rig().run().toList();

      expect(events.whereType<DownloadProgress>().map((e) => e.path), [
        '/cache/2ed-162.png',
        '/cache/isd-51.png',
        '/cache/isd-51-back.png',
        '/cache/c21-263.png',
      ]);
    });

    test('AC-2 - ResolveCompleted counts the resolved cards', () async {
      final events = await _Rig().run().toList();

      expect(events.whereType<ResolveCompleted>().single.found, 3);
    });
  });

  group('FT-096 AC-3 — le pipeline dit les images upscalées', () {
    test(
      'AC-3 - UpscaleStarted lists the images taken from the cache',
      () async {
        final rig = _Rig(
          upscaleCache: FakeUpscaleCache(
            entries: {
              'upscayl-standard-4x-x2/2ed-162.png': '/ucache/2ed-162.png',
              'upscayl-standard-4x-x2/c21-263.png': '/ucache/c21-263.png',
            },
          ),
        );

        final events = await rig.run().toList();

        final started = events.whereType<UpscaleStarted>().single;
        expect(started.reused, 2);
        expect(started.ready, {0, 3});
      },
    );

    test(
      'AC-3 - An engine output on disk becomes UpscaleImagesReady',
      () async {
        final rig = _Rig(
          runner: FakeRunner(outcome: null),
          upscaleCache: FakeUpscaleCache(
            entries: {
              'upscayl-standard-4x-x2/2ed-162.png': '/ucache/2ed-162.png',
            },
          ),
          existing: {},
        );
        final events = <ForgeEvent>[];
        final done = rig.run().listen(events.add).asFuture<void>();
        while (rig.runner.process == null) {
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }
        final process = rig.runner.process!;

        // Une image comptée par le moteur, sa sortie pas encore écrite :
        // rien n'est annoncé.
        process.tick(1, 0);
        await Future<void>.delayed(const Duration(milliseconds: 10));
        expect(events.whereType<UpscaleImagesReady>(), isEmpty);

        // La sortie du verso de Delver (index 2) apparaît.
        rig.workspace.existing.add('/work/upscaled/isd-51-back.png');
        process.tick(1, 0.4);
        await Future<void>.delayed(const Duration(milliseconds: 10));
        expect(events.whereType<UpscaleImagesReady>().last.indexes, {0, 2});

        rig.workspace.existing.addAll(_outputs);
        process.finish(const UpscaleSucceeded());
        await done;
        expect(events.whereType<UpscaleCompleted>(), hasLength(1));
        // Jamais après la fin de l'upscale.
        final completed = events.indexWhere((e) => e is UpscaleCompleted);
        expect(
          events.sublist(completed).whereType<UpscaleImagesReady>(),
          isEmpty,
        );
      },
    );
  });
}
