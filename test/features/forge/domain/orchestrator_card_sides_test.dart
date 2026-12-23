import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/forge_orchestrator.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_request.dart';

import '../../../support/forge_fakes.dart' show readyEngine;
import '../../../support/game_fakes.dart';
import '../../../support/orchestrator_fakes.dart';

/// FT-139 AC-7 : une face non imprimée n'est ni téléchargée ni agrandie.
CardFace _face(String file, [FaceSide side = FaceSide.front]) =>
    CardFace(side: side, imageUrl: Uri.parse('https://c/$file.png'));

final _valki = ResolvedCard(
  key: const CardKey('khm-114'),
  name: 'Valki, God of Lies',
  faces: [_face('v1'), _face('v2', FaceSide.back)],
  identity: 'OV',
  set: 'khm',
  number: '114',
);
final _delver = ResolvedCard(
  key: const CardKey('isd-51'),
  name: 'Delver of Secrets',
  faces: [_face('d1'), _face('d2', FaceSide.back)],
  identity: 'OD',
  set: 'isd',
  number: '51',
);

Future<
  ({List<ForgeEvent> events, FakeWorkspace ws, FakePdfWriter pdf, String text})
>
_run(String deck, {TwoSidedPrint twoSided = TwoSidedPrint.both}) async {
  final ws = FakeWorkspace(
    existing: {
      for (final f in ['khm-114', 'khm-114-back', 'isd-51', 'isd-51-back'])
        '/work/upscaled/$f.png',
    },
  );
  final pdf = FakePdfWriter();
  final text = FakeTextWriter();
  final events =
      await ForgeOrchestrator(
            game: testGame(
              resolver: FakeResolver(
                result: ResolveResult(
                  resolved: {_valki.key: _valki, _delver.key: _delver},
                  notFound: const [],
                ),
              ),
              tokenResolver: FakeTokenResolver(),
            ),
            cache: FakeCache(),
            workspaces: FakeWorkspaceFactory(ws),
            runner: FakeRunner(),
            pdfWriter: pdf,
            upscaleCache: FakeUpscaleCache(),
            textWriter: text,
          )
          .run(
            ForgeRequest(
              text: deck,
              settings: ForgeSettings(
                outputDir: '/out',
                model: 'upscayl-standard-4x',
                print: PrintSettings(duplex: Duplex.off, twoSided: twoSided),
              ),
              baseName: 'deck',
              engine: readyEngine,
            ),
          )
          .toList();
  return (events: events, ws: ws, pdf: pdf, text: text.writes.last.$2);
}

void main() {
  List<String> names(FakeWorkspace ws) => [for (final c in ws.copies) c.$2];

  test('Scenario: la face non imprimée', () async {
    final r = await _run(
      '1 Valki, God of Lies (KHM) 114 [côtés: avant]\n'
      '1 Delver of Secrets (ISD) 51\n',
    );
    expect(r.events.whereType<DownloadStarted>().single.names, [
      'Valki, God of Lies',
      'Delver of Secrets',
      'Delver of Secrets',
    ]);
    expect(r.events.whereType<DownloadProgress>().last.total, 3);
    expect(names(r.ws), ['khm-114.png', 'isd-51.png', 'isd-51-back.png']);
    expect(r.pdf.images, hasLength(3));
  });

  test('« Arrière »: the front is neither fetched nor needed', () async {
    final r = await _run('2 Valki, God of Lies (KHM) 114 [côtés: arrière]\n');
    expect(names(r.ws), ['khm-114-back.png']);
    expect(r.pdf.images, hasLength(2));
    expect(r.pdf.images.toSet().single, contains('khm-114-back'));
  });

  test('one copy of two (Q8): both faces fetched once, three images', () async {
    final r = await _run(
      '1 Valki, God of Lies (KHM) 114 [côtés: arrière]\n'
      '1 Valki, God of Lies (KHM) 114\n',
    );
    expect(names(r.ws), ['khm-114.png', 'khm-114-back.png']);
    expect(r.pdf.images, hasLength(3));
    expect(
      r.text,
      '1 Valki, God of Lies (KHM) 114 [côtés: arrière]\n'
      '1 Valki, God of Lies (KHM) 114\n',
    );
  });

  test('the setting of the deck too (Q7)', () async {
    final r = await _run(
      '1 Valki, God of Lies (KHM) 114 [côtés: les deux]\n'
      '1 Delver of Secrets (ISD) 51\n',
      twoSided: TwoSidedPrint.back,
    );
    expect(names(r.ws), ['khm-114.png', 'khm-114-back.png', 'isd-51-back.png']);
  });

  test('FT-139 AC-6 — the decklist beside the PDF carries it', () async {
    final r = await _run(
      '1 Valki, God of Lies (KHM) 114 [sides: front]\n'
      '1 Delver of Secrets (ISD) 51\n',
    );
    expect(
      r.text,
      '1 Valki, God of Lies (KHM) 114 [côtés: avant]\n'
      '1 Delver of Secrets (ISD) 51\n',
    );
  });
}
