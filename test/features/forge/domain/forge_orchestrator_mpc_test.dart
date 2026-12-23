import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/forge_orchestrator.dart';
import 'package:proxyforge/features/forge/domain/game/game.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_failure.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/models/source_error.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_request.dart';

import '../../../support/forge_fakes.dart' show readyEngine;
import '../../../support/game_fakes.dart';
import '../../../support/mpc_fakes.dart';
import '../../../support/orchestrator_fakes.dart';

ResolvedCard _card(
  String set,
  String number,
  String name, {
  bool back = false,
}) => ResolvedCard(
  key: CardKey('$set-$number'),
  name: name,
  set: set,
  number: number,
  faces: [
    CardFace(side: FaceSide.front, imageUrl: Uri.parse('https://c/$set.png')),
    if (back)
      CardFace(
        side: FaceSide.back,
        imageUrl: Uri.parse('https://c/$set-b.png'),
      ),
  ],
);

final _cards = [
  _card('2ed', '162', 'Lightning Bolt'),
  _card('c21', '263', 'Sol Ring'),
  _card('isd', '51', 'Delver of Secrets // Insectile Aberration', back: true),
];

class _Rig {
  _Rig({FakeMpcImages? images, bool supported = true, Set<String>? outputs}) {
    this.images = images ?? FakeMpcImages();
    workspace = FakeWorkspace(existing: outputs);
    orchestrator = ForgeOrchestrator(
      game: testGame(
        resolver: FakeResolver(
          result: ResolveResult(
            resolved: {for (final c in _cards) c.key: c},
            notFound: const [],
          ),
        ),
        mpc: supported
            ? MpcSupport(catalog: FakeMpcCatalog(), images: this.images)
            : null,
      ),
      cache: cache,
      workspaces: FakeWorkspaceFactory(workspace),
      runner: runner,
      pdfWriter: pdf,
      upscaleCache: upscaleCache,
      textWriter: text,
    );
  }

  late final FakeMpcImages images;
  late final FakeWorkspace workspace;
  late final ForgeOrchestrator orchestrator;
  final cache = FakeCache();
  final runner = FakeRunner();
  final pdf = FakePdfWriter();
  final upscaleCache = FakeUpscaleCache();
  final text = FakeTextWriter();

  Future<List<ForgeEvent>> run(String deck, {bool upscale = false}) =>
      orchestrator.run(request(deck, upscale: upscale)).toList();

  ForgeRequest request(String deck, {bool upscale = false}) => ForgeRequest(
    text: deck,
    settings: ForgeSettings(
      outputDir: '/out',
      skipUpscale: !upscale,
      model: 'remacri-4x',
    ),
    baseName: 'deck',
    engine: readyEngine,
  );
}

