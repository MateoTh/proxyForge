import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/pokemon/tcgdex_card_mapper.dart';
import 'package:proxyforge/features/forge/data/pokemon/tcgdex_source.dart';
import 'package:proxyforge/features/forge/domain/language_binding.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/models/source_error.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';

import '../../../../support/tcgdex_fixtures.dart';

/// FT-112 AC-2 à AC-4 : la source TCGdex, rejouée sur fixtures.
void main() {
  const charizard = 'Charizard ex|330|Burning Darkness|Infernal Reign';
  const obf = DeckEntry(
    qty: 2,
    name: 'Charizard ex',
    setCode: 'obf',
    number: '125',
  );

  group('FT-112 AC-3 identity', () {
    test('a Pokémon: name, HP, attacks and abilities', () {
      expect(pokemonIdentity(tcgdexCard('en_sv03-125')), charizard);
    });

    test('same name, other attacks: another card', () {
      expect(
        pokemonIdentity(tcgdexCard('en_sv03.5-6')),
        isNot(pokemonIdentity(tcgdexCard('en_sv03-125'))),
      );
    });

    test('a basic energy: its name without « Basic »', () {
      expect(pokemonIdentity(tcgdexCard('en_mee-9')), 'Grass Energy');
    });
  });

  group('FT-112 AC-2 resolution', () {
    late FixtureTcgdex gateway;
    late TcgdexSource source;

    setUp(() {
      gateway = FixtureTcgdex();
      source = TcgdexSource(gateway: gateway);
    });

    test('code and number: the official code becomes the TCGdex set', () async {
      final r = await source.resolve([obf]);
      final card = r.resolved[const CardKey('obf-125')]!;
      expect(r.notFound, isEmpty);
      expect(card.name, 'Charizard ex');
      expect(card.set, 'obf');
      expect(card.number, '125');
      expect(card.identity, charizard);
      expect(card.lang, 'en');
      expect(
        card.faces.single.imageUrl,
        Uri.parse('https://assets.tcgdex.net/en/sv/sv03/125/high.png'),
      );
      expect(
        card.thumbnailUrl,
        Uri.parse('https://assets.tcgdex.net/en/sv/sv03/125/low.png'),
      );
      expect(card.illustration, isNull);
      expect(card.details.artist, '5ban Graphics');
      expect(card.details.setName, 'Obsidian Flames');
      expect(card.details.releaseYear, 2023);
    });

    test('leading zeros of TCGdex numbers are dropped', () async {
      final r = await source.resolve([
        const DeckEntry(
          qty: 1,
          name: 'Charizard ex',
          setCode: 'paf',
          number: '54',
        ),
      ]);
      expect(r.resolved.values.single.number, '54');
      expect(r.resolved.values.single.set, 'paf');
    });

    test('a code is looked up once per session', () async {
      await source.resolve([obf]);
      await source.resolve([
        const DeckEntry(qty: 1, name: 'x', setCode: 'obf', number: '125'),
      ]);
      expect(gateway.requests.where((r) => r == 'sets_OBF'), hasLength(1));
    });

    test(
      'a name alone: the most recent paper printing with an image',
      () async {
        final r = await source.resolve([
          const DeckEntry(qty: 1, name: 'charizard ex'),
        ]);
        final card = r.resolved[const CardKey('name-charizard ex')]!;
        // Paldean Fates (2024) is newer than 151, OBF and the SVP promos ;
        // Pocket (A1, A2b) is not paper.
        expect((card.set, card.number), ('paf', '54'));
        expect(card.identity, charizard);
      },
    );

    test('a card without image takes the newest printing of the same card '
        'that has one (basic energies)', () async {
      final r = await source.resolve([
        const DeckEntry(
          qty: 6,
          name: 'Grass Energy',
          setCode: 'mee',
          number: '9',
        ),
      ]);
      final card = r.resolved[const CardKey('mee-9')]!;
      expect((card.set, card.number), ('pal', '278'));
      expect(card.faces.single.imageUrl.toString(), contains('/sv02/278/'));
    });

    test(
      'a code with two TCGdex sets: the first that has the number',
      () async {
        final source = TcgdexSource(
          gateway: FixtureTcgdex(
            overrides: {'en_30th-c-5': tcgdexCard('en_sv03-125')},
          ),
        );
        final r = await source.resolve([
          const DeckEntry(qty: 1, name: 'x', setCode: '30c', number: '5'),
        ]);
        expect(r.resolved.values.single.set, '30c');
        expect(
          r.resolved.values.single.details.setName,
          '30th Classic Collection',
        );
      },
    );

    test('unknown code, unknown name: not found', () async {
      final r = await source.resolve([
        const DeckEntry(qty: 1, name: 'Pikachu', setCode: 'zzz', number: '1'),
        const DeckEntry(qty: 1, name: 'Nothing at all'),
      ]);
      expect(r.resolved, isEmpty);
      expect(r.notFound, const [
        NotFoundCard(name: 'Pikachu', setCode: 'zzz', number: '1'),
        NotFoundCard(name: 'Nothing at all'),
      ]);
    });

    test('a network error reaches the pipeline as is', () {
      final source = TcgdexSource(
        gateway: FixtureTcgdex(
          error: const SourceNetworkError(attempts: 3, timeoutSeconds: 30),
        ),
      );
      expect(source.resolve([obf]), throwsA(isA<SourceNetworkError>()));
    });

    test('progress: one step per unique card', () async {
      final calls = <(int, int, int)>[];
      await source.resolve([
        obf,
        obf,
        const DeckEntry(qty: 1, name: 'Nothing at all'),
      ], onProgress: (u, i, n) => calls.add((u, i, n)));
      expect(calls, [(2, 1, 2), (2, 2, 2)]);
    });
  });

  group('FT-112 AC-3 other artworks', () {
    test('same card only: no homonym, no Pocket, no imageless', () async {
      final source = TcgdexSource(gateway: FixtureTcgdex());
      final printings = await source.printings(charizard, multilingual: false);
      final keys = printings.map((p) => p.key.value).toList();
      expect(keys, containsAll(['obf-125', 'paf-54', 'svp-56', 'svp-74']));
      expect(keys, isNot(contains('mew-6')));
      expect(keys.where((k) => k.startsWith('a')), isEmpty);
      expect(printings.every((p) => p.printable), isTrue);
      expect(printings.every((p) => p.lang == 'en'), isTrue);
      // Oldest first, as Scryfall's `order=released` (the catalog reverses).
      final dates = printings.map((p) => p.releasedAt).toList();
      expect(dates, [...dates]..sort());
    });

    test('one GraphQL request per card name', () async {
      final gateway = FixtureTcgdex();
      final source = TcgdexSource(gateway: gateway);
      await source.printings(charizard);
      await source.printings(charizard);
      expect(
        gateway.requests.where((r) => r.startsWith('graphql_')),
        hasLength(1),
      );
    });
  });

  group('FT-112 AC-4 languages', () {
    late TcgdexSource source;
    late ResolveResult english;

    Future<void> prepare({Map<String, Object?> overrides = const {}}) async {
      source = TcgdexSource(gateway: FixtureTcgdex(overrides: overrides));
      english = await source.resolve([obf]);
    }

    test('the six TCGdex languages of a printing', () async {
      await prepare();
      final printings = await source.printLanguages('obf', '125');
      expect(printings.map((p) => p.lang), [
        'en',
        'fr',
        'de',
        'it',
        'es',
        'pt',
      ]);
      expect(printings[1].printedName, 'Dracaufeu-ex');
      expect(printings.every((p) => p.key == const CardKey('obf-125')), isTrue);
    });

    test('the printings of a card in one language', () async {
      await prepare();
      final fr = await source.printingsIn(charizard, CardLanguage.fr);
      expect(fr.map((p) => (p.key.value, p.lang)), [('obf-125', 'fr')]);
    });

    test('a French line reads the same printing in French', () async {
      await prepare();
      final binding = await source.localize(
        [obf],
        english.resolved,
        preferred: CardLanguage.fr,
      );
      expect(binding.fallbacks, isEmpty);
      final card = binding.resolved[const CardKey('obf-125~fr')]!;
      expect(card.name, 'Charizard ex');
      expect(card.printedName, 'Dracaufeu-ex');
      expect(card.lang, 'fr');
      expect(card.identity, charizard);
      expect(
        card.faces.single.imageUrl,
        Uri.parse('https://assets.tcgdex.net/fr/sv/sv03/125/high.png'),
      );
    });

    test('no French image: English, and the fallback is reported', () async {
      final fr = tcgdexCard('fr_sv03-125')..remove('image');
      await prepare(overrides: {'fr_sv03-125': fr});
      final binding = await source.localize(
        [obf],
        english.resolved,
        preferred: CardLanguage.fr,
      );
      expect(binding.entries.single.key, const CardKey('obf-125'));
      expect(binding.fallbacks, const [
        LanguageFallback(
          name: 'Charizard ex',
          code: 'OBF 125',
          language: CardLanguage.fr,
          printKey: CardKey('obf-125'),
        ),
      ]);
    });

    test('progress counts only the requests to make', () async {
      await prepare();
      final calls = <(int, int)>[];
      await source.localize(
        [obf],
        english.resolved,
        preferred: CardLanguage.de,
        onProgress: (d, t) => calls.add((d, t)),
      );
      expect(calls, [(0, 1), (1, 1)]);
      calls.clear();
      await source.localize(
        [obf],
        english.resolved,
        preferred: CardLanguage.de,
        onProgress: (d, t) => calls.add((d, t)),
      );
      expect(calls, isEmpty);
    });
  });
}
