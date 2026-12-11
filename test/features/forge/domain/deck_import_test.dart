import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/deck_archive/deck_archive.dart';
import 'package:proxyforge/features/forge/domain/deck_archive/deck_import.dart';
import 'package:proxyforge/features/forge/domain/design_library.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/design.dart';

import '../../../support/orchestrator_fakes.dart';

Uint8List bytes(int seed) => Uint8List.fromList([seed, seed + 1, seed + 2]);

const size = ImageSize(126, 176);

Design mine(
  String id,
  String name, {
  String identity = 'oracle-sol',
  bool back = false,
  GameId game = GameId.magic,
}) => Design(
  id: id,
  name: name,
  identity: identity,
  cardName: 'Card $identity',
  createdAt: DateTime.utc(2026, 11, 1),
  frontPath: '/designs/$id-front.png',
  backPath: back ? '/designs/$id-back.png' : null,
  size: size,
  game: game,
);

ArchivedDesign incoming(
  String name, {
  String identity = 'oracle-sol',
  int seed = 1,
  int? backSeed,
}) => ArchivedDesign(
  name: name,
  identity: identity,
  cardName: 'Card $identity',
  front: bytes(seed),
  back: backSeed == null ? null : bytes(backSeed),
  size: size,
);

/// Magasin qui connaît les images de [designs] (graine = index + 1).
FakeDesignStore storeWith(List<Design> designs, Map<String, int> seeds) {
  final store = FakeDesignStore(designs: List.of(designs));
  for (final d in designs) {
    store.images[d.frontPath] = bytes(seeds[d.name]!);
    if (d.backPath case final back?) {
      store.images[back] = bytes(100 + seeds[d.name]!);
    }
  }
  return store;
}

class _FailsOnSecondAdd extends FakeDesignStore {
  _FailsOnSecondAdd() : super();
  int adds = 0;

  @override
  Future<Design> addPng({
    required String name,
    required String identity,
    required String cardName,
    required GameId game,
    required Uint8List front,
    required ImageSize size,
    Uint8List? back,
  }) {
    if (++adds == 2) throw StateError('disque plein');
    return super.addPng(
      name: name,
      identity: identity,
      cardName: cardName,
      game: game,
      front: front,
      size: size,
      back: back,
    );
  }
}

