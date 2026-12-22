import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/art_filters.dart';
import 'package:proxyforge/features/forge/domain/game/game.dart';
import 'package:proxyforge/features/forge/domain/models/card_details.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/related_part.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/design.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/mpc/mpc_filters.dart';
import 'package:proxyforge/features/forge/domain/mpc/mpc_image.dart';
import 'package:proxyforge/features/forge/domain/ports/mpc_catalog.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/widgets/preview_grid.dart';

import '../../../../support/forge_fakes.dart';
import '../../../../support/mpc_fakes.dart';

/// FT-138 L2 : la section MPC Autofill et ses arts dans le Cubit (AC-1, AC-4
/// à AC-8, AC-15 à AC-18, AC-24, AC-25).

ResolvedCard card(
  String key,
  String name,
  String oracle, {
  List<String> faces = const [],
  CardKind kind = CardKind.card,
}) => ResolvedCard(
  key: CardKey(key),
  name: name,
  faces: [
    CardFace(side: FaceSide.front, imageUrl: Uri.parse('https://c/$key.png')),
    if (faces.length == 2)
      CardFace(
        side: FaceSide.back,
        imageUrl: Uri.parse('https://c/$key-b.png'),
      ),
  ],
  identity: oracle,
  thumbnailUrl: Uri.parse('https://c/normal/$key.jpg'),
  backThumbnailUrl: faces.length == 2
      ? Uri.parse('https://c/normal/$key-b.jpg')
      : null,
  set: key.split('-').first,
  number: key.split('-').last,
  kind: kind,
  details: CardDetails(faceNames: faces),
);

Printing printing(String set, String number, String name) => Printing(
  set: set,
  setName: set.toUpperCase(),
  number: number,
  lang: 'en',
  name: name,
  printedName: null,
  artist: 'A',
  frameEffects: const [],
  releasedAt: DateTime(2024),
  paper: true,
  digital: false,
  thumbnailUrl: Uri.parse('https://c/normal/$set-$number.jpg'),
  layout: 'normal',
);

final bolt = card('2ed-162', 'Lightning Bolt', 'OB');
final boltM11 = card('m11-149', 'Lightning Bolt', 'OB');
final sol = card('c21-263', 'Sol Ring', 'OS');
final delver = card(
  'isd-51',
  'Delver of Secrets // Insectile Aberration',
  'OD',
  faces: ['Delver of Secrets', 'Insectile Aberration'],
);
final treasure = card('tafr-15', 'Treasure', 'OT', kind: CardKind.token);
final soldier = card('tmkc-3', 'Soldier', 'OSO', kind: CardKind.token);

final alter = Design(
  id: 'a1',
  name: 'Bolt alter',
  identity: 'OB',
  cardName: 'Lightning Bolt',
  createdAt: DateTime.utc(2026, 11, 1),
  frontPath: '/designs/a1-front.png',
  size: const ImageSize(644, 900),
);

final dom = mpcImage('dom1');
final lune = mpcImage(
  'lune1',
  creator: 'Lune',
  dpi: 800,
  tags: const ['Custom Art'],
);

const deck = '4 Lightning Bolt (2ED) 162\n1 Sol Ring (C21) 263\n';

