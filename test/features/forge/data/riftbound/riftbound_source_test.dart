import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/riftbound/riftbound_catalog.dart';
import 'package:proxyforge/features/forge/data/riftbound/riftbound_decklist_parser.dart';
import 'package:proxyforge/features/forge/data/riftbound/riftbound_source.dart';
import 'package:proxyforge/features/forge/domain/models/border_color.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/domain/models/related_part.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';

import '../../../../support/riftbound_fixtures.dart';

/// FT-119 AC-4, AC-5, AC-6 : résolution par nom et par code, autres
/// impressions et adresses des images officielles, sur le catalogue de
/// fixture, sans réseau.
void main() {
  const parser = RiftboundDecklistParser();
  const riot =
      'https://cmsassets.rgpub.io/sanity/images/dsfx7636/game_data_live/';

  late RiftboundSource source;
  late int loads;

  setUp(() {
    loads = 0;
    source = RiftboundSource(
      catalog: () {
        loads++;
        return loadFixtureRiftboundCatalog();
      },
    );
  });

  Future<ResolvedCard?> one(String line) async {
    final entry = parser.parseLine(line)!;
    return (await source.resolve([entry])).resolved[entry.key];
  }

  String written(String set, String number) =>
      '${set.toUpperCase()}-${RiftboundCatalog.writeNumber(number)}';

  String code(ResolvedCard? c) => written(c?.set ?? '?', c?.number ?? '?');

  List<String> codes(List<Printing> printings) => [
    for (final p in printings) written(p.set, p.number),
  ];

  group('FT-119 AC-4 resolution by name, without network', () {
    test('the two Piltover Archive exports resolve entirely', () async {
      for (final deck in [
        'piltover_volibear.txt',
        'piltover_akali_sideboard.txt',
      ]) {
        final entries = parser.parse(riftboundFixture(deck)).entries;
        final result = await source.resolve(entries);
        expect(result.notFound, isEmpty, reason: deck);
        for (final e in entries) {
          expect(result.resolved[e.key], isNotNull, reason: e.name);
        }
      }
    });

    test(
      'Scenario: AC-4 - A Legend is found by its champion and title',
      () async {
        // Given la ligne « 1 Volibear, Relentless Storm »
        // When la carte est résolue
        final card = await one('1 Volibear, Relentless Storm');
        // Then c'est la Legend OGN-249, nommée « Volibear, Relentless Storm »
        expect(code(card), 'OGN-249');
        expect(card!.name, 'Volibear, Relentless Storm');
      },
    );

    test('default printing: the oldest normal one', () async {
      // Pas VEN-167, réédition overnumbered.
      expect(code(await one('3 Vi, Destructive')), 'OGN-036');
      expect(code(await one("3 Kai'Sa, Survivor")), 'OGN-039');
      // Cinq impressions de la rune : la normale d'Origins.
      expect(code(await one('4 Fury Rune')), 'OGN-007');
      // SFD-036 avant UNL-221 (overnumbered).
      expect(code(await one('2 Lonely Poro')), 'SFD-036');
    });

    test('name: case, apostrophe, spaces ; comma or dash', () async {
      for (final line in [
        "3 kai'sa, survivor",
        '3 Kai’Sa, Survivor',
        "3 Kai'Sa - Survivor",
        "3  KAI'SA,  SURVIVOR",
      ]) {
        expect(code(await one(line)), 'OGN-039', reason: line);
      }
      expect(code(await one('1 Volibear - Relentless Storm')), 'OGN-249');
    });

    test('a Legend with two tags is found by its champion', () async {
      final card = await one('1 Kennen, Heart of the Tempest');
      expect(code(card), 'VEN-155');
      expect(card!.name, 'Kennen, Heart of the Tempest');
    });

    test('a name with a comma and no subtitle', () async {
      expect(code(await one('1 Allay, Eager Admirer')), 'UNL-041');
    });

    test('a signature card is written without its champion', () async {
      final card = await one('3 Stormbringer');
      expect(code(card), 'OGN-250');
      expect(card!.name, 'Stormbringer');
    });

    test('a token typed by hand is resolved by name, front only', () async {
      final card = await one('3 Bird');
      expect(code(card), 'UNL-T02');
      expect(card!.faces, hasLength(1));
      expect(card.kind, CardKind.card);
    });

    test('with a code: the card of that set and number', () async {
      final card = await one('3 Jinx, Rebel OGN-202a');
      expect(code(card), 'OGN-202a');
      expect(card!.name, 'Jinx, Rebel');
      expect(code(await one('1 Whatever OGN-300*')), 'OGN-300s');
    });

    test(
      'an unknown code is not found, without falling back on the name',
      () async {
        final entries = [
          parser.parseLine('3 Jinx, Rebel OGN-999')!,
          // Promo : absente de la galerie officielle.
          parser.parseLine('1 Blitzcrank, Impassive OPP-067')!,
          parser.parseLine('1 No Such Card')!,
        ];
        final result = await source.resolve(entries);
        expect(result.resolved, isEmpty);
        expect(result.notFound, const [
          NotFoundCard(name: 'Jinx, Rebel', setCode: 'ogn', number: '999'),
          NotFoundCard(
            name: 'Blitzcrank, Impassive',
            setCode: 'opp',
            number: '067',
          ),
          NotFoundCard(name: 'No Such Card'),
        ]);
      },
    );

    test(
      'the resolved card carries set, number, artist, display name',
      () async {
        final card = (await one('1 Volibear, Relentless Storm'))!;
        expect(card.set, 'ogn');
        expect(card.number, '249');
        expect(card.lang, 'en');
        expect(card.details.artist, 'Grafit Studio');
        expect(card.details.faceNames, ['Volibear, Relentless Storm']);
        expect(card.details.setName, 'Origins');
        expect(card.details.releaseYear, 2025);
        expect(card.illustration, isNull);
        expect(card.parts, isEmpty);
        expect(card.borderColor, BorderColor.black);
      },
    );

    test('the catalogue is read once ; progress is reported', () async {
      final calls = <(int, int, int)>[];
      final entries = parser.parse(riftboundFixture('piltover_volibear.txt'));
      await source.resolve(
        entries.entries,
        onProgress: (u, i, n) => calls.add((u, i, n)),
      );
      await source.resolve(entries.entries);
      await source.printings('fury rune');
      expect(loads, 1);
      expect(calls, [(21, 1, 1)]);
    });

    test('a catalogue that fails to load is read again', () async {
      var fail = true;
      final flaky = RiftboundSource(
        catalog: () async {
          if (fail) throw const FormatException('asset');
          return fixtureRiftboundCatalog();
        },
      );
      final entry = parser.parseLine('1 Defy')!;
      await expectLater(flaky.resolve([entry]), throwsFormatException);
      fail = false;
      expect((await flaky.resolve([entry])).resolved, hasLength(1));
    });
  });

  group('FT-119 AC-5 identity and other printings', () {
    test('identity is the normalized name and subtitle', () async {
      expect((await one("3 Kai'Sa, Survivor"))!.identity, "kai'sa, survivor");
      expect(
        (await one('1 Volibear, Relentless Storm'))!.identity,
        'relentless storm',
      );
      expect((await one('4 Fury Rune'))!.identity, 'fury rune');
    });

    test('the Legend Volibear: normal, overnumbered, signed', () async {
      final identity = (await one('1 Volibear, Relentless Storm'))!.identity!;
      final printings = await source.printings(identity);
      expect(codes(printings), ['OGN-249', 'OGN-300', 'OGN-300s']);
      expect(printings.map((p) => p.name).toSet(), {
        'Volibear, Relentless Storm',
      });
    });

    test("Kai'Sa, Survivor: normal, alt-art, special series", () async {
      final printings = await source.printings("kai'sa, survivor");
      expect(codes(printings), ['OGN-039', 'OGN-039a', 'VEN-SP1']);
    });

    test('never another card of the same champion', () async {
      final legend = await source.printings('relentless storm');
      final furious = await source.printings('volibear, furious');
      expect(codes(furious), ['OGN-041', 'OGN-041a']);
      expect(codes(legend), isNot(contains('OGN-041')));
      expect(codes(legend), isNot(contains('OGN-158')));
    });

    test('at equal variant: by set rank, then by number', () async {
      // Normales OGN, VEN, RAD ; alt-art OGN, RAD.
      expect(codes(await source.printings('fury rune')), [
        'OGN-007',
        'VEN-R01',
        'RAD-R01',
        'OGN-007a',
        'RAD-R01a',
      ]);
      // Normale, alt-art, overnumbered SFD puis VEN, signée.
      expect(codes(await source.printings('irelia, fervent')), [
        'SFD-057',
        'SFD-057a',
        'SFD-225',
        'VEN-174',
        'SFD-225s',
      ]);
    });

    test('a printing is printable, in English, dated by its set', () async {
      final p = (await source.printings('jinx, rebel')).last;
      expect(p.key, const CardKey('ogn-202a'));
      expect(p.printable, isTrue);
      expect(p.lang, 'en');
      expect(p.printedName, isNull);
      expect(p.setName, 'Origins');
      expect(p.releasedAt.year, 2025);
      expect(p.artist, isNotNull);
      expect(p.faces.single.imageUrl.host, 'cmsassets.rgpub.io');
    });

    test('an unknown identity has no printing', () async {
      expect(await source.printings('no such card'), isEmpty);
    });

    test('printLanguages: the printing alone, in English', () async {
      final langs = await source.printLanguages('ogn', '202a');
      expect(codes(langs), ['OGN-202a']);
      expect(langs.single.lang, 'en');
      expect(await source.printLanguages('ogn', '999'), isEmpty);
    });

    test('printingsIn: nothing outside English', () async {
      expect(await source.printingsIn('jinx, rebel', CardLanguage.fr), isEmpty);
      expect(codes(await source.printingsIn('jinx, rebel', CardLanguage.en)), [
        'OGN-202',
        'OGN-202a',
      ]);
    });
  });

  group('FT-119 AC-6 official images, Battlefields turned', () {
    final catalog = fixtureRiftboundCatalog();
    String file(String set, String n) => catalog.byCode(set, n)!.image;

    test('print image: the Riot CDN file, without accountingTag', () async {
      final card = (await one('3 Vi, Destructive'))!;
      expect(
        card.faces.single.imageUrl,
        Uri.parse('$riot${file('ogn', '036')}'),
      );
      expect(card.faces.single.imageUrl.hasQuery, isFalse);
      expect(card.faces.single.source, isNull);
    });

    test('Scenario: AC-6 - A Battlefield fits a portrait slot', () async {
      // Given « 1 Obelisk of Power », dont l'image officielle fait 1038 × 744
      final official = catalog.byCode('ogn', '284')!;
      expect((official.width, official.height), (1038, 744));
      // When la carte est résolue
      final card = (await one('1 Obelisk of Power'))!;
      // Then son image est demandée avec « or=270 »
      expect(
        card.faces.single.imageUrl,
        Uri.parse('$riot${official.image}?or=270'),
      );
    });

    test('a Battlefield already served turned is taken as is', () async {
      final card = (await one("1 Emperor's Dais"))!;
      expect(code(card), 'SFD-207');
      expect(
        card.faces.single.imageUrl,
        Uri.parse('$riot${file('sfd', '207')}'),
      );
    });

    test('thumbnail: the same address in WebP, turned alike', () async {
      expect(
        (await one('3 Vi, Destructive'))!.thumbnailUrl,
        Uri.parse('$riot${file('ogn', '036')}?fm=webp'),
      );
      expect(
        (await one('1 Obelisk of Power'))!.thumbnailUrl,
        Uri.parse('$riot${file('ogn', '284')}?or=270&fm=webp'),
      );
      final printing = (await source.printings('obelisk of power')).single;
      expect(
        printing.thumbnailUrl,
        Uri.parse('$riot${file('ogn', '284')}?or=270&fm=webp'),
      );
      expect(
        printing.faces.single.imageUrl,
        Uri.parse('$riot${file('ogn', '284')}?or=270'),
      );
    });

    test('no print image of the two decks is asked in landscape', () async {
      for (final deck in [
        'piltover_volibear.txt',
        'piltover_akali_sideboard.txt',
      ]) {
        final entries = parser.parse(riftboundFixture(deck)).entries;
        final result = await source.resolve(entries);
        for (final card in result.resolved.values) {
          final official = catalog.byCode(card.set!, card.number!)!;
          final url = card.faces.single.imageUrl;
          expect(url.host, 'cmsassets.rgpub.io');
          expect(
            url.query,
            official.landscape ? 'or=270' : '',
            reason: card.name,
          );
          // `w=` recadre avec `or=` : jamais demandé.
          expect(url.queryParameters.containsKey('w'), isFalse);
        }
      }
    });
  });

  test('RiftboundVariant order is the order of the preview', () {
    expect(RiftboundVariant.values, [
      RiftboundVariant.normal,
      RiftboundVariant.altArt,
      RiftboundVariant.overnumbered,
      RiftboundVariant.special,
      RiftboundVariant.signed,
    ]);
  });
}