void main() {
  group('FT-121 AC-1 — collectDeckArchive', () {
    test(
      'AC-1 - only the designs the decklist cites, once, with images',
      () async {
        final or = mine('a', 'Or');
        final tolvada = mine(
          'b',
          'Tolvada nuit',
          identity: 'oracle-tolvada',
          back: true,
        );
        final unused = mine('c', 'Inutile');
        final store = storeWith(
          [or, tolvada, unused],
          {'Or': 1, 'Tolvada nuit': 2, 'Inutile': 3},
        );
        const decklist =
            '1 Sol Ring (C17) 223 [perso: Or]\n'
            '1 Lightning Bolt (2ED) 162\n'
            '1 Invasion of Tolvada (MOM) 241 [perso: Tolvada nuit]\n'
            '\n// Jetons\n'
            '1 Soldier (TMOM) 2 [perso:  or ] // Zombie (TMOM) 5 [perso: OR]\n';
        final deck = await collectDeckArchive(
          decklist: decklist,
          game: GameId.magic,
          library: DesignLibrary(store.designs),
          store: store,
          app: '0.1.5',
          createdAt: DateTime.utc(2026, 12, 11),
        );
        expect(deck.decklist, decklist);
        expect(deck.game, GameId.magic);
        expect(deck.app, '0.1.5');
        expect(deck.createdAt, DateTime.utc(2026, 12, 11));
        expect(deck.designs, [
          ArchivedDesign(
            name: 'Or',
            identity: 'oracle-sol',
            cardName: 'Card oracle-sol',
            front: bytes(1),
            size: size,
          ),
          ArchivedDesign(
            name: 'Tolvada nuit',
            identity: 'oracle-tolvada',
            cardName: 'Card oracle-tolvada',
            front: bytes(2),
            back: bytes(102),
            size: size,
          ),
        ]);
      },
    );

    test('AC-4 - a deck without custom design collects no image', () async {
      final store = storeWith([mine('a', 'Or')], {'Or': 1});
      final deck = await collectDeckArchive(
        decklist: '4 Lightning Bolt\n',
        game: GameId.magic,
        library: DesignLibrary(store.designs),
        store: store,
      );
      expect(deck.designs, isEmpty);
    });

    test(
      'AC-5 - a cited design missing from Mes designs blocks the export',
      () async {
        final store = storeWith([mine('a', 'Or')], {'Or': 1});
        expect(
          () => collectDeckArchive(
            decklist:
                '1 A [perso: Or]\n1 B [perso: Argent]\n1 C [perso: Bronze]\n',
            game: GameId.magic,
            library: DesignLibrary(store.designs),
            store: store,
          ),
          throwsA(
            isA<DeckArchiveException>()
                .having(
                  (e) => e.error,
                  'error',
                  DeckArchiveError.missingDesigns,
                )
                .having((e) => e.names, 'names', ['Argent', 'Bronze']),
          ),
        );
      },
    );
  });

  group('FT-121 AC-6 — planDeckImport', () {
    test('AC-6 - add, reuse or conflict, without writing', () async {
      final or = mine('a', 'Or');
      final argent = mine('b', 'Argent');
      final cuivre = mine('c', 'Cuivre', identity: 'oracle-other');
      final verso = mine('d', 'Verso', back: true);
      final store = storeWith(
        [or, argent, cuivre, verso],
        {'Or': 1, 'Argent': 2, 'Cuivre': 3, 'Verso': 4},
      );
      final archive = DeckArchive(
        game: GameId.pokemon,
        decklist: 'deck',
        designs: [
          incoming('OR', seed: 1), // même carte, même image : réutilisé
          incoming('Argent', seed: 9), // autre image
          incoming('Bronze', seed: 5), // nouveau
          incoming('Cuivre', seed: 3), // même image, autre carte
          incoming('Verso', seed: 4), // verso perso absent du ZIP
        ],
      );
      final plan = await planDeckImport(
        archive,
        DesignLibrary(store.designs),
        store,
      );
      expect(plan.game, GameId.pokemon);
      expect(plan.decklist, 'deck');
      expect(plan.items, [
        DesignImportItem(
          incoming: archive.designs[0],
          action: DesignImportAction.reuse,
          existing: or,
        ),
        DesignImportItem(
          incoming: archive.designs[1],
          action: DesignImportAction.conflict,
          existing: argent,
        ),
        DesignImportItem(
          incoming: archive.designs[2],
          action: DesignImportAction.add,
        ),
        DesignImportItem(
          incoming: archive.designs[3],
          action: DesignImportAction.conflict,
          existing: cuivre,
        ),
        DesignImportItem(
          incoming: archive.designs[4],
          action: DesignImportAction.conflict,
          existing: verso,
        ),
      ]);
      expect(
        [for (final c in plan.conflicts) c.incoming.name],
        ['Argent', 'Cuivre', 'Verso'],
      );
      expect(store.designs, hasLength(4));
    });
  });

  group('FT-121 AC-7 — resolving conflicts', () {
    late FakeDesignStore store;
    late DesignLibrary library;
    late DeckImportPlan plan;
    const decklist =
        '1 Sol Ring [perso: Argent]\n'
        '1 Soldier [perso: Bronze] // Zombie [perso: argent]\n';

    setUp(() async {
      store = storeWith(
        [
          mine('a', 'Argent'),
          mine('b', 'Argent 2'),
          mine('c', 'Cuivre', identity: 'oracle-other'),
        ],
        {'Argent': 1, 'Argent 2': 2, 'Cuivre': 3},
      );
      library = DesignLibrary(store.designs);
      plan = await planDeckImport(
        DeckArchive(
          game: GameId.magic,
          decklist: decklist,
          designs: [
            incoming('Argent', seed: 7, backSeed: 8),
            incoming('Bronze', seed: 5),
            incoming('Cuivre', seed: 6),
          ],
        ),
        library,
        store,
      );
    });

    test('AC-7 - proposed names avoid Mes designs and the ZIP', () {
      expect(proposedName('Argent', library, plan), 'Argent 3');
      expect(proposedName('Cuivre', library, plan), 'Cuivre 2');
      expect(proposedName('Bronze', DesignLibrary(const []), plan), 'Bronze 2');
    });

    test('AC-7 - invalid choices are reported per design', () {
      expect(resolutionErrors(plan, const {}, library), {
        'Argent': ResolutionError.missing,
        'Cuivre': ResolutionError.missing,
      });
      expect(
        resolutionErrors(plan, const {
          'Argent': ConflictResolution.rename('  '),
          'Cuivre': ConflictResolution.rename('Cu]ivre'),
        }, library),
        {
          'Argent': ResolutionError.nameEmpty,
          'Cuivre': ResolutionError.nameBracket,
        },
      );
      expect(
        resolutionErrors(plan, const {
          'Argent': ConflictResolution.rename('argent 2'), // pris chez moi
          'Cuivre': ConflictResolution.rename('BRONZE'), // nom du ZIP
        }, library),
        {
          'Argent': ResolutionError.nameTaken,
          'Cuivre': ResolutionError.nameTaken,
        },
      );
      expect(
        resolutionErrors(plan, const {
          'Argent': ConflictResolution.rename('Neuf'),
          'Cuivre': ConflictResolution.rename('neuf'), // deux fois le même
        }, library),
        {'Cuivre': ResolutionError.nameTaken},
      );
      expect(
        resolutionErrors(plan, const {
          'Argent': ConflictResolution.keepMine(),
          'Cuivre': ConflictResolution.keepMine(), // le mien : autre carte
        }, library),
        {'Cuivre': ResolutionError.otherCard},
      );
      expect(
        resolutionErrors(plan, const {
          'Argent': ConflictResolution.replace(),
          'Cuivre': ConflictResolution.replace(),
        }, library),
        isEmpty,
      );
    });

    test('AC-7 - rename adds the design and rewrites every tag', () async {
      final result = await applyDeckImport(
        plan,
        const {
          'Argent': ConflictResolution.rename('Argent 3'),
          'Cuivre': ConflictResolution.replace(),
        },
        library,
        store,
      );
      expect(
        result.decklist,
        '1 Sol Ring [perso: Argent 3]\n'
        '1 Soldier [perso: Bronze] // Zombie [perso: Argent 3]\n',
      );
      expect(result.game, GameId.magic);
      expect([for (final d in result.added) d.name], ['Argent 3', 'Bronze']);
      final argent3 = store.designs.firstWhere((d) => d.name == 'Argent 3');
      expect(store.images[argent3.frontPath], bytes(7));
      expect(store.images[argent3.backPath!], bytes(8));
      expect(argent3.identity, 'oracle-sol');
      // Le mien n'a pas bougé.
      final argent = store.designs.firstWhere((d) => d.name == 'Argent');
      expect(argent.id, 'a');
    });

    test(
      'AC-7 - replace keeps my name and takes the ZIP card and images',
      () async {
        final result = await applyDeckImport(
          plan,
          const {
            'Argent': ConflictResolution.keepMine(),
            'Cuivre': ConflictResolution.replace(),
          },
          library,
          store,
        );
        expect(result.decklist, decklist);
        final cuivre = store.designs.firstWhere((d) => d.name == 'Cuivre');
        expect(cuivre.identity, 'oracle-sol');
        expect(store.images[cuivre.frontPath], bytes(6));
        expect([for (final d in result.replaced) d.name], ['Cuivre']);
        expect([for (final d in result.added) d.name], ['Bronze']);
        expect(result.reused, 1);
        expect(store.designs.where((d) => d.name == 'Argent').single.id, 'a');
      },
    );

    test('AC-7 - invalid choices write nothing', () async {
      await expectLater(
        applyDeckImport(
          plan,
          const {'Argent': ConflictResolution.keepMine()},
          library,
          store,
        ),
        throwsStateError,
      );
      expect(store.designs, hasLength(3));
    });

    test('AC-7 - a failed write removes what this import added', () async {
      final failing = _FailsOnSecondAdd();
      final p = await planDeckImport(
        DeckArchive(
          game: GameId.magic,
          decklist: '1 A [perso: Un]\n1 B [perso: Deux]\n',
          designs: [incoming('Un'), incoming('Deux', seed: 2)],
        ),
        const DesignLibrary([]),
        failing,
      );
      await expectLater(
        applyDeckImport(p, const {}, const DesignLibrary([]), failing),
        throwsStateError,
      );
      expect(failing.designs, isEmpty);
      expect(failing.removed, hasLength(1));
    });

    test('AC-4 - nothing to write: decklist and game only', () async {
      final empty = FakeDesignStore();
      final p = await planDeckImport(
        const DeckArchive(
          game: GameId.lorcana,
          decklist: '4 Elsa\n',
          designs: [],
        ),
        const DesignLibrary([]),
        empty,
      );
      final result = await applyDeckImport(
        p,
        const {},
        const DesignLibrary([]),
        empty,
      );
      expect(
        result,
        const DeckImportResult(
          game: GameId.lorcana,
          decklist: '4 Elsa\n',
          added: [],
          replaced: [],
          reused: 0,
        ),
      );
    });
  });
}