void main() {
  late ForgeHarness h;
  late FakeMpcCatalog catalog;
  late FakeMpcImages images;

  setUp(() {
    h = ForgeHarness();
    catalog = FakeMpcCatalog(
      results: {
        'Lightning Bolt': [dom, lune],
        'Treasure': [mpcImage('tre1', name: 'Treasure')],
        'Soldier': [mpcImage('sol1', name: 'Soldier', creator: 'Eve')],
      },
    );
    images = FakeMpcImages();
    h.mpc = MpcSupport(catalog: catalog, images: images);
  });

  Future<ForgeCubit> opened({
    String text = deck,
    List<Design> library = const [],
  }) async {
    final c = h.build();
    addTearDown(c.close);
    h.designs.designs.addAll(library);
    await c.start();
    c.pasteText(text);
    when(() => h.resolver.resolve(any(), onProgress: any(named: 'onProgress')))
        .thenAnswer(
          (_) async => ResolveResult(
            resolved: {
              for (final x in [bolt, boltM11, sol, delver, treasure, soldier])
                x.key: x,
            },
            notFound: const [],
          ),
        );
    when(() => h.printings.printings('OB', multilingual: false)).thenAnswer(
      (_) async => [
        printing('2ed', '162', 'Lightning Bolt'),
        printing('m11', '149', 'Lightning Bolt'),
      ],
    );
    await c.openPreview();
    return c;
  }

  PreviewState preview(ForgeCubit c) => c.state.preview!;
  MpcSection section(ForgeCubit c) => preview(c).mpc!;
  List<String> places(ForgeCubit c, String groupId) => [
    for (final a in preview(c).slotsOf(groupId)) a.label,
  ];
  ArtworkVariant variant(ForgeCubit c, String set) =>
      preview(c).openVariants!.singleWhere((v) => v.set == set);
  String text(ForgeCubit c) => c.state.input.text!;

  group('AC-1 / AC-4 — ouverture', () {
    test('Without a catalog, there is no section', () async {
      h.mpc = null;
      final c = await opened();
      await c.openCopy('OB', 0);
      expect(preview(c).mpc, isNull);
      await c.toggleMpc();
      expect(preview(c).mpc, isNull);
    });

    test('Nothing is asked before the section opens', () async {
      final c = await opened();
      await c.openCopy('OB', 1);
      expect(section(c).open, isFalse);
      expect(catalog.queries, isEmpty);

      catalog.gate = Completer();
      final search = c.toggleMpc();
      expect(section(c).open, isTrue);
      expect(section(c).load, MpcLoad.loading);
      catalog.gate!.complete();
      await search;
      expect(section(c).load, MpcLoad.ready);
      expect(preview(c).mpcImages, [dom, lune]);
      expect(catalog.queries, [
        const MpcQuery(names: ['Lightning Bolt']),
      ]);
    });

    test('Folding and unfolding does not search again', () async {
      final c = await opened();
      await c.openCopy('OB', 1);
      await c.toggleMpc();
      await c.toggleMpc();
      expect(section(c).open, isFalse);
      await c.toggleMpc();
      expect(section(c).open, isTrue);
      expect(catalog.queries, hasLength(1));
    });

    test('Another card folds the section; another copy keeps it', () async {
      final c = await opened();
      await c.openCopy('OB', 1);
      await c.toggleMpc();
      await c.stepCopy(1);
      expect(section(c).open, isTrue);
      expect(preview(c).mpcImages, hasLength(2));

      await c.openFirstCopy(const CardKey('c21-263'));
      expect(section(c).open, isFalse);
      expect(preview(c).mpcImages, isEmpty);
      expect(catalog.queries, hasLength(1));
    });

    test('Closed then opened again on the same card: folded', () async {
      final c = await opened();
      await c.openCopy('OB', 1);
      await c.toggleMpc();
      c.closeCard();
      expect(preview(c).mpc, isNull);
      await c.openCopy('OB', 1);
      expect(section(c).open, isFalse);
    });

    test('Leaving the card during a search abandons it', () async {
      final c = await opened();
      await c.openCopy('OB', 1);
      catalog.gate = Completer();
      final search = c.toggleMpc();
      await c.stepCopy(1);
      expect(catalog.abandoned, 0, reason: 'même carte');
      c.closeCard();
      expect(catalog.abandoned, 1);
      // La réponse tardive ne rouvre rien.
      await c.openFirstCopy(const CardKey('c21-263'));
      catalog.gate!.complete();
      await search;
      expect(section(c), const MpcSection());
    });
  });

  group('AC-26 — loupe', () {
    Future<ForgeCubit> searched() async {
      final c = await opened();
      await c.openCopy('OB', 1);
      await c.toggleMpc();
      return c;
    }

    test('Looking applies nothing and asks the catalog nothing', () async {
      final c = await searched();
      final before = text(c);
      c.openZoomMpc(dom);
      expect(preview(c).zoom!.mode, ZoomMode.mpc);
      expect(preview(c).zoomMpc, dom);
      expect(text(c), before);
      expect(preview(c).openCard!.mpc, isNull);
      expect(catalog.queries, hasLength(1));
      c.closeZoom();
      expect(preview(c).zoom, isNull);
      expect(preview(c).open, isNotNull);
    });

    test('← → follow the shown images, without looping', () async {
      final c = await searched();
      c.openZoomMpc(dom);
      c.zoomStep(-1);
      expect(preview(c).zoomMpc, dom);
      c.zoomStep(1);
      expect(preview(c).zoomMpc, lune);
      c.zoomStep(1);
      expect(preview(c).zoomMpc, lune);
    });

    test('← → stop at the thumbnails already shown', () async {
      catalog.results = {
        'Lightning Bolt': [for (var i = 0; i < 40; i++) mpcImage('i$i')],
      };
      final c = await searched();
      expect(preview(c).zoomMpcImages, hasLength(30));
      c.openZoomMpc(preview(c).zoomMpcImages.last);
      final last = preview(c).zoomMpc;
      c.zoomStep(1);
      expect(preview(c).zoomMpc, last);
    });

    test('An image that is not shown does not open', () async {
      final c = await searched();
      c.setMpcFilters(const MpcFilters(creator: 'Lune'));
      c.openZoomMpc(dom);
      expect(preview(c).zoom, isNull);
    });

    test('« Utiliser cette image » closes and applies to the copy', () async {
      final c = await searched();
      c.openZoomMpc(lune);
      c.useZoomedPrinting();
      expect(preview(c).zoom, isNull);
      expect(preview(c).openCard!.mpc, lune.art);
      expect(text(c), contains('[mpc: lune1 Lune]'));
    });
  });

  group('AC-5 / AC-6 — filtres et suite', () {
    test('The two sets of filters ignore each other', () async {
      final c = await opened();
      await c.openCopy('OB', 1);
      await c.toggleMpc();
      c.setSetFilter('m11');
      c.setMpcFilters(const MpcFilters(creator: 'Dom'));
      expect(preview(c).filters, const ArtFilters(set: 'm11'));
      expect(preview(c).mpcShown, [dom]);
      expect(preview(c).shownPrintings!.single.set, 'm11');
      c.clearFilters();
      expect(section(c).filters.creator, 'Dom');
      expect(catalog.queries, hasLength(1));
    });

    test(
      'Thirty, then sixty; a filter or a sort goes back to thirty',
      () async {
        catalog.results = {
          'Lightning Bolt': [for (var i = 0; i < 70; i++) mpcImage('i$i')],
        };
        final c = await opened();
        await c.openCopy('OB', 1);
        await c.toggleMpc();
        expect(section(c).limit, 30);
        c.showMoreMpc();
        expect(section(c).limit, 60);
        c.setMpcFilters(const MpcFilters(sort: MpcSort.catalog));
        expect(section(c).limit, 30);
        expect(catalog.queries, hasLength(1));
      },
    );
  });

  group('AC-7 / AC-8 — vide, panne, refus', () {
    test('Nothing for this card is an answer, not a failure', () async {
      final c = await opened();
      await c.openFirstCopy(const CardKey('c21-263'));
      await c.toggleMpc();
      expect(section(c).load, MpcLoad.ready);
      expect(preview(c).mpcImages, isEmpty);
    });

    test('A failure stays in the section, and can be retried', () async {
      catalog.error = const MpcCatalogError(refused: false);
      final c = await opened();
      await c.openCopy('OB', 1);
      await c.toggleMpc();
      expect(section(c).load, MpcLoad.failed);
      c.selectVariant(variant(c, 'm11'));
      expect(preview(c).openCard!.code, 'M11 149');
      expect(section(c).open, isTrue);

      catalog.error = null;
      await c.retryMpc();
      expect(section(c).load, MpcLoad.ready);
    });

    test('A refusal is not retried by the section', () async {
      catalog.error = const MpcCatalogError(refused: true);
      final c = await opened();
      await c.openCopy('OB', 1);
      await c.toggleMpc();
      expect(section(c).load, MpcLoad.refused);
      await c.retryMpc();
      expect(catalog.queries, hasLength(1));
    });

    test('Retrying a thumbnail goes to the store', () async {
      final c = await opened();
      c.retryMpcThumbnail(dom.art.thumbnailUrl);
      expect(images.retried, [dom.art.thumbnailUrl]);
      expect(c.mpcThumbnailsRefused, isFalse);
      images.thumbnailsRefused = true;
      expect(c.mpcThumbnailsRefused, isTrue);
    });
  });

  group('AC-16 — appliquer', () {
    test('One copy, then all, then undo', () async {
      final c = await opened();
      await c.openCopy('OB', 1);
      await c.toggleMpc();
      c.applyMpc(dom);
      expect(places(c, 'OB'), [
        '2ED 162',
        '2ED 162 mpc:dom1',
        '2ED 162',
        '2ED 162',
      ]);
      expect(preview(c).openCard!.mpcLabel, 'MPC · Dom');
      expect(preview(c).openCard!.thumbnailUrl, dom.art.thumbnailUrl);
      expect(section(c).open, isTrue, reason: 'la section reste ouverte');
      expect(
        text(c),
        '3 Lightning Bolt (2ED) 162\n'
        '1 Lightning Bolt (2ED) 162 [mpc: dom1 Dom]\n'
        '1 Sol Ring (C21) 263\n',
      );
      expect(preview(c).undo, isNull);
      final before = text(c);

      // Un autre exemplaire : l'art est dans « Déjà appliqués ».
      await c.stepCopy(1);
      expect(preview(c).appliedArts.single.art.label, '2ED 162 mpc:dom1');

      c.applyMpcToAll(lune);
      expect(places(c, 'OB').toSet(), {'2ED 162 mpc:lune1'});
      expect(
        text(c),
        '4 Lightning Bolt (2ED) 162 [mpc: lune1 Lune]\n'
        '1 Sol Ring (C21) 263\n',
      );
      expect(preview(c).undo!.kind, PreviewUndoKind.appliedToAll);
      expect(preview(c).undo!.code, 'MPC · Lune');
      c.undoPreview();
      expect(text(c), before);
      expect(places(c, 'OB')[1], '2ED 162 mpc:dom1');
      expect(section(c).open, isTrue);
      expect(images.fetched, isEmpty, reason: 'rien en pleine définition');
    });

    test('« Aux N » keeps each copy’s own printing', () async {
      final c = await opened(
        text: '1 Lightning Bolt (2ED) 162\n1 Lightning Bolt (M11) 149\n',
      );
      await c.openCopy('OB', 0);
      await c.toggleMpc();
      c.applyMpcToAll(dom);
      expect(
        text(c),
        '1 Lightning Bolt (2ED) 162 [mpc: dom1 Dom]\n'
        '1 Lightning Bolt (M11) 149 [mpc: dom1 Dom]\n',
      );
    });

    test('An applied MPC art can be given to another copy', () async {
      final c = await opened();
      await c.openCopy('OB', 1);
      await c.toggleMpc();
      c.applyMpc(dom);
      await c.stepCopy(1);
      c.applyArtToCopy(preview(c).appliedArts.single.art);
      expect(text(c), contains('2 Lightning Bolt (2ED) 162 [mpc: dom1 Dom]'));
      c.applyToAllCopies();
      expect(text(c), contains('4 Lightning Bolt (2ED) 162 [mpc: dom1 Dom]'));
    });

    test('A deck with a suffix opens without asking anyone', () async {
      final c = await opened(
        text: '4 Lightning Bolt (2ED) 162 [mpc: dom1 Dom]\n',
      );
      final card = preview(c).cards.single;
      expect(card.mpcLabel, 'MPC · Dom');
      expect(card.thumbnailUrl, dom.art.thumbnailUrl);
      expect(card.modified, isFalse);
      expect(catalog.queries, isEmpty);
      expect(images.fetched, isEmpty);
    });

    test('AC-18 — the large view gets the 800 px thumbnail', () async {
      final c = await opened(
        text: '1 Lightning Bolt (2ED) 162 [mpc: dom1 Dom]\n',
      );
      final front = preview(c).cards.single.largeOf(FaceSide.front)!;
      expect(front.source, CardFace.mpc);
      expect(front.imageUrl, dom.art.largeUrl);
      await c.openCopy('OB', 0);
      await c.openCard(preview(c).cards.single.key);
      await c.toggleMpc();
      c.applyMpc(lune);
      expect(
        preview(c).cards.single.largeOf(FaceSide.front)!.imageUrl,
        lune.art.largeUrl,
      );
    });
  });

  group('AC-15 — cartes à deux faces', () {
    MpcImage back(String id, String creator) =>
        mpcImage(id, name: 'Insectile Aberration', creator: creator);
    MpcImage front(String id, String creator) =>
        mpcImage(id, name: 'Delver of Secrets', creator: creator);

    Future<ForgeCubit> delverOpen({
      List<MpcImage> backs = const [],
      String line = '1 Delver of Secrets (ISD) 51\n',
    }) async {
      catalog.results = {
        'Delver of Secrets': [front('f1', 'Dom'), front('f2', 'Lune')],
        'Insectile Aberration': backs,
      };
      final c = await opened(text: line);
      await c.openFirstCopy(preview(c).cards.first.key);
      await c.toggleMpc();
      return c;
    }

    test('Both names travel in one search', () async {
      final c = await delverOpen(backs: [back('b1', 'Dom')]);
      expect(catalog.queries, [
        const MpcQuery(names: ['Delver of Secrets', 'Insectile Aberration']),
      ]);
      expect(preview(c).mpcImages.map((i) => i.id), ['f1', 'f2']);
      c.setMpcFace(FaceSide.back);
      expect(preview(c).mpcImages.map((i) => i.id), ['b1']);
    });

    test('The only back of the same creator follows', () async {
      final c = await delverOpen(backs: [back('b1', 'Dom')]);
      c.applyMpc(front('f1', 'Dom'));
      expect(
        text(c),
        '1 Delver of Secrets (ISD) 51 [mpc: f1 Dom] [mpc-verso: b1 Dom]\n',
      );
    });

    test('Several backs, or none: Scryfall’s stays', () async {
      final c = await delverOpen(
        backs: [back('b1', 'Dom'), back('b2', 'Dom'), back('b3', 'Dom')],
      );
      c.applyMpc(front('f1', 'Dom'));
      expect(text(c), '1 Delver of Secrets (ISD) 51 [mpc: f1 Dom]\n');
      expect(
        preview(c).openCard!.backThumbnailUrl,
        Uri.parse('https://c/normal/isd-51-b.jpg'),
      );
    });

    test('A back already chosen is kept', () async {
      final c = await delverOpen(
        backs: [back('b1', 'Dom'), back('b2', 'Lune')],
        line: '1 Delver of Secrets (ISD) 51 [mpc-verso: b2 Lune]\n',
      );
      expect(preview(c).openCard!.mpcLabel, 'ISD 51 / MPC · Lune');
      c.applyMpc(front('f1', 'Dom'));
      expect(
        text(c),
        '1 Delver of Secrets (ISD) 51 [mpc: f1 Dom] [mpc-verso: b2 Lune]\n',
      );
      expect(preview(c).openCard!.mpcLabel, 'MPC · Dom / Lune');
    });

    test('Choosing a back leaves the front alone', () async {
      final c = await delverOpen(backs: [back('b1', 'Dom')]);
      c.setMpcFace(FaceSide.back);
      c.applyMpc(back('b1', 'Dom'));
      expect(text(c), '1 Delver of Secrets (ISD) 51 [mpc-verso: b1 Dom]\n');
      expect(
        preview(c).openCard!.thumbnailUrl,
        Uri.parse('https://c/normal/isd-51.jpg'),
      );
    });

    test('Same front, different backs: two arts once read again', () async {
      final c = await opened(
        text:
            '1 Delver of Secrets (ISD) 51 [mpc: f1 Dom] [mpc-verso: b1 Dom]\n'
            '1 Delver of Secrets (ISD) 51 [mpc: f1 Dom] [mpc-verso: b2 Dom]\n',
      );
      expect(preview(c).cards, hasLength(2));
      expect(places(c, 'OD'), hasLength(2));
      expect(places(c, 'OD').toSet(), hasLength(2));
    });

    test('A creator filter absent from the other face is dropped', () async {
      final c = await delverOpen(backs: [back('b1', 'Dom')]);
      c.setMpcFilters(const MpcFilters(creator: 'Lune', minimumDpi: 800));
      c.setMpcFace(FaceSide.back);
      expect(section(c).filters, const MpcFilters(minimumDpi: 800));
    });
  });

  group('AC-17 — jetons', () {
    const tokens =
        '1 Sol Ring (C21) 263\n\n// Jetons\n'
        '2 Treasure (TAFR) 15 // Soldier (TMKC) 3\n';

    test('A token is searched as a token, and written in its half', () async {
      final c = await opened(text: tokens);
      await c.openCard(const CardKey('tmkc-3'));
      await c.toggleMpc();
      expect(catalog.queries, [
        const MpcQuery(names: ['Soldier'], token: true),
      ]);
      c.applyMpc(preview(c).mpcImages.single);
      expect(
        text(c),
        contains('2 Treasure (TAFR) 15 // Soldier (TMKC) 3 [mpc: sol1 Eve]'),
      );
      await c.openCard(const CardKey('tafr-15'));
      await c.toggleMpc();
      c.applyMpc(preview(c).mpcImages.single);
      const line =
          '2 Treasure (TAFR) 15 [mpc: tre1 Dom] // '
          'Soldier (TMKC) 3 [mpc: sol1 Eve]';
      expect(text(c), contains(line));

      // Relu, chaque jeton garde son art.
      final again = await opened(text: text(c));
      expect(
        [for (final t in preview(again).tokens) t.card.mpcLabel],
        ['MPC · Dom', 'MPC · Eve'],
      );
      again.setTokenQty(preview(again).tokens.first.key, 3);
      expect(text(again), contains('[mpc: tre1 Dom]'));
    });

    test('Copy by copy, then all, then undo (desktop)', () async {
      final c = await opened(text: tokens);
      final before = text(c);
      await c.openFirstCopy(const CardKey('tafr-15'));
      expect(preview(c).openCopyRef, isNotNull);
      await c.toggleMpc();
      final image = preview(c).mpcImages.single;
      c.applyMpc(image);
      expect(places(c, 'OT'), ['TAFR 15 mpc:tre1', 'TAFR 15']);
      final one = text(c);
      c.applyMpcToAll(image);
      expect(places(c, 'OT'), ['TAFR 15 mpc:tre1', 'TAFR 15 mpc:tre1']);
      expect(places(c, 'OSO'), ['TMKC 3', 'TMKC 3']);
      c.undoPreview();
      expect(text(c), one);
      c.revertToScryfall();
      expect(places(c, 'OT'), ['TAFR 15', 'TAFR 15']);
      expect(preview(c).tokens, hasLength(2));
      expect(before, contains('Treasure (TAFR) 15 // Soldier (TMKC) 3'));
    });
  });

  group('AC-24 — transitions', () {
    const dressed = '1 Lightning Bolt (2ED) 162 [mpc: dom1 Dom]\n';

    Future<ForgeCubit> openLine(
      String line, {
      List<Design> library = const [],
    }) async {
      final c = await opened(text: line, library: library);
      await c.openFirstCopy(preview(c).cards.first.key);
      return c;
    }

    test('Its own printing removes the art', () async {
      final c = await openLine(dressed);
      expect(preview(c).openVariants!.where((v) => v.isCurrent), isEmpty);
      c.selectVariant(variant(c, '2ed'));
      expect(text(c), '1 Lightning Bolt (2ED) 162\n');
      expect(preview(c).openCard!.mpcLabel, isNull);
      expect(preview(c).openCard!.thumbnailUrl, bolt.thumbnailUrl);
    });

    test('Another printing removes it too', () async {
      final c = await openLine(dressed);
      c.selectVariant(variant(c, 'm11'));
      expect(text(c), '1 Lightning Bolt (M11) 149\n');
    });

    test('A design is replaced, and replaces', () async {
      final c = await openLine(
        '1 Lightning Bolt (2ED) 162 [perso: Bolt alter]\n',
        library: [alter],
      );
      await c.toggleMpc();
      c.applyMpc(dom);
      expect(text(c), dressed);
      expect(preview(c).openCard!.design, isNull);
      c.selectDesign(alter);
      expect(text(c), '1 Lightning Bolt (2ED) 162 [perso: Bolt alter]\n');
      expect(preview(c).openCard!.mpcLabel, isNull);
    });

    test('Both on one line: the design wins, or the art if missing', () async {
      const both =
          '1 Lightning Bolt (2ED) 162 [perso: Bolt alter] [mpc: dom1 Dom]\n';
      final known = await openLine(both, library: [alter]);
      expect(preview(known).cards.single.design, alter);
      expect(preview(known).cards.single.mpcLabel, isNull);
      h.designs.designs.clear();
      final missing = await openLine(both);
      expect(preview(missing).cards.single.mpcLabel, 'MPC · Dom');
      expect(preview(missing).missingDesignCount, 1);
    });

    test('« Revenir à Scryfall »', () async {
      final c = await openLine(dressed);
      c.revertToScryfall();
      expect(text(c), '1 Lightning Bolt (2ED) 162\n');
    });

    test('The language is written, the art stays', () async {
      final c = await openLine(dressed);
      await c.setGroupLanguage(CardLanguage.fr);
      expect(text(c), '1 Lightning Bolt (2ED) 162 [fr] [mpc: dom1 Dom]\n');
      final card = preview(c).openCard!;
      expect(card.mpcLabel, 'MPC · Dom');
      expect(card.fallback, isFalse, reason: 'pas « restée en anglais »');
    });

    test('The language of one group leaves a plain one apart', () async {
      final c = await opened(
        text:
            '1 Lightning Bolt (2ED) 162\n'
            '1 Lightning Bolt (2ED) 162 [mpc: dom1 Dom]\n',
      );
      await c.openCopy('OB', 1);
      await c.setGroupLanguage(CardLanguage.fr);
      expect(
        text(c),
        '1 Lightning Bolt (2ED) 162\n'
        '1 Lightning Bolt (2ED) 162 [fr] [mpc: dom1 Dom]\n',
      );
      expect(preview(c).openCard!.mpcLabel, 'MPC · Dom');
    });
  });

  group('AC-25 — « + » et « − »', () {
    test('The line of the last copy’s art', () async {
      final c = await opened(
        text:
            '3 Lightning Bolt (2ED) 162\n'
            '1 Lightning Bolt (2ED) 162 [mpc: dom1 Dom]\n',
      );
      c.stepCardCopies('OB', 1);
      expect(
        text(c),
        '3 Lightning Bolt (2ED) 162\n'
        '2 Lightning Bolt (2ED) 162 [mpc: dom1 Dom]\n',
      );
      c.stepCardCopies('OB', -1);
      c.stepCardCopies('OB', -1);
      expect(text(c), '3 Lightning Bolt (2ED) 162\n');
    });

    test('Even when it is not the last line', () async {
      final c = await opened(
        text:
            '1 Lightning Bolt (2ED) 162 [mpc: dom1 Dom]\n'
            '3 Lightning Bolt (2ED) 162 [perso: Bolt alter]\n',
        library: [alter],
      );
      // Le dernier exemplaire prend l'art du premier.
      await c.openCopy('OB', 3);
      c.applyArtToCopy(preview(c).appliedArts.first.art);
      final lines = text(c).split('\n');
      expect(lines.first, startsWith('2 '));
      c.stepCardCopies('OB', 1);
      expect(
        text(c),
        '3 Lightning Bolt (2ED) 162 [mpc: dom1 Dom]\n'
        '2 Lightning Bolt (2ED) 162 [perso: Bolt alter]\n',
      );
    });
  });

  group('Relecture de L2 — l’écran suit la decklist', () {
    /// La prochaine résolution attend [gate].
    Completer<void> held() {
      final gate = Completer<void>();
      when(
        () => h.resolver.resolve(any(), onProgress: any(named: 'onProgress')),
      ).thenAnswer((_) async {
        await gate.future;
        return ResolveResult(
          resolved: {
            for (final x in [bolt, boltM11, sol]) x.key: x,
          },
          notFound: const [],
        );
      });
      return gate;
    }

    Future<void> settle() => pumpEventQueue(times: 50);

    Future<ForgeCubit> onFirst(
      String line, {
      List<Design> library = const [],
    }) async {
      final c = await opened(text: line, library: library);
      await c.openFirstCopy(preview(c).cards.first.key);
      await c.toggleMpc();
      return c;
    }

    test('Reverted, then another image during the reading', () async {
      final c = await onFirst(
        '1 Lightning Bolt (2ED) 162 [fr] [mpc: dom1 Dom]\n',
      );
      final gate = held();
      c
        ..revertToScryfall()
        ..applyMpc(lune);
      gate.complete();
      await settle();
      expect(text(c), '1 Lightning Bolt (2ED) 162 [fr] [mpc: lune1 Lune]\n');
      expect(preview(c).cards.single.mpcLabel, 'MPC · Lune');
      expect(preview(c).openCard!.mpcLabel, 'MPC · Lune');
    });

    test('A design left for one image, then another', () async {
      final c = await onFirst(
        '1 Lightning Bolt (2ED) 162 [fr] [perso: Bolt alter]\n',
        library: [alter],
      );
      final gate = held();
      c
        ..applyMpc(dom)
        ..applyMpc(lune);
      gate.complete();
      await settle();
      expect(text(c), '1 Lightning Bolt (2ED) 162 [fr] [mpc: lune1 Lune]\n');
      expect(preview(c).cards.single.mpcLabel, 'MPC · Lune');
    });

    test('Another printing, then an image; and « + » meanwhile', () async {
      final c = await onFirst('1 Lightning Bolt (2ED) 162\n');
      await c.setPreferredLanguage(CardLanguage.fr);
      final gate = held();
      c
        ..selectVariant(variant(c, 'm11'))
        ..applyMpc(dom)
        ..stepCardCopies('OB', 1);
      gate.complete();
      await settle();
      expect(text(c), '2 Lightning Bolt (M11) 149 [mpc: dom1 Dom]\n');
      expect(preview(c).cards.single.mpcLabel, 'MPC · Dom');
      expect(preview(c).cards.single.qty, 2);
    });
  });

  group('Relecture de L2 — la langue écrite reste', () {
    Future<void> settle() => pumpEventQueue(times: 50);
    const plain = '1 Lightning Bolt (2ED) 162\n';
    const french = '1 Lightning Bolt (2ED) 162 [fr]\n';
    const frenchDom = '1 Lightning Bolt (2ED) 162 [fr] [mpc: dom1 Dom]\n';

    test('« Revenir à Scryfall » beside a plain copy', () async {
      final c = await opened(text: '$plain$frenchDom');
      await c.openCopy('OB', 1);
      c.revertToScryfall();
      expect(text(c), '$plain$french');
      await settle();
      expect(text(c), '$plain$french');
    });

    test('Its own printing beside a plain copy', () async {
      final c = await opened(text: '$plain$frenchDom');
      await c.openCopy('OB', 1);
      c.selectVariant(variant(c, '2ed'));
      expect(text(c), '$plain$french');
      await settle();
      expect(text(c), '$plain$french');
    });

    test('The art of a plain copy given to a French one', () async {
      final c = await opened(
        text:
            '1 Lightning Bolt (2ED) 162 [mpc: dom1 Dom]\n'
            '1 Lightning Bolt (M11) 149 [fr]\n',
      );
      // La même impression, pour que seule la langue les sépare.
      await c.openCopy('OB', 1);
      await c.toggleMpc();
      c.applyMpc(dom);
      c.selectVariant(variant(c, '2ed'));
      c.applyMpc(dom);
      expect(text(c), '1 Lightning Bolt (2ED) 162 [mpc: dom1 Dom]\n$frenchDom');
      // La même image une seconde fois ne change rien.
      final before = c.state;
      c.applyMpc(dom);
      expect(c.state, before);
      expect(places(c, 'OB'), ['2ED 162 mpc:dom1', '2ED 162 [fr] mpc:dom1']);
    });

    test('« Aux N » keeps each copy’s language', () async {
      final c = await opened(
        text:
            '1 Lightning Bolt (2ED) 162 [mpc: lune1 Lune]\n'
            '1 Lightning Bolt (2ED) 162 [fr] [mpc: dom1 Dom]\n',
      );
      await c.openCopy('OB', 0);
      await c.toggleMpc();
      c.applyMpcToAll(dom);
      expect(text(c), '1 Lightning Bolt (2ED) 162 [mpc: dom1 Dom]\n$frenchDom');
      expect(places(c, 'OB'), ['2ED 162 mpc:dom1', '2ED 162 [fr] mpc:dom1']);
    });

    test('A design line keeps it, on both copies', () async {
      final c = await opened(
        text: '2 Lightning Bolt (2ED) 162 [fr] [perso: Bolt alter]\n',
        library: [alter],
      );
      await c.openCopy('OB', 1);
      await c.toggleMpc();
      c.applyMpc(dom);
      expect(
        text(c),
        '1 Lightning Bolt (2ED) 162 [fr] [perso: Bolt alter]\n$frenchDom',
      );
    });
  });

  group('Relecture de L2 — lignes écrites à la main', () {
    test('« + » counts the art shown, not the one written', () async {
      const design =
          'Lightning Bolt (2ED) 162 [perso: Bolt alter] [mpc: lune1 Lune]';
      final c = await opened(
        text:
            '1 Lightning Bolt (2ED) 162 [mpc: dom1 Dom]\n'
            '1 $design\n'
            '1 Lightning Bolt (2ED) 162 [mpc: dom1 Dom]\n',
        library: [alter],
      );
      expect(places(c, 'OB').last, 'perso:a1');
      c.stepCardCopies('OB', 1);
      expect(places(c, 'OB').last, 'perso:a1');
      expect(text(c), contains('2 $design'));
    });

    test('A back written on a one-sided card is not counted apart', () async {
      final c = await opened(
        text:
            '1 Lightning Bolt (2ED) 162 [mpc: dom1 Dom]\n'
            '1 Lightning Bolt (2ED) 162 [mpc-verso: lune1 Lune]\n'
            '1 Lightning Bolt (2ED) 162 [mpc: dom1 Dom]\n',
      );
      final shown = places(c, 'OB').last;
      c.stepCardCopies('OB', 1);
      expect(places(c, 'OB').last, shown);
      final reread = await opened(text: text(c));
      expect(
        places(reread, 'OB').where((l) => l == shown),
        hasLength(places(c, 'OB').where((l) => l == shown).length),
      );
    });

    test('A deleted design leaves the image of its line', () async {
      final c = await opened(
        text:
            '1 Lightning Bolt (2ED) 162 [perso: Bolt alter] [mpc: dom1 Dom]\n',
        library: [alter],
      );
      await c.deleteDesign(alter);
      await pumpEventQueue(times: 50);
      expect(text(c), '1 Lightning Bolt (2ED) 162 [mpc: dom1 Dom]\n');
      expect(preview(c).cards.single.mpcLabel, 'MPC · Dom');
    });

    // Relecture de L3 : un design couvre l'art de sa ligne sans l'effacer.
    for (final here in const [true, false]) {
      final where = here ? 'with a catalog' : 'without a catalog';

      test('Another copy moves: the covered art stays ($where)', () async {
        if (!here) h.mpc = null;
        const covered =
            '1 Lightning Bolt (2ED) 162 [perso: Bolt alter] [mpc: dom1 Dom]\n';
        final c = await opened(
          text: '$covered${'1 Lightning Bolt (2ED) 162\n'}',
          library: [alter],
        );
        await c.openCopy('OB', 1);
        c.selectVariant(variant(c, 'm11'));
        expect(text(c), '$covered${'1 Lightning Bolt (M11) 149\n'}');
        expect(preview(c).shownWarnings.mpcUnavailable, 0);
        await c.renameDesign(alter, 'Autre nom');
        c.selectVariant(variant(c, '2ed'));
        expect(text(c), contains('[perso: Autre nom] [mpc: dom1 Dom]'));
      });

      test('A token finds its art again, and keeps it ($where)', () async {
        if (!here) h.mpc = null;
        final gold = Design(
          id: 'or',
          name: 'Or',
          identity: 'OT',
          cardName: 'Treasure',
          createdAt: DateTime.utc(2026, 11, 1),
          frontPath: '/designs/or-front.png',
          size: const ImageSize(644, 900),
        );
        final c = await opened(
          text:
              '1 Sol Ring (C21) 263\n\n// Jetons\n'
              '2 Treasure (TAFR) 15 [perso: Or] [mpc: tre1 Dom]\n',
          library: [gold],
        );
        await c.deleteDesign(gold);
        await pumpEventQueue(times: 50);
        final token = preview(c).tokens.single;
        expect(token.card.mpcLabel, here ? 'MPC · Dom' : null);
        expect(preview(c).shownWarnings.mpcUnavailable, here ? 0 : 1);
        c.setTokenQty(token.key, 3);
        expect(text(c), contains('3 Treasure (TAFR) 15 [mpc: tre1 Dom]\n'));
      });
    }

    test('A printing chosen over the design takes both away', () async {
      final c = await opened(
        text:
            '1 Lightning Bolt (2ED) 162 [perso: Bolt alter] [mpc: dom1 Dom]\n',
        library: [alter],
      );
      await c.openCard(preview(c).cards.single.key);
      c.selectVariant(variant(c, 'm11'));
      expect(text(c), '1 Lightning Bolt (M11) 149\n');
    });
  });

  /// Le site, une version de store : le jeu n'a pas de catalogue (AC-21).
  group('AC-21 — sans catalogue', () {
    const art = '[mpc: dom1 Dom]';
    const mixed =
        '1 Lightning Bolt (2ED) 162 $art\n'
        '3 Lightning Bolt (2ED) 162\n'
        '1 Sol Ring (C21) 263\n';

    setUp(() => h.mpc = null);

    test('The printing is shown, and the deck says so', () async {
      final c = await opened(text: mixed);
      final p = preview(c);
      expect(p.mpc, isNull);
      expect(
        [for (final g in p.groupOf('OB')) (g.qty, g.code, g.mpcLabel)],
        [(1, '2ED 162', null), (3, '2ED 162', null)],
      );
      expect(p.shownWarnings.mpcUnavailable, 1);
      expect(p.shownWarnings.count, p.warnings.count + 1);
      expect(PreviewGrid.legendOf(p, 'OB'), '2ED 162');
      expect(p.allCopiesSame('OB'), isTrue);
      expect(text(c), mixed);
    });

    test('One art on several lines and both faces count once each', () async {
      final c = await opened(
        text:
            '2 Lightning Bolt (2ED) 162 $art\n'
            '1 Lightning Bolt (M11) 149 $art\n'
            '1 Delver of Secrets (ISD) 51 [mpc: a A] [mpc-verso: b B]\n'
            '1 Sol Ring (C21) 263 [mpc: c C] [mpc-verso: d D]\n',
      );
      expect(preview(c).shownWarnings.mpcUnavailable, 4);
    });

    test('With a catalog, nothing to say', () async {
      h.mpc = MpcSupport(catalog: catalog, images: images);
      final c = await opened(text: mixed);
      expect(preview(c).shownWarnings.mpcUnavailable, 0);
    });

    test('« + » and « − » keep the tag on its line', () async {
      final c = await opened(text: mixed);
      c.stepCardCopies('OB', 1);
      expect(
        text(c),
        contains(
          '1 Lightning Bolt (2ED) 162 $art\n4 Lightning Bolt (2ED) 162\n',
        ),
      );
      for (var i = 0; i < 4; i++) {
        c.stepCardCopies('OB', -1);
      }
      expect(text(c), startsWith('1 Lightning Bolt (2ED) 162 $art\n1 Sol'));
      expect(preview(c).shownWarnings.mpcUnavailable, 1);
    });

    test('The printing of one copy changes that copy alone', () async {
      final c = await opened(text: mixed);
      await c.openCopy('OB', 3);
      c.selectVariant(variant(c, 'm11'));
      expect(
        text(c),
        startsWith(
          '1 Lightning Bolt (2ED) 162 $art\n'
          '2 Lightning Bolt (2ED) 162\n'
          '1 Lightning Bolt (M11) 149\n',
        ),
      );
      // La ligne qui porte l'art le garde aussi, sur sa nouvelle impression.
      await c.openCopy('OB', 0);
      c.selectVariant(variant(c, 'm11'));
      expect(
        text(c),
        startsWith(
          '1 Lightning Bolt (M11) 149 $art\n'
          '2 Lightning Bolt (2ED) 162\n'
          '1 Lightning Bolt (M11) 149\n',
        ),
      );
      expect(preview(c).groupOf('OB'), hasLength(3));
      // Revenu à l'impression d'origine : la decklist aussi.
      c.selectVariant(variant(c, '2ed'));
      expect(text(c), startsWith('1 Lightning Bolt (2ED) 162 $art\n'));
    });

    test('The language too, and the rest is read again the same', () async {
      final c = await opened(text: mixed);
      await c.openCopy('OB', 0);
      await c.setGroupLanguage(CardLanguage.fr);
      expect(
        text(c),
        startsWith(
          '1 Lightning Bolt (2ED) 162 [fr] $art\n'
          '3 Lightning Bolt (2ED) 162\n',
        ),
      );
      final again = await opened(text: text(c));
      expect([for (final g in preview(again).groupOf('OB')) g.qty], [1, 3]);
    });

    test('A design replaces it, as with a catalog', () async {
      final c = await opened(text: mixed, library: [alter]);
      await c.openCopy('OB', 0);
      c.selectDesign(alter);
      expect(
        text(c),
        startsWith('1 Lightning Bolt (2ED) 162 [perso: Bolt alter]\n3 '),
      );
      expect(preview(c).shownWarnings.mpcUnavailable, 0);
    });

    test('A token keeps its art when the section is written', () async {
      final c = await opened(
        text:
            '1 Sol Ring (C21) 263\n\n// Jetons\n'
            '2 Treasure (TAFR) 15 [mpc: tre1 Dom] // '
            'Soldier (TMKC) 3 [mpc: sol1 Eve]\n',
      );
      expect(preview(c).shownWarnings.mpcUnavailable, 2);
      expect(
        [for (final t in preview(c).tokens) t.card.mpcLabel],
        [null, null],
      );
      c.setTokenQty(preview(c).tokens.first.key, 3);
      expect(
        text(c),
        contains(
          '2 Treasure (TAFR) 15 [mpc: tre1 Dom] // '
          'Soldier (TMKC) 3 [mpc: sol1 Eve]',
        ),
      );
      expect(text(c), contains('1 Treasure (TAFR) 15 [mpc: tre1 Dom]\n'));
    });

    // Relecture de L3 : chaque exemplaire garde le sien, sans le donner.
    group('two arts on the same card', () {
      const two =
          '1 Lightning Bolt (2ED) 162 [mpc: aaa Dom]\n'
          '1 Lightning Bolt (2ED) 162 [mpc: bbb Eve]\n'
          '2 Lightning Bolt (2ED) 162\n1 Sol Ring (C21) 263\n';
      const moved =
          '1 Lightning Bolt (M11) 149 [mpc: aaa Dom]\n'
          '1 Lightning Bolt (M11) 149 [mpc: bbb Eve]\n'
          '2 Lightning Bolt (M11) 149\n1 Sol Ring (C21) 263\n';

      for (final from in const [0, 1, 3]) {
        test('« Aux N » from copy ${from + 1}', () async {
          final c = await opened(text: two);
          await c.openCopy('OB', from);
          c.applyVariantToAll(variant(c, 'm11'));
          expect(text(c), moved);
          expect(preview(c).shownWarnings.mpcUnavailable, 2);
          expect(preview(c).allCopiesSame('OB'), isTrue);
          expect(preview(c).openCard!.code, 'M11 149');
          expect(preview(c).openCopyRef!.index, from);
          c.undoPreview();
          expect(text(c), two);
        });
      }

      test('« Appliquer aux N exemplaires »', () async {
        final c = await opened(text: two);
        await c.openCopy('OB', 3);
        c.selectVariant(variant(c, 'm11'));
        c.applyToAllCopies();
        expect(text(c), moved);
        // Rien de plus à appliquer.
        final undo = preview(c).undo;
        c.applyToAllCopies();
        expect(preview(c).undo, undo);
      });

      test('« Déjà appliqués » lists what is seen', () async {
        final c = await opened(text: two);
        await c.openCopy('OB', 0);
        expect(preview(c).appliedArts, isEmpty);
        await c.openCopy('OB', 3);
        c.selectVariant(variant(c, 'm11'));
        final applied = preview(c).appliedArts.single;
        expect(applied.qty, 3);
        expect(preview(c).groupShowing('OB', applied.art), isNotNull);
      });

      test('« Déjà appliqués » gives the printing, not the art', () async {
        final c = await opened(text: two);
        await c.openCopy('OB', 3);
        c.selectVariant(variant(c, 'm11'));
        await c.openCopy('OB', 1);
        c.applyArtToCopy(preview(c).appliedArts.single.art);
        expect(
          text(c),
          '1 Lightning Bolt (2ED) 162 [mpc: aaa Dom]\n'
          '1 Lightning Bolt (M11) 149 [mpc: bbb Eve]\n'
          '1 Lightning Bolt (2ED) 162\n'
          '1 Lightning Bolt (M11) 149\n1 Sol Ring (C21) 263\n',
        );
        expect(preview(c).openCard!.code, 'M11 149');
        // Et le retour, depuis l'exemplaire sans art.
        await c.openCopy('OB', 3);
        c.applyArtToCopy(preview(c).appliedArts.single.art);
        expect(text(c), contains('2 Lightning Bolt (2ED) 162\n'));
      });
    });

    // Seconde relecture de L3 : chaque art garde le dos qu'on lui a choisi.
    for (final all in const [true, false]) {
      test(
        'Two tokens keep their backs (${all ? 'Aux N' : 'Appliquer'})',
        () async {
          when(() => h.printings.printings('OT', multilingual: false))
              .thenAnswer(
                (_) async => [
                  printing('tafr', '15', 'Treasure'),
                  printing('tznr', '9', 'Treasure'),
                ],
              );
          final c = await opened(
            text:
                '1 Sol Ring (C21) 263\n\n// Jetons\n'
                '1 Treasure (TAFR) 15 [mpc: tre1 Dom] // Soldier (TMKC) 3\n'
                '1 Treasure (TAFR) 15 [mpc: tre2 Eve] // Soldier (TMKC) 3\n',
          );
          await c.openCopy('OT', 0);
          if (all) {
            c.applyVariantToAll(variant(c, 'tznr'));
          } else {
            c.selectVariant(variant(c, 'tznr'));
            c.applyToAllCopies();
          }
          expect(
            text(c),
            endsWith(
              '1 Treasure (TZNR) 9 [mpc: tre1 Dom] // Soldier (TMKC) 3\n'
              '1 Treasure (TZNR) 9 [mpc: tre2 Eve] // Soldier (TMKC) 3\n',
            ),
          );
        },
      );
    }

    test('A token left out no longer counts', () async {
      final c = await opened(
        text:
            '1 Sol Ring (C21) 263\n\n// Jetons\n'
            '1 Treasure (TAFR) 15 [mpc: tre1 Dom]\n'
            '1 Soldier (TMKC) 3\n',
      );
      expect(preview(c).shownWarnings.mpcUnavailable, 1);
      c.toggleToken(preview(c).tokens.first.key);
      expect(text(c), isNot(contains('tre1')));
      expect(preview(c).shownWarnings.mpcUnavailable, 0);
    });

    test('A card taken out no longer counts', () async {
      final c = await opened(text: mixed);
      c.removeCard('OB');
      expect(preview(c).shownWarnings.mpcUnavailable, 0);
    });
  });
}
