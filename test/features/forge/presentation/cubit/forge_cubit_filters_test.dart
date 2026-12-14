import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/art_filters.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/design.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';

import '../../../../support/forge_fakes.dart';

/// FT-124 : filtres des impressions — état, remise à zéro, impressions
/// affichées (AC-3).

ResolvedCard card(String key, String name, String oracle) => ResolvedCard(
  key: CardKey(key),
  name: name,
  faces: [
    CardFace(side: FaceSide.front, imageUrl: Uri.parse('https://c/$key.png')),
  ],
  identity: oracle,
  thumbnailUrl: Uri.parse('https://c/normal/$key.jpg'),
  set: key.split('-').first,
  number: key.split('-').last,
);

Printing printing(String set, String number, {String name = 'Plains'}) =>
    Printing(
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

Map<String, Object?> localized(String set, String number) => {
  'object': 'card',
  'name': 'Plains',
  'printed_name': 'Plaine',
  'lang': 'fr',
  'set': set,
  'collector_number': number,
  'oracle_id': 'OP',
  'image_status': 'highres_scan',
  'layout': 'normal',
  'image_uris': {
    'normal': 'https://c/normal/$set-$number-fr.jpg',
    'large': 'https://c/large/$set-$number-fr.jpg',
  },
};

final plainsOtj = card('otj-272', 'Plains', 'OP');
final plainsBlb = card('blb-262', 'Plains', 'OP');
final sol = card('c21-263', 'Sol Ring', 'OS');
final bolt = card('2x2-117', 'Lightning Bolt', 'OB');

final alter = Design(
  id: 'a1',
  name: 'Bolt alter',
  identity: 'OB',
  cardName: 'Lightning Bolt',
  createdAt: DateTime.utc(2026, 11, 1),
  frontPath: '/designs/a1-front.png',
  size: const ImageSize(644, 900),
);

const deck = '11 Plains (OTJ) 272\n1 Sol Ring (C21) 263';

void main() {
  late ForgeHarness h;

  setUp(() {
    h = ForgeHarness();
    h.localized.cards.addAll({
      'otj/272/fr': localized('otj', '272'),
      'blb/262/fr': localized('blb', '262'),
    });
  });

  Future<ForgeCubit> opened(
    ForgeCubit c, {
    String text = deck,
    List<Design> library = const [],
  }) async {
    h.designs.designs.addAll(library);
    await c.start();
    c.pasteText(text);
    when(() => h.resolver.resolve(any(), onProgress: any(named: 'onProgress')))
        .thenAnswer(
          (_) async => ResolveResult(
            resolved: {
              for (final x in [plainsOtj, plainsBlb, sol, bolt]) x.key: x,
            },
            notFound: const [],
          ),
        );
    when(() => h.printings.printings('OP', multilingual: false)).thenAnswer(
      (_) async => [
        printing('otj', '272'),
        printing('blb', '262'),
        printing('dsk', '272'),
        printing('dsk', '277'),
      ],
    );
    when(() => h.printings.printings('OB', multilingual: false)).thenAnswer(
      (_) async => [
        printing('2x2', '117', name: 'Lightning Bolt'),
        printing('m11', '149', name: 'Lightning Bolt'),
      ],
    );
    await c.openPreview();
    return c;
  }

  List<String> shown(ForgeCubit c) => [
    for (final v in c.state.preview!.shownPrintings!) v.key.value,
  ];

  List<String> catalogueOf(ForgeCubit c, bool Function(ArtworkVariant) keep) =>
      [
        for (final v in c.state.preview!.openVariants!)
          if (keep(v)) v.key.value,
      ];

  group('FT-124 AC-3 — filtres', () {
    test('Each filter is set and removed; « Tout retirer » clears', () async {
      final c = await opened(h.build());
      await c.openCopy('OP', 2);
      c.setSetFilter('dsk');
      c.setArtistFilter('A');
      c.setFullArtFilter(true);
      expect(
        c.state.preview!.filters,
        const ArtFilters(fullArt: true, set: 'dsk', artist: 'A'),
      );
      c.setSetFilter(null);
      expect(c.state.preview!.filters.set, isNull);
      expect(c.state.preview!.filters.artist, 'A');
      c.clearFilters();
      expect(c.state.preview!.filters, ArtFilters.none);
      await c.close();
    });

    test('Shown printings and zoom stops follow the filters', () async {
      final c = await opened(h.build());
      await c.openCopy('OP', 2);
      c.setSetFilter('dsk');
      final dsk = catalogueOf(c, (v) => v.set == 'dsk');
      expect(dsk, hasLength(2));
      expect(shown(c), dsk);
      expect([
        for (final v in c.state.preview!.zoomPrintings) v.key.value,
      ], dsk);
      c.setFullArtFilter(true);
      expect(shown(c), isEmpty);
      await c.close();
    });

    test('Kept across the copies of the same card', () async {
      final c = await opened(h.build());
      await c.openCopy('OP', 2);
      c.setSetFilter('dsk');
      await c.stepCopy(1);
      expect(c.state.preview!.filters.set, 'dsk');
      await c.openCopy('OP', 7);
      expect(c.state.preview!.filters.set, 'dsk');
      await c.close();
    });

    test('Cleared by another card and by closing the panel', () async {
      final c = await opened(h.build());
      await c.openCopy('OP', 2);
      c.setSetFilter('dsk');
      c.openCard(const CardKey('c21-263'));
      expect(c.state.preview!.filters, ArtFilters.none);
      await c.openCopy('OP', 0);
      c.setArtistFilter('A');
      c.closeCard();
      expect(c.state.preview!.filters, ArtFilters.none);
      await c.close();
    });
  });
}
