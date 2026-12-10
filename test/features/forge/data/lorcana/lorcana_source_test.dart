import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/lorcana/lorcana_decklist_parser.dart';
import 'package:proxyforge/features/forge/data/lorcana/lorcana_gateway.dart';
import 'package:proxyforge/features/forge/data/lorcana/lorcana_source.dart';
import 'package:proxyforge/features/forge/domain/models/border_color.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/models/source_error.dart';
import 'package:proxyforge/features/forge/domain/printing_catalog.dart';
import 'package:proxyforge/features/forge/presentation/formats.dart';

import '../../../../support/lorcana_fixtures.dart';

/// FT-116 AC-3, AC-4 et AC-7 : la source Lorcana sur un `LorcanaGateway`,
/// rejouée sur les fixtures LorcanaJSON (et dreamborn pour le repli de
/// langue).
void main() {
  const parser = LorcanaDecklistParser();
  const elsa = 'elsasnowqueen';

  late CountingLorcana gateway;
  late LorcanaSource source;

  setUp(() {
    gateway = CountingLorcana(fixtureLorcanaJson());
    source = LorcanaSource(gateway: gateway);
  });

  Future<ResolvedCard?> one(String line) async {
    final e = parser.parseLine(line)!;
    return (await source.resolve([e])).resolved[e.key];
  }

  String code(ResolvedCard? c) => '${c?.set}-${c?.number}';
  String printingCode(Printing p) => '${p.set}-${p.number}';

  group('FT-116 AC-4 identity', () {
    test('the English full name, letters and digits, lower case', () {
      expect(lorcanaIdentity('Elsa - Snow Queen'), elsa);
      expect(lorcanaIdentity('Elsa, Snow Queen'), elsa);
      expect(lorcanaIdentity('Let it Go'), 'letitgo');
      expect(
        lorcanaIdentity('Tweedle Dee & Tweedle Dum - Strange Storytellers'),
        lorcanaIdentity('Tweedledee & Tweedledum - Strange Storytellers'),
      );
      expect(lorcanaIdentity('Élsa - Reine des Neiges'), 'élsareinedesneiges');
    });
  });

  group('FT-116 AC-3 resolution', () {
    test('by name: the most recent normal printing', () async {
      final card = (await one('4 Elsa - Snow Queen'))!;
      expect(code(card), '9-53');
      expect(card.name, 'Elsa - Snow Queen');
      expect(card.identity, elsa);
      expect(card.lang, 'en');
      expect(card.printedName, isNull);
      expect(
        card.faces.single.imageUrl,
        Uri.parse(
          'https://api.lorcana.ravensburger.com/images/en/set9/'
          '53_94f8295d6c2fe7a701470200b49db09246958def.jpg',
        ),
      );
      expect(
        card.thumbnailUrl,
        Uri.parse(
          'https://api.lorcana.ravensburger.com/images/en/set9/'
          '53_87e3a777fb5850d8a7d76d8426c984c755246cb0.jpg',
        ),
      );
      expect(card.illustration, isNull);
      expect(card.borderColor, BorderColor.black);
      expect(card.details.artist, 'Nicholas Kole');
      expect(card.details.setName, 'Fabled');
      expect(card.details.releaseYear, 2025);
      expect(card.details.faceNames, ['Elsa - Snow Queen']);
    });

    test('the whole fixture deck, with a single call to the gateway', () async {
      final entries = parser.parse(sonicBoomDeck()).entries;
      final r = await source.resolve(entries);
      expect(r.notFound, isEmpty);
      expect(r.resolved, hasLength(21));
      expect(gateway.calls, [CardLanguage.en]);
      expect(
        [for (final e in entries) code(r.resolved[e.key])],
        [
          '7-193', '5-157', '10-155', '7-164', '11-191', '2-142', '12-191', //
          '8-198', '10-173', '9-188', '9-195', '14-157', '9-151', '2-177', //
          '6-163', '12-197', '9-201', '3-195', '11-163', '1-198', '8-202', //
        ],
      );
    });

    test('by printing: the promo, the variant', () async {
      final promo = (await one('1 Elsa - Snow Queen #P1-3'))!;
      expect(code(promo), 'p1-3');
      expect(promo.key, const CardKey('p1-3'));
      expect(promo.details.setName, 'Promo P1');
      expect(promo.details.promo, isTrue);
      final variant = (await one('1 Dalmatian Puppy - Tail Wagger #3-4b'))!;
      expect(code(variant), '3-4b');
      expect(variant.faces.single.imageUrl.path, contains('/set3/4b_'));
    });

    test('an unknown printing is not found, even with a known name', () async {
      final e = parser.parseLine('4 Elsa - Snow Queen #9-999')!;
      final r = await source.resolve([e]);
      expect(r.resolved, isEmpty);
      expect(r.notFound.single.name, 'Elsa - Snow Queen');
      expect(r.notFound.single.setCode, '9');
      expect(r.notFound.single.number, '999');
    });

    test('names are compared on letters and digits', () async {
      expect(code(await one('4 Elsa, Snow Queen')), '9-53');
      expect(code(await one('4 Elsa – Snow Queen')), '9-53');
      expect(code(await one('3 let it go')), '11-163');
      expect(
        code(await one('1 Tweedle Dee & Tweedle Dum - Strange Storytellers')),
        '7-103',
      );
    });

    test('without a normal printing: the most recent one', () async {
      // Vaiana n'existe qu'en promo ; Anna qu'en Quête.
      expect(code(await one('1 Vaiana - Adventurer of Land and Sea')), 'p2-26');
      expect(code(await one('1 Anna - Ensnared Sister')), 'q1-1');
    });

    test('a doubled key is the first card of the file', () async {
      final card = (await one('1 X #P2-26'))!;
      expect(card.name, 'Moana - Adventurer of Land and Sea');
    });

    test('a French name with no English match: the same card', () async {
      final card = (await one('4 Elsa - Reine des Neiges'))!;
      expect(code(card), '9-53');
      expect(card.name, 'Elsa - Snow Queen');
      expect(card.lang, 'en');
      expect(gateway.calls, [CardLanguage.en, CardLanguage.fr]);
    });

    test('the other languages are loaded only when English fails', () async {
      await one('4 Elsa - Snow Queen');
      expect(gateway.calls, [CardLanguage.en]);
    });

    test('unknown everywhere: not found, after fr, de and it', () async {
      final e = parser.parseLine('4 Carte Inconnue')!;
      final r = await source.resolve([e]);
      expect(r.notFound.single.name, 'Carte Inconnue');
      expect(gateway.calls, [
        CardLanguage.en,
        CardLanguage.fr,
        CardLanguage.de,
        CardLanguage.it,
      ]);
    });

    test('a failing gateway: the SourceError goes up as is', () async {
      const error = SourceNetworkError(attempts: 3, timeoutSeconds: 60);
      final failing = LorcanaSource(
        gateway: CountingLorcana(fixtureLorcanaJson(), error: error),
      );
      await expectLater(
        failing.resolve([parser.parseLine('4 Elsa - Snow Queen')!]),
        throwsA(error),
      );
      await expectLater(failing.printings(elsa), throwsA(error));
    });
  });

  group('FT-116 AC-4 other artworks', () {
    test('all the printings of the card, shown most recent first', () async {
      final printings = await source.printings(elsa);
      // Le port rend la plus ancienne d'abord ; le catalogue les inverse.
      final shown = PrintingCatalog.build(
        printings,
        current: const CardKey('9-53'),
      );
      expect(
        [for (final v in shown) '${v.set}-${v.number}'],
        ['9-53', '9-210', '1-41', 'p1-3'],
      );
      expect(shown.first.isCurrent, isTrue);
      expect(printings.every((p) => p.name == 'Elsa - Snow Queen'), isTrue);
      expect(printings.every((p) => p.printable), isTrue);
    });

    test('never another card of the same character', () async {
      final spirit = await source.printings('elsaspiritofwinter');
      expect(spirit.map(printingCode).toSet(), {'9-43', '1-42', '1-207'});
    });

    test(
      'same date: normal printings first, then the smallest number',
      () async {
        final shown = PrintingCatalog.build(
          await source.printings('tinkerbellgiantfairy'),
          current: const CardKey('9-188'),
        );
        expect(
          [for (final v in shown) '${v.set}-${v.number}'],
          ['9-188', 'cc1-6', 'p3-11', '1-193', '1-216'],
        );
        final puppies = PrintingCatalog.build(
          await source.printings('dalmatianpuppytailwagger'),
          current: const CardKey('8-38'),
        );
        expect(
          [for (final v in puppies) '${v.set}-${v.number}'],
          ['8-38', '3-4a', '3-4b', '3-4c', '3-4d', '3-4e'],
        );
      },
    );

    test('frame labels: Enchantée, Épique, Iconique, Promo', () async {
      Future<Map<String, String?>> labels(String identity) async => {
        for (final p in await source.printings(identity))
          printingCode(p): frameLabel(p),
      };
      expect(await labels(elsa), {
        '9-53': null,
        '9-210': 'Épique',
        '1-41': null,
        'p1-3': 'Promo',
      });
      expect((await labels('elsaspiritofwinter'))['1-207'], 'Enchantée');
      expect((await labels('meridaformidablearcher'))['12-242'], 'Iconique');
      // Une carte de Quête n'a pas d'étiquette.
      expect((await labels('annaensnaredsister'))['q1-1'], isNull);
      final epic = (await source.printings(elsa))
          .firstWhere((p) => p.number == '210');
      expect(epic.frameEffects, ['epic']);
      expect(epic.promo, isFalse);
      expect(epic.details.frameEffects, ['epic']);
    });

    test('Magic labels are unchanged', () {
      expect(
        frameLabelOf(
          frameEffects: const [],
          borderColor: 'black',
          promo: false,
        ),
        isNull,
      );
      expect(
        frameLabelOf(
          frameEffects: const ['extendedart'],
          borderColor: 'black',
          promo: true,
        ),
        'Bordure étendue',
      );
      expect(
        frameLabelOf(
          frameEffects: const [],
          borderColor: 'borderless',
          promo: true,
        ),
        'Sans bordure',
      );
    });

    test('an unknown identity has no printing', () async {
      expect(await source.printings('inconnue'), isEmpty);
    });
  });

  group('FT-116 AC-7 languages', () {
    Future<(List<DeckEntry>, Map<CardKey, ResolvedCard>)> resolved(
      String text,
    ) async {
      final entries = parser.parse(text).entries;
      return (entries, (await source.resolve(entries)).resolved);
    }

    test(
      'a French card: same group and number, French image and name',
      () async {
        final (entries, cards) = await resolved('4 Elsa - Snow Queen');
        final b = await source.localize(
          entries,
          cards,
          preferred: CardLanguage.fr,
        );
        expect(b.fallbacks, isEmpty);
        final e = b.entries.single;
        expect(e.resolvedLang, CardLanguage.fr);
        final card = b.resolved[e.key]!;
        expect(card.key, CardKey('${entries.single.key.value}~fr'));
        expect((card.set, card.number, card.lang), ('9', '53', 'fr'));
        expect(card.name, 'Elsa - Snow Queen');
        expect(card.printedName, 'Elsa - Reine des Neiges');
        expect(card.identity, elsa);
        expect(
          card.faces.single.imageUrl.path,
          startsWith('/images/fr/set9/53_'),
        );
      },
    );

    test('German and Italian too', () async {
      final (entries, cards) = await resolved(
        '4 Elsa - Snow Queen [de]\n1 Elsa - Snow Queen #1-41 [it]',
      );
      final b = await source.localize(
        entries,
        cards,
        preferred: CardLanguage.en,
      );
      expect(b.fallbacks, isEmpty);
      expect(
        [
          for (final e in b.entries)
            b.resolved[e.key]!.faces.single.imageUrl.path,
        ],
        [startsWith('/images/de/set9/53_'), startsWith('/images/it/set1/41_')],
      );
    });

    test('a promo that is not translated stays English, reported', () async {
      final (entries, cards) = await resolved('1 Elsa - Snow Queen #P1-3');
      final b = await source.localize(
        entries,
        cards,
        preferred: CardLanguage.fr,
      );
      expect(b.entries.single.resolvedLang, isNull);
      expect(b.fallbacks.single.name, 'Elsa - Snow Queen');
      expect(b.fallbacks.single.code, 'P1 3');
      expect(b.fallbacks.single.language, CardLanguage.fr);
    });

    test('same fallback on dreamborn, whose entry says « en »', () async {
      final dreamborn = LorcanaSource(gateway: fixtureDreamborn());
      final entries = parser
          .parse('1 Elsa - Snow Queen #P1-3\n4 Elsa - Snow Queen')
          .entries;
      final cards = (await dreamborn.resolve(entries)).resolved;
      final b = await dreamborn.localize(
        entries,
        cards,
        preferred: CardLanguage.fr,
      );
      expect(b.fallbacks.single.code, 'P1 3');
      final french = b.resolved[b.entries.last.key]!;
      expect(french.printedName, 'Elsa - Reine des Neiges');
      expect(
        french.faces.single.imageUrl,
        Uri.parse('https://cdn.dreamborn.ink/images/fr/cards/009-053'),
      );
    });

    test('the whole deck in French: no fallback, one more index', () async {
      final (entries, cards) = await resolved(sonicBoomDeck());
      final progress = <(int, int)>[];
      final b = await source.localize(
        entries,
        cards,
        preferred: CardLanguage.fr,
        onProgress: (done, total) => progress.add((done, total)),
      );
      expect(b.fallbacks, isEmpty);
      expect(b.entries.every((e) => e.resolvedLang == CardLanguage.fr), isTrue);
      expect(gateway.calls, [CardLanguage.en, CardLanguage.fr]);
      expect(progress, [(0, 1), (1, 1)]);
      // Déjà connu : plus de progression.
      progress.clear();
      await source.localize(entries, cards, preferred: CardLanguage.fr);
      expect(progress, isEmpty);
    });

    test('English everywhere: no other index is read', () async {
      final (entries, cards) = await resolved('4 Elsa - Snow Queen');
      final b = await source.localize(
        entries,
        cards,
        preferred: CardLanguage.en,
      );
      expect(b.entries, entries);
      expect(gateway.calls, [CardLanguage.en]);
    });

    test('printLanguages: the four languages of 9 n° 53', () async {
      final languages = await source.printLanguages('9', '53');
      expect(languages.map((p) => p.lang), ['en', 'fr', 'de', 'it']);
      expect(languages.every((p) => p.name == 'Elsa - Snow Queen'), isTrue);
      expect(languages.first.printedName, isNull);
      expect(languages[1].printedName, 'Elsa - Reine des Neiges');
      expect(languages.every((p) => p.set == '9' && p.number == '53'), isTrue);
      // La promo n'existe qu'en anglais.
      expect((await source.printLanguages('p1', '3')).map((p) => p.lang), [
        'en',
      ]);
      expect(await source.printLanguages('9', '999'), isEmpty);
    });

    test('printingsIn: the French printings, most recent first', () async {
      final french = await source.printingsIn(elsa, CardLanguage.fr);
      expect(french.map(printingCode), ['9-53', '9-210', '1-41']);
      expect(french.every((p) => p.lang == 'fr'), isTrue);
      expect(french.first.printedName, 'Elsa - Reine des Neiges');
      expect(french.first.name, 'Elsa - Snow Queen');
    });
  });
}
