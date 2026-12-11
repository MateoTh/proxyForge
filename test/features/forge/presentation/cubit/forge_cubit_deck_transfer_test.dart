import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/data/deck_archive_codec.dart';
import 'package:proxyforge/features/forge/domain/deck_archive/deck_archive.dart';
import 'package:proxyforge/features/forge/domain/deck_archive/deck_import.dart';
import 'package:proxyforge/features/forge/domain/game/game_catalog.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/design.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/ports/pickers.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';

import '../../../../support/forge_fakes.dart';
import '../../../../support/game_fakes.dart';
import '../../../../support/orchestrator_fakes.dart';

/// Image au format carte d'une couleur donnée.
Uint8List png(int r) => img.encodePng(
  img.Image(width: 126, height: 176)..clear(img.ColorRgb8(r, 0, 0)),
  level: 1,
);

final bolt = ResolvedCard(
  key: const CardKey('2x2-117'),
  name: 'Lightning Bolt',
  faces: [
    CardFace(side: FaceSide.front, imageUrl: Uri.parse('https://c/b.png')),
  ],
  identity: 'OB',
  thumbnailUrl: Uri.parse('https://c/normal/b.jpg'),
  set: '2x2',
  number: '117',
);

Design or({Uint8List? front}) => Design(
  id: 'mine',
  name: 'Or',
  identity: 'OB',
  cardName: 'Lightning Bolt',
  createdAt: DateTime.utc(2026, 11, 4),
  frontPath: '/designs/mine-front.png',
  size: const ImageSize(126, 176),
);

const boltOr = '4 Lightning Bolt (2X2) 117 [perso: Or]\n';

/// Un deck du client : Lightning Bolt avec le design « Or ».
Uint8List clientZip({
  GameId game = GameId.magic,
  String decklist = boltOr,
  int red = 200,
  bool withDesign = true,
}) => encodeDeckArchive(
  DeckArchive(
    game: game,
    decklist: decklist,
    designs: [
      if (withDesign)
        ArchivedDesign(
          name: 'Or',
          identity: 'OB',
          cardName: 'Lightning Bolt',
          front: png(red),
          size: const ImageSize(126, 176),
        ),
    ],
  ),
);

