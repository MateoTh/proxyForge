import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/domain/printing_catalog.dart';

import '../../../support/fixtures.dart';

import 'package:proxyforge/features/forge/data/magic/scryfall_printing.dart';

List<Printing> fixturePrintings() {
  final json = scryfallFixture('printings_nadiers_nightblade');
  return [
    for (final c in json['data'] as List)
      ScryfallPrinting.fromJson((c as Map).cast<String, Object?>())!,
  ];
}

Printing printing({
  String set = 'tst',
  String number = '1',
  String lang = 'en',
  List<String> games = const ['paper'],
  bool digital = false,
  Uri? thumbnail,
  bool withThumbnail = true,
}) => Printing(
  set: set,
  setName: 'Test',
  number: number,
  lang: lang,
  name: 'Card',
  printedName: null,
  artist: 'A',
  frameEffects: const [],
  releasedAt: DateTime(2024),
  paper: games.contains('paper'),
  digital: digital,
  thumbnailUrl: withThumbnail
      ? (thumbnail ?? Uri.parse('https://c/$set-$number.jpg'))
      : null,
  layout: 'normal',
);

void main() {
  group('PrintingCatalog', () {
    test('AC-2 - Variants from the real fixture', () {
      final printings = fixturePrintings();
      expect(printings, hasLength(37));

      final variants = PrintingCatalog.build(
        printings,
        current: const CardKey('cmr-136'),
      );

      expect(variants.map((v) => '${v.set.toUpperCase()} ${v.number}'), [
        'PLST BLC-184',
        'BLC 184',
        'MH3 275',
        'CMM 641',
        'CMM 175',
        'CMR 136',
      ]);
      final cmr = variants.last;
      expect(cmr.languages, hasLength(9));
      expect(cmr.primary.lang, 'en');
      expect(cmr.primary.printedName, isNull);
      expect(cmr.languages['fr']!.printedName, 'Lamenuit de Nadier');
      expect(cmr.isCurrent, isTrue);
      expect(variants.where((v) => v.isCurrent), hasLength(1));

      final cmm641 = variants[3];
      expect(cmm641.primary.frameEffects, ['inverted']);
      expect(cmm641.primary.artist, 'Douglas Shuler');
      expect(cmm641.primary.setName, 'Commander Masters');
      expect(cmm641.primary.releasedAt, DateTime(2023, 8, 4));
      expect(cmm641.key, const CardKey('cmm-641'));
      expect(
        cmm641.primary.thumbnailUrl.toString(),
        contains('cards.scryfall.io/normal/'),
      );
    });

    test('AC-2 - Primary falls back to the first language when there is no English', () {
      final variants = PrintingCatalog.build([
        printing(lang: 'ja'),
        printing(lang: 'fr'),
      ], current: const CardKey('x-1'));

      expect(variants.single.primary.lang, 'ja');
      expect(variants.single.isCurrent, isFalse);
    });

    test('AC-3 - Unprintable printings are excluded', () {
      final variants = PrintingCatalog.build([
        printing(set: 'ok', number: '1'),
        printing(set: 'ar', number: '2', games: const ['arena'], digital: true),
        printing(set: 'mt', number: '3', games: const ['mtgo']),
        printing(set: 'ni', number: '4', withThumbnail: false),
      ], current: const CardKey('ok-1'));

      expect(variants.map((v) => v.set), ['ok']);
    });
  });

  group('Printing.fromJson', () {
    test('AC-2 - DFC thumbnail comes from the first face', () {
      final transform = scryfallFixture('transform');

      final p = ScryfallPrinting.fromJson(transform)!;

      expect(p.layout, 'transform');
      expect(
        p.thumbnailUrl.toString(),
        ((transform['card_faces'] as List)[0] as Map)['image_uris']['normal'],
      );
    });

    test('FT-064 AC-1 - DFC back thumbnail comes from the second face', () {
      final transform = scryfallFixture('transform');
      final p = ScryfallPrinting.fromJson(transform)!;
      expect(
        p.backThumbnailUrl.toString(),
        ((transform['card_faces'] as List)[1] as Map)['image_uris']['normal'],
      );
      expect(
        ScryfallPrinting.fromJson(scryfallFixture('normal'))!.backThumbnailUrl,
        isNull,
      );
    });

    test('AC-2 - Missing set or number yields null', () {
      expect(ScryfallPrinting.fromJson({'name': 'x'}), isNull);
    });
  });
}
