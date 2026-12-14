import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/design.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/domain/models/related_part.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';

import '../../../../support/forge_fakes.dart';
import 'forge_cubit_designs_test.dart' show bolt, alter;

/// FT-113 : designs perso des jetons dans l'Aperçu.
ResolvedCard token(String key, String name, String oracle) => ResolvedCard(
  key: CardKey(key),
  name: name,
  faces: [
    CardFace(side: FaceSide.front, imageUrl: Uri.parse('https://c/$key.png')),
  ],
  identity: oracle,
  thumbnailUrl: Uri.parse('https://c/normal/$key.jpg'),
  set: key.split('-').first,
  number: key.split('-').last,
  kind: CardKind.token,
);

final treasure = token('tafr-15', 'Treasure', 'OT');
final treasure2 = token('tclb-2', 'Treasure', 'OT');
final soldier = token('tmkc-3', 'Soldier', 'OS');

Design tokenDesign(String id, String name) => Design(
  id: id,
  name: name,
  identity: 'OT',
  cardName: 'Treasure',
  createdAt: DateTime.utc(2026, 12, 10),
  frontPath: '/designs/$id-front.png',
  size: const ImageSize(744, 1039),
);

final gold = tokenDesign('t1', 'Or');

const tafr = CardKey('tafr-15');
const tmkc = CardKey('tmkc-3');
const perso = CardKey('perso-t1');
const deck = '4 Lightning Bolt (2X2) 117';
const image = '/u/tresor.png';

Printing printing(String set, String number) => Printing(
  set: set,
  setName: set.toUpperCase(),
  number: number,
  lang: 'en',
  name: 'Treasure',
  printedName: null,
  artist: 'A',
  frameEffects: const [],
  releasedAt: DateTime(2024),
  paper: true,
  digital: false,
  thumbnailUrl: Uri.parse('https://c/normal/$set-$number.jpg'),
  layout: 'token',
);