/// FT-138 AC-11, AC-13 : la forge d'un art MPC.
void main() {
  test('an MPC art is printed instead of the printing, never fetched from '
      'Scryfall', () async {
    final rig = _Rig();
    await rig.run('1 Lightning Bolt (2ED) 162 [mpc: abc Dom]\n');
    expect(rig.pdf.images, ['/mpc/abc.jpg']);
    expect(rig.cache.calls, 0);
    expect(rig.images.fetched, ['abc']);
    expect(rig.text.writes.single.$2, contains('[mpc: abc Dom]'));
  });

  test(
    'without support, the tag is ignored and the printing is used',
    () async {
      final rig = _Rig(supported: false);
      await rig.run('1 Lightning Bolt (2ED) 162 [mpc: abc Dom]\n');
      expect(rig.pdf.images, ['/cache/2ed-162.png']);
    },
  );

  test('AC-21: without support, the run counts the arts left out, and the '
      'printed decklist keeps them on their own copies', () async {
    final rig = _Rig(supported: false);
    final events = await rig.run(
      '1 Lightning Bolt (2ED) 162 [mpc: abc Dom]\n'
      '3 Lightning Bolt (2ED) 162\n'
      '1 Delver (ISD) 51 [mpc: abc Dom] [mpc-verso: def Eve]\n',
    );
    expect(events.whereType<ResolveCompleted>().single.mpcUnavailable, 2);
    final written = rig.text.writes.single.$2;
    expect(
      written,
      stringContainsInOrder([
        '1 Lightning Bolt (2ED) 162 [mpc: abc Dom]\n',
        '3 Lightning Bolt (2ED) 162\n',
        '(ISD) 51 [mpc: abc Dom] [mpc-verso: def Eve]\n',
      ]),
    );
  });

  test('AC-21: with support, nothing is left out', () async {
    final rig = _Rig();
    final events = await rig.run('1 Lightning Bolt (2ED) 162 [mpc: abc Dom]\n');
    expect(events.whereType<ResolveCompleted>().single.mpcUnavailable, 0);
  });

  test('the Scryfall face of a half-MPC card keeps the cache of its '
      'printing', () async {
    final rig = _Rig();
    await rig.run('1 Delver (ISD) 51 [mpc: abc Dom]\n');
    expect(
      rig.pdf.images,
      unorderedEquals(['/mpc/abc.jpg', '/cache/isd-51-back.png']),
    );
  });

  test('AC-11: the engine only receives the Scryfall image, and every card '
      'keeps its place in the grid', () async {
    final rig = _Rig(outputs: {'/work/upscaled/c21-263.png'});
    final events = await rig.run(
      '1 Lightning Bolt (2ED) 162 [mpc: abc Dom]\n1 Sol Ring (C21) 263\n',
      upscale: true,
    );
    expect(
      [for (final (_, name) in rig.workspace.copies) name],
      ['c21-263.png'],
    );
    final names = events.whereType<DownloadStarted>().single.names;
    final ready = events.whereType<UpscaleStarted>().single.ready;
    expect({for (final i in ready) names[i]}, {'Lightning Bolt'});
    expect(events.whereType<UpscaleStarted>().single.reused, 0);
    expect(rig.pdf.images, contains('/mpc/abc.jpg'));
    expect(rig.pdf.images.any((p) => p.startsWith('/ucache/')), isTrue);
  });

  test('AC-11: a deck of MPC arts never starts the engine', () async {
    final rig = _Rig();
    final events = await rig.run(
      '1 Lightning Bolt (2ED) 162 [mpc: abc Dom]\n1 Sol Ring (C21) 263 [mpc: d E]\n',
      upscale: true,
    );
    expect(rig.runner.jobs, isEmpty);
    expect(events.whereType<UpscaleCompleted>(), hasLength(1));
    expect(events.whereType<UpscaleSkipped>(), isEmpty);
    expect(rig.pdf.images, ['/mpc/abc.jpg', '/mpc/d.jpg']);
  });

  for (final error in <SourceError>[
    const SourceRejected(status: 429, details: null),
    const SourceNetworkError(attempts: 1, timeoutSeconds: 30),
  ]) {
    test('AC-13: ${error.runtimeType} stops the forge at that image, and a '
        'new run resumes there', () async {
      final images = FakeMpcImages(failing: {'two'}, error: error);
      final rig = _Rig(images: images);
      const deck =
          '1 Lightning Bolt (2ED) 162 [mpc: one Dom]\n'
          '1 Sol Ring (C21) 263 [mpc: two Nyx]\n'
          '1 Delver (ISD) 51 [mpc: three Dom] [mpc-verso: four Dom]\n';
      final events = await rig.run(deck);
      final failure = (events.last as Failed).failure;
      expect(failure, const MpcImageFailed(card: 'Sol Ring', creator: 'Nyx'));
      expect(failure.retryable, isTrue);
      expect(images.fetched, ['one', 'two']);
      expect(rig.pdf.writes, 0);

      images.failing = {};
      await rig.run(deck);
      expect(images.fetched, ['one', 'two', 'two', 'three', 'four']);
      expect(rig.pdf.writes, 1);
    });
  }

  test('AC-13: cancelling during an MPC image cuts the download', () async {
    final images = FakeMpcImages(gate: Completer());
    final rig = _Rig(images: images);
    final sub = rig.orchestrator
        .run(rig.request('1 Lightning Bolt (2ED) 162 [mpc: one Dom]\n'))
        .listen((_) {});
    await pumpEventQueue();
    expect(images.fetched, ['one']);
    await sub.cancel();
    expect(images.aborted, 1);
    images.gate!.complete();
  });
}
