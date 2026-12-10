import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/riftbound/riftbound_catalog.dart';
import 'package:proxyforge/features/forge/data/riftbound/riftbound_decklist_parser.dart';

import '../../../../support/riftbound_fixtures.dart';

/// FT-119 AC-1, AC-4, AC-5 : le catalogue en mémoire, sur la fixture puis
/// sur le vrai asset embarqué.
void main() {
  group('FT-119 numbers and names', () {
    test('a written number becomes the one of the catalogue', () {
      expect(RiftboundCatalog.normalizeNumber('202'), '202');
      expect(RiftboundCatalog.normalizeNumber('202A'), '202a');
      expect(RiftboundCatalog.normalizeNumber('7'), '007');
      expect(RiftboundCatalog.normalizeNumber('300*'), '300s');
      expect(RiftboundCatalog.normalizeNumber('300S'), '300s');
      expect(RiftboundCatalog.normalizeNumber('R04a'), 'r04a');
      expect(RiftboundCatalog.normalizeNumber('r4'), 'r04');
      expect(RiftboundCatalog.normalizeNumber('SP1'), 'sp1');
      expect(RiftboundCatalog.normalizeNumber('T02'), 't02');
      expect(RiftboundCatalog.normalizeNumber('EN001'), isNull);
    });

    test('a catalogue number is written as Piltover Archive codes it', () {
      expect(RiftboundCatalog.writeNumber('202a'), '202a');
      expect(RiftboundCatalog.writeNumber('300s'), '300s');
      expect(RiftboundCatalog.writeNumber('r04a'), 'R04a');
      expect(RiftboundCatalog.writeNumber('sp1'), 'SP1');
      expect(RiftboundCatalog.writeNumber('t02'), 'T02');
    });

    test('case, typographic apostrophes, spaces ; comma and dash alike', () {
      expect(
        RiftboundCatalog.normalizeName('  KAI’SA  -  Survivor '),
        "kai'sa, survivor",
      );
      expect(
        RiftboundCatalog.normalizeName("Kai'Sa,Survivor"),
        "kai'sa, survivor",
      );
      expect(
        RiftboundCatalog.normalizeName('Tomb-Raider Barbara'),
        'tomb-raider barbara',
      );
    });
  });

  group('FT-119 fixture catalogue', () {
    final catalog = fixtureRiftboundCatalog();

    test('variants: normal, alt-art, overnumbered, special, signed', () {
      RiftboundVariant v(String set, String n) =>
          catalog.byCode(set, n)!.variant;
      expect(v('ogn', '249'), RiftboundVariant.normal);
      expect(v('ogn', '202a'), RiftboundVariant.altArt);
      expect(v('ogn', '300'), RiftboundVariant.overnumbered);
      expect(v('ven', 'sp1'), RiftboundVariant.special);
      expect(v('ogn', '300s'), RiftboundVariant.signed);
      // Runes et jetons hors série : des impressions normales.
      expect(v('rad', 'r04'), RiftboundVariant.normal);
      expect(v('rad', 'r04a'), RiftboundVariant.altArt);
      expect(v('unl', 't02'), RiftboundVariant.normal);
    });

    test('an image wider than tall is landscape, whatever the card type', () {
      expect(catalog.byCode('ogn', '284')!.landscape, isTrue);
      // Battlefield de SFD : déjà servi tourné.
      expect(catalog.byCode('sfd', '207')!.landscape, isFalse);
      expect(catalog.byCode('sfd', '207')!.type, 'battlefield');
    });

    test('display names follow Piltover Archive', () {
      String name(String set, String n) =>
          catalog.displayName(catalog.byCode(set, n)!);
      expect(name('ogn', '249'), 'Volibear, Relentless Storm');
      expect(name('ogn', '041'), 'Volibear, Furious');
      // Deux tags : le champion est celui qui nomme une unité de champion.
      expect(name('ven', '155'), 'Kennen, Heart of the Tempest');
      // Carte de signature : son sous-titre est son champion, non écrit.
      expect(name('ogn', '250'), 'Stormbringer');
      expect(name('unl', '041'), 'Allay, Eager Admirer');
      expect(name('ogn', '001'), 'Blazing Scorcher');
    });

    test('a signature card is found by its bare name', () {
      expect(catalog.named('Stormbringer').single.id, 'ogn-250-298');
    });

    test('a bare name shared by two cards names none', () {
      // Volibear, Furious et Volibear, Imposing.
      expect(catalog.named('Volibear'), isEmpty);
    });
  });

  group('FT-119 AC-1 the embedded asset', () {
    late final catalog = realRiftboundCatalog();

    test('at least 1400 cards, six sets or more', () {
      expect(catalog.cards.length, greaterThanOrEqualTo(1400));
      expect(catalog.sets.length, greaterThanOrEqualTo(6));
    });

    test('set and number pairs are unique', () {
      final codes = {
        for (final c in catalog.cards) '${c.set.code}-${c.number}',
      };
      expect(codes, hasLength(catalog.cards.length));
    });

    test('every normal printing that is not a token has a DotGG image', () {
      final missing = [
        for (final c in catalog.cards)
          if (c.variant == RiftboundVariant.normal &&
              !c.isToken &&
              c.dotgg == null)
            c.id,
      ];
      expect(missing, isEmpty);
    });

    test('no official image carries a query, every one is a PNG', () {
      for (final c in catalog.cards) {
        expect(
          c.image,
          matches(RegExp(r'^[0-9a-f]+-\d+x\d+\.png$')),
          reason: c.id,
        );
      }
    });

    test('every card of the two fixture decks is in it', () {
      for (final deck in [
        'piltover_volibear.txt',
        'piltover_akali_sideboard.txt',
      ]) {
        final parsed = const RiftboundDecklistParser().parse(
          riftboundFixture(deck),
        );
        expect(parsed.unrecognized, isEmpty, reason: deck);
        final missing = [
          for (final e in parsed.entries)
            if (catalog.named(e.name).isEmpty) e.name,
        ];
        expect(missing, isEmpty, reason: deck);
      }
    });

    test('the fixture catalogue is an extract of it', () {
      for (final c in fixtureRiftboundCatalog().cards) {
        final real = catalog.byCode(c.set.code, c.number);
        expect(real?.id, c.id);
        expect(real?.image, c.image, reason: c.id);
        expect(real?.dotgg, c.dotgg, reason: c.id);
      }
    });
  });
}