void main() {
  late ForgeHarness h;

  setUp(() => h = ForgeHarness());

  Future<ForgeCubit> opened(
    ForgeCubit c,
    String text, {
    List<Design> library = const [],
  }) async {
    h.designs.designs.addAll(library);
    h.designs.sizes[image] = const ImageSize(744, 1039);
    await c.start();
    c.pasteText(text);
    final all = [bolt, treasure, treasure2, soldier];
    when(() => h.resolver.resolve(any(), onProgress: any(named: 'onProgress')))
        .thenAnswer(
          (_) async => ResolveResult(
            resolved: {for (final x in all) x.key: x},
            notFound: const [],
          ),
        );
    when(
      () => h.printings.printings('OT', multilingual: false),
    ).thenAnswer((_) async => [printing('tafr', '15'), printing('tclb', '2')]);
    await c.openPreview();
    return c;
  }

  PreviewToken tokenOf(ForgeCubit c, String name) =>
      c.state.preview!.tokens.firstWhere((t) => t.card.name == name);

  group('FT-113 AC-4 — appliquer un design à un jeton', () {
    blocTest<ForgeCubit, ForgeState>(
      'AC-4 - Un jeton à design s\'ouvre habillé',
      build: () => h.build(),
      act: (c) => opened(
        c,
        '$deck\n// Jetons\n2 Treasure (TAFR) 15 [perso: Or]',
        library: [gold],
      ),
      verify: (c) {
        final p = c.state.preview!;
        final t = tokenOf(c, 'Treasure');
        expect(t.key, perso);
        expect(t.enabled, isTrue);
        expect(t.card.qty, 2);
        expect(t.card.design, gold);
        expect(t.card.thumbnailUrl, Uri.file('/designs/t1-front.png'));
        expect(t.card.code, 'TAFR 15');
        expect(t.card.missingDesign, isNull);
        expect(p.tokenCount, 2);
        expect(p.missingDesignCount, 0);
        expect(
          c.state.input.text,
          '$deck\n// Jetons\n2 Treasure (TAFR) 15 [perso: Or]',
          reason: 'no action, no rewrite',
        );
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-4 - Importer une image pour un jeton',
      build: () => h.build(),
      act: (c) async {
        await opened(
          c,
          '$deck\n// Jetons\n2 Treasure (TAFR) 15',
          library: [alter],
        );
        await c.openCard(tafr);
        // Les designs proposés sont ceux du jeton, pas ceux de Bolt.
        final p = c.state.preview!;
        expect(p.designsFor(p.openCard!.identity), isEmpty);
        await c.importDesign(image);
        final crop = c.state.preview!.crop!;
        expect(crop.cardName, 'Treasure');
        expect(crop.code, 'TAFR 15');
        expect(crop.target, tafr);
        expect(crop.suggestedName, 'tresor');
        await c.confirmCrop('Or');
        final q = c.state.preview!;
        final t = tokenOf(c, 'Treasure');
        expect(t.key, const CardKey('perso-d2'));
        expect(t.card.design?.name, 'Or');
        expect(q.designs.byName('Or')?.identity, 'OT');
        expect(q.designs.byName('Or')?.cardName, 'Treasure');
        expect(q.open, const CardKey('perso-d2'));
        expect(q.modifiedCount, 1);
        expect(q.undo?.kind, PreviewUndoKind.designImported);
        expect(
          c.state.input.text,
          '$deck\n// Jetons\n2 Treasure (TAFR) 15 [perso: Or]\n',
        );
        c.undoPreview();
      },
      verify: (c) {
        expect(tokenOf(c, 'Treasure').key, tafr);
        expect(c.state.input.text, '$deck\n// Jetons\n2 Treasure (TAFR) 15');
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'Dropping an image on a token tile opens its crop',
      build: () => h.build(),
      act: (c) async {
        await opened(c, '$deck\n// Jetons\n2 Treasure (TAFR) 15');
        await c.dropDesignOn(tafr, image);
      },
      verify: (c) {
        final p = c.state.preview!;
        expect(p.open, tafr);
        expect(p.crop?.target, tafr);
        expect(p.crop?.cardName, 'Treasure');
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-4 - Le design suit le dos d\'une paire',
      build: () => h.build(),
      act: (c) async {
        await opened(
          c,
          '$deck\n// Jetons\n1 Soldier (TMKC) 3 // Treasure (TAFR) 15',
          library: [gold],
        );
        await c.openCard(tafr);
        c.selectDesign(gold);
      },
      verify: (c) {
        final p = c.state.preview!;
        expect(p.tokenPins[tmkc], perso);
        expect(p.undo?.kind, PreviewUndoKind.designApplied);
        expect(
          c.state.input.text,
          '$deck\n// Jetons\n1 Soldier (TMKC) 3 // Treasure (TAFR) 15 [perso: Or]\n',
        );
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'A pair read with a design on each face',
      build: () => h.build(),
      act: (c) => opened(
        c,
        '$deck\n// Jetons\n1 Treasure (TAFR) 15 [perso: Or] // Soldier (TMKC) 3 [perso: X]',
        library: [gold],
      ),
      verify: (c) {
        final p = c.state.preview!;
        expect(tokenOf(c, 'Treasure').key, perso);
        expect(tokenOf(c, 'Soldier').card.missingDesign, 'X');
        expect(p.tokenPins[perso], tmkc);
        expect(p.tokenDuplex, isTrue);
        expect(p.missingDesignCount, 1);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-4 - Revenir à Scryfall',
      build: () => h.build(),
      act: (c) async {
        await opened(
          c,
          '$deck\n// Jetons\n2 Treasure (TAFR) 15 [perso: Or]',
          library: [gold],
        );
        await c.openCard(perso);
        c.revertToScryfall();
      },
      verify: (c) {
        final t = tokenOf(c, 'Treasure');
        expect(t.key, tafr);
        expect(t.card.design, isNull);
        expect(c.state.preview!.open, tafr);
        expect(c.state.input.text, '$deck\n// Jetons\n2 Treasure (TAFR) 15\n');
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'The same design on a second printing merges the two tokens',
      build: () => h.build(),
      act: (c) async {
        await opened(
          c,
          '$deck\n// Jetons\n1 Treasure (TAFR) 15 [perso: Or]\n2 Treasure (TCLB) 2',
          library: [gold],
        );
        await c.openCard(const CardKey('tclb-2'));
        c.selectDesign(gold);
      },
      verify: (c) {
        final ts = c.state.preview!.tokens
            .where((t) => t.card.name == 'Treasure')
            .toList();
        expect(ts, hasLength(1));
        expect(ts.single.key, perso);
        expect(ts.single.card.qty, 3);
        expect(
          c.state.input.text,
          '$deck\n// Jetons\n3 Treasure (TAFR) 15 [perso: Or]\n',
        );
      },
    );
  });

  group('FT-113 AC-5 — image manquante', () {
    blocTest<ForgeCubit, ForgeState>(
      'AC-5 - Garder l\'impression d\'un jeton à image manquante',
      build: () => h.build(),
      act: (c) async {
        await opened(
          c,
          '$deck\n// Jetons\n1 Treasure (TAFR) 15 [perso: Inconnu]',
        );
        final p = c.state.preview!;
        expect(tokenOf(c, 'Treasure').card.missingDesign, 'Inconnu');
        expect(tokenOf(c, 'Treasure').key, tafr);
        expect(p.missingDesignCount, 1);
        // Une autre action sur les jetons garde le suffixe.
        c.setTokenQty(tafr, 2);
        expect(
          c.state.input.text,
          '$deck\n// Jetons\n2 Treasure (TAFR) 15 [perso: Inconnu]\n',
        );
        c.keepPrinting(tafr);
      },
      verify: (c) {
        expect(tokenOf(c, 'Treasure').card.missingDesign, isNull);
        expect(c.state.preview!.missingDesignCount, 0);
        expect(c.state.input.text, '$deck\n// Jetons\n2 Treasure (TAFR) 15\n');
      },
    );
  });

  group('FT-113 AC-6 — Mes designs', () {
    blocTest<ForgeCubit, ForgeState>(
      'Usage counts token copies; renaming rewrites the token suffix',
      build: () => h.build(),
      act: (c) async {
        await opened(
          c,
          '$deck\n// Jetons\n2 Treasure (TAFR) 15 [perso: Or]',
          library: [gold],
        );
        expect(c.state.preview!.designUsage(gold), 2);
        await c.renameDesign(gold, 'Trésor');
      },
      verify: (c) {
        expect(tokenOf(c, 'Treasure').card.design?.name, 'Trésor');
        expect(
          c.state.input.text,
          '$deck\n// Jetons\n2 Treasure (TAFR) 15 [perso: Trésor]',
        );
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-6 - Supprimer un design porté par un jeton',
      build: () => h.build(),
      act: (c) async {
        await opened(
          c,
          '$deck\n// Jetons\n2 Treasure (TAFR) 15 [perso: Or]',
          library: [gold],
        );
        await c.openCard(perso);
        await c.deleteDesign(gold);
      },
      verify: (c) {
        final t = tokenOf(c, 'Treasure');
        expect(t.key, tafr);
        expect(t.card.design, isNull);
        expect(c.state.preview!.open, tafr);
        expect(c.state.input.text, '$deck\n// Jetons\n2 Treasure (TAFR) 15');
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'Replacing the image re-dresses the token',
      build: () => h.build(),
      act: (c) async {
        await opened(
          c,
          '$deck\n// Jetons\n2 Treasure (TAFR) 15 [perso: Or]',
          library: [gold],
        );
        await c.replaceDesignImage(gold, image);
        expect(c.state.preview!.crop?.applyTo, 2);
        await c.confirmCrop('Or');
      },
      verify: (c) {
        final t = tokenOf(c, 'Treasure');
        expect(t.card.design?.name, 'Or');
        expect(t.key, isNot(perso));
        expect(t.key.value, startsWith('perso-'));
      },
    );
  });

  // FT-126 (pivot annoncé) : tests du compteur d'un jeton (FT-113 AC-9) retirés,
  // le choix par exemplaire d'un jeton est couvert par FT-125.
}