void main() {
  late ForgeHarness h;

  setUp(() {
    h = ForgeHarness();
    when(() => h.resolver.resolve(any(), onProgress: any(named: 'onProgress')))
        .thenAnswer(
          (_) async =>
              ResolveResult(resolved: {bolt.key: bolt}, notFound: const []),
        );
  });

  ForgeCubit built() {
    final c = h.build();
    addTearDown(c.close);
    return c;
  }

  group('FT-121 AC-8 — export', () {
    test('AC-8 - exports the deck as <name>.zip with its designs', () async {
      h.designs.designs.add(or());
      h.designs.images['/designs/mine-front.png'] = png(10);
      final c = built();
      await c.start();
      c.loadFile(
        name: 'deck-test.txt',
        text: '${boltOr}1 Sol Ring (C21) 263\n',
      );
      final seen = <DeckExportStatus?>[];
      final sub = c.stream.listen((s) => seen.add(s.deckExport));
      await c.exportDeck();
      await sub.cancel();

      final (name, bytes, mime) = h.deckSaver.saved.single;
      expect(name, 'deck-test.zip');
      expect(mime, 'application/zip');
      final deck = decodeDeckArchive(bytes, games: {GameId.magic});
      expect(deck.decklist, '${boltOr}1 Sol Ring (C21) 263\n');
      expect(deck.app, '0.1.5');
      expect([for (final d in deck.designs) d.name], ['Or']);
      expect(seen.first, const DeckExportRunning());
      expect(
        c.state.deckExport,
        DeckExportDone(
          fileName: 'deck-test.zip',
          path: '/saved/deck-test.zip',
          cards: 5,
          designs: 1,
          bytes: bytes.length,
        ),
      );
    });

    test('AC-8 - a pasted decklist is exported as decklist.zip', () async {
      final c = built();
      await c.start();
      c.pasteText('4 Lightning Bolt (2X2) 117');
      await c.exportDeck();
      expect(h.deckSaver.saved.single.$1, 'decklist.zip');
      expect((c.state.deckExport! as DeckExportDone).designs, 0);
    });

    test('AC-8 - cancelling the save dialog leaves nothing', () async {
      h.deckSaver.cancel = true;
      final c = built();
      await c.start();
      c.pasteText('4 Lightning Bolt (2X2) 117');
      await c.exportDeck();
      expect(c.state.deckExport, isNull);
    });

    test('AC-8 - a write failure is reported', () async {
      h.deckSaver.error = const FileSystemLikeError('Disk full');
      final c = built();
      await c.start();
      c.pasteText('4 Lightning Bolt (2X2) 117');
      await c.exportDeck();
      expect(c.state.deckExport, isA<DeckExportFailed>());
    });

    test('AC-8 - the decklist alone, as .txt', () async {
      final c = built();
      await c.start();
      c.loadFile(name: 'deck-test.txt', text: boltOr);
      await c.saveDecklistText();
      final (name, bytes, mime) = h.deckSaver.saved.single;
      expect(name, 'deck-test.txt');
      expect(mime, 'text/plain');
      expect(utf8.decode(bytes), boltOr);
      expect(c.state.deckExport, isNull);
    });

    test('AC-8 - reveal and dismiss the exported file', () async {
      final c = built();
      await c.start();
      c.pasteText('4 Lightning Bolt (2X2) 117');
      await c.exportDeck();
      await c.revealExport();
      verify(() => h.revealer.reveal('/saved/decklist.zip')).called(1);
      c.dismissExport();
      expect(c.state.deckExport, isNull);
    });
  });

  group('FT-121 AC-9 — export refused', () {
    test('AC-9 - missing designs block the export, then are removed', () async {
      h.designs.designs.add(or());
      h.designs.images['/designs/mine-front.png'] = png(10);
      final c = built();
      await c.start();
      c.loadFile(
        name: 'deck-test.txt',
        text: '${boltOr}1 Sol Ring (C21) 263 [perso: Argent]\n',
      );
      await c.exportDeck();
      expect(h.deckSaver.saved, isEmpty);
      expect(c.state.deckExport, const DeckExportRefused(['Argent']));

      c.removeMissingDesigns();
      expect(c.state.input.text, '${boltOr}1 Sol Ring (C21) 263\n');
      expect((c.state.input as FileDecklist).name, 'deck-test.txt');
      expect(c.state.deckExport, isNull);
    });
  });

  group('FT-121 AC-10 — import', () {
    test('AC-10 - a ZIP without conflict opens the Aperçu', () async {
      final c = built();
      await c.start();
      final seen = <DeckImportStatus?>[];
      final sub = c.stream.listen((s) => seen.add(s.deckImport));
      await c.loadArchive(name: 'deck-client.zip', bytes: clientZip());
      await sub.cancel();

      expect(seen.first, const DeckImportReading('deck-client.zip'));
      expect(c.state.deckImport, isNull);
      expect(c.state.phase, ForgePhase.preview);
      expect(
        c.state.input,
        const FileDecklist(name: 'deck-client.zip', text: boltOr),
      );
      expect(h.designs.designs.single.name, 'Or');
      expect(
        c.state.importNotice,
        const DeckImportNotice(added: 1, replaced: 0),
      );
      expect(c.state.input.baseName, 'deck-client');

      c.dismissImportNotice();
      expect(c.state.importNotice, isNull);
    });

    test('AC-10 - the same design already in Mes designs is reused', () async {
      h.designs.designs.add(or());
      h.designs.images['/designs/mine-front.png'] = png(200);
      final c = built();
      await c.start();
      await c.loadArchive(name: 'deck-client.zip', bytes: clientZip(red: 200));
      expect(c.state.phase, ForgePhase.preview);
      expect(h.designs.designs, hasLength(1));
      expect(
        c.state.importNotice,
        const DeckImportNotice(added: 0, replaced: 0),
      );
    });

    test('AC-10 - a deck for another game switches the game', () async {
      final pokemon = fakeGame(
        resolver: FakeResolver(
          result: const ResolveResult(resolved: {}, notFound: []),
        ),
      );
      final c = h.build(
        games: GameCatalog({
          GameId.magic: () => h.magic,
          GameId.pokemon: () => pokemon,
        }),
      );
      addTearDown(c.close);
      await c.start();
      await c.loadArchive(
        name: 'pika.zip',
        bytes: clientZip(
          game: GameId.pokemon,
          decklist: '3 Pikachu svi-1\n',
          withDesign: false,
        ),
      );
      expect(c.game.id, GameId.pokemon);
      expect(c.state.input.text, '3 Pikachu svi-1\n');
      expect(
        c.state.importNotice,
        const DeckImportNotice(
          added: 0,
          replaced: 0,
          switchedFrom: GameId.magic,
          game: GameId.pokemon,
        ),
      );
    });

    test('AC-10 - leaving the Aperçu drops the import notice', () async {
      final c = built();
      await c.start();
      await c.loadArchive(name: 'deck-client.zip', bytes: clientZip());
      c.closePreview();
      expect(c.state.importNotice, isNull);
    });

    test('AC-10 - « Choisir un fichier… » accepts a deck .zip', () async {
      when(() => h.decklistPicker.pick(archives: true)).thenAnswer(
        (_) async => PickedDecklist(
          name: 'deck-client.zip',
          text: '',
          archive: clientZip(),
        ),
      );
      final c = built();
      await c.start();
      await c.pickFile(archives: true);
      expect(c.state.phase, ForgePhase.preview);
      expect(c.state.input.text, boltOr);
    });
  });

  group('FT-121 AC-11 — conflicts', () {
    setUp(() {
      h.designs.designs.add(or());
      h.designs.images['/designs/mine-front.png'] = png(10);
    });

    test(
      'AC-11 - a different image waits for a choice, nothing written',
      () async {
        final c = built();
        await c.start();
        c.pasteText('1 Sol Ring (C21) 263');
        await c.loadArchive(name: 'deck-client.zip', bytes: clientZip());
        final status = c.state.deckImport;
        expect(status, isA<DeckImportConflicts>());
        final conflicts = status! as DeckImportConflicts;
        expect(conflicts.fileName, 'deck-client.zip');
        expect(
          [for (final i in conflicts.plan.conflicts) i.incoming.name],
          ['Or'],
        );
        expect(conflicts.library.designs.single.name, 'Or');
        expect(h.designs.designs, hasLength(1));
        expect(c.state.phase, ForgePhase.idle);
        expect(c.state.input.text, '1 Sol Ring (C21) 263');
      },
    );

    test('AC-11 - rename imports under the new name', () async {
      final c = built();
      await c.start();
      await c.loadArchive(name: 'deck-client.zip', bytes: clientZip());
      await c.resolveImport(const {'Or': ConflictResolution.rename('Or 2')});
      expect(c.state.deckImport, isNull);
      expect(c.state.phase, ForgePhase.preview);
      expect(c.state.input.text, '4 Lightning Bolt (2X2) 117 [perso: Or 2]\n');
      expect([for (final d in h.designs.designs) d.name], ['Or', 'Or 2']);
      expect(
        c.state.importNotice,
        const DeckImportNotice(added: 1, replaced: 0),
      );
    });

    test('AC-11 - replace swaps my design', () async {
      final c = built();
      await c.start();
      await c.loadArchive(name: 'deck-client.zip', bytes: clientZip());
      await c.resolveImport(const {'Or': ConflictResolution.replace()});
      expect(h.designs.designs.single.name, 'Or');
      expect(h.designs.designs.single.id, isNot('mine'));
      expect(
        c.state.importNotice,
        const DeckImportNotice(added: 0, replaced: 1),
      );
    });

    test('AC-11 - cancel writes nothing and keeps the home', () async {
      final c = built();
      await c.start();
      c.pasteText('1 Sol Ring (C21) 263');
      await c.loadArchive(name: 'deck-client.zip', bytes: clientZip());
      c.cancelImport();
      expect(c.state.deckImport, isNull);
      expect(c.state.phase, ForgePhase.idle);
      expect(c.state.input.text, '1 Sol Ring (C21) 263');
      expect(h.designs.designs.single.id, 'mine');
    });

    test('AC-11 - cancel during the reading abandons it', () async {
      h.designs.designs.clear();
      final c = built();
      await c.start();
      final reading = c.loadArchive(
        name: 'deck-client.zip',
        bytes: clientZip(),
      );
      c.cancelImport();
      await reading;
      expect(c.state.deckImport, isNull);
      expect(c.state.phase, ForgePhase.idle);
      expect(h.designs.designs, isEmpty);
    });
  });

  group('FT-121 AC-12 — import errors', () {
    test('AC-12 - an unreadable file is refused, home unchanged', () async {
      final c = built();
      await c.start();
      c.pasteText('1 Sol Ring (C21) 263');
      await c.loadArchive(
        name: 'photo.zip',
        bytes: Uint8List.fromList(utf8.encode('pas un zip')),
      );
      expect(
        c.state.deckImport,
        const DeckImportFailed('photo.zip', error: DeckArchiveError.notZip),
      );
      expect(c.state.phase, ForgePhase.idle);
      expect(c.state.input.text, '1 Sol Ring (C21) 263');

      // Toucher la decklist referme l'erreur.
      c.pasteText('2 Sol Ring (C21) 263');
      expect(c.state.deckImport, isNull);
    });

    test('AC-12 - a write failure in Mes designs is reported', () async {
      h.designs.error = StateError('quota');
      final c = built();
      await c.start();
      await c.loadArchive(name: 'deck-client.zip', bytes: clientZip());
      expect(c.state.deckImport, const DeckImportFailed('deck-client.zip'));
      expect(c.state.phase, ForgePhase.idle);
      expect(c.state.input, isA<NoDecklist>());
    });
  });
}

/// Erreur d'écriture simulée.
class FileSystemLikeError implements Exception {
  const FileSystemLikeError(this.message);

  final String message;

  @override
  String toString() => message;
}
