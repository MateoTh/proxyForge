import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/decklist_parser.dart';
import 'package:proxyforge/features/forge/data/magic/face_extractor.dart';
import 'package:proxyforge/features/forge/domain/language_binding.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/data/magic/localized_card_gateway.dart';

import '../../../support/orchestrator_fakes.dart' show FakeLocalized;

import 'package:proxyforge/features/forge/data/magic/scryfall_localizer.dart';

ResolvedCard card(String key, String name, {String lang = 'en'}) =>
    ResolvedCard(
      key: CardKey(key),
      name: name,
      faces: [
        CardFace(
          side: FaceSide.front,
          imageUrl: Uri.parse('https://c/$key.png'),
        ),
      ],
      identity: 'O-$name',
      set: key.split('-').first,
      number: key.split('-')[1].split('~').first,
      lang: lang,
    );

final kambal = card('otj-211', 'Kambal, Profiteering Mayor');
final kambalFr = card('otj-211~fr', 'Kambal, Profiteering Mayor', lang: 'fr');
final bolt = card('2ed-162', 'Lightning Bolt');
final slaughter = card('pmid-122p', 'Slaughter Specialist');

List<DeckEntry> parse(String text) =>
    const DecklistParser().parse(text).entries;

Map<String, Object?> scryfall(String set, String number, String lang) => {
  'object': 'card',
  'name': 'Kambal, Profiteering Mayor',
  'printed_name': 'Kambal, maire profiteur',
  'lang': lang,
  'set': set,
  'collector_number': number,
  'oracle_id': 'O-Kambal, Profiteering Mayor',
  'image_status': 'lowres',
  'layout': 'normal',
  'image_uris': {
    'normal': 'https://c/normal/$set-$number-$lang.jpg',
    'large': 'https://c/large/$set-$number-$lang.jpg',
  },
};

void main() {
  group('FT-079 AC-2 bindLanguages', () {
    test('lines without suffix follow the preferred language', () {
      final b = bindLanguages(
        parse(
          '1 Kambal, Profiteering Mayor (OTJ) 211\n'
          '4 Lightning Bolt (2ED) 162 [en]',
        ),
        {kambal.key: kambal, bolt.key: bolt},
        localized: {(kambal.key, CardLanguage.fr): kambalFr},
        preferred: CardLanguage.fr,
      );
      expect(b.entries.map((e) => e.key.value), ['otj-211~fr', '2ed-162']);
      expect(b.resolved[const CardKey('otj-211~fr')], kambalFr);
      expect(b.resolved[bolt.key], bolt);
      expect(b.fallbacks, isEmpty);
    });

    test('a print missing in the language falls back to English', () {
      final b = bindLanguages(
        parse('1 Slaughter Specialist (PMID) 122p'),
        {slaughter.key: slaughter},
        localized: {(slaughter.key, CardLanguage.fr): null},
        preferred: CardLanguage.fr,
      );
      expect(b.entries.single.key, slaughter.key);
      expect(b.fallbacks, const [
        LanguageFallback(
          name: 'Slaughter Specialist',
          code: 'PMID 122p',
          language: CardLanguage.fr,
          printKey: CardKey('pmid-122p'),
        ),
      ]);
    });

    test('an explicit suffix wins over the preference', () {
      final b = bindLanguages(
        parse('1 Kambal, Profiteering Mayor (OTJ) 211 [fr]'),
        {kambal.key: kambal},
        localized: {(kambal.key, CardLanguage.fr): kambalFr},
        preferred: CardLanguage.en,
      );
      expect(b.entries.single.key, const CardKey('otj-211~fr'));
    });

    test('tokens and unknown cards are left alone', () {
      final b = bindLanguages(
        parse('1 Mystery (XXX) 1\n// Jetons\n1 Treasure (TAFR) 15'),
        {const CardKey('tafr-15'): card('tafr-15', 'Treasure')},
        localized: const {},
        preferred: CardLanguage.fr,
      );
      expect(b.entries.map((e) => e.key.value), ['xxx-1', 'tafr-15']);
      expect(b.fallbacks, isEmpty);
    });

    test('wanted languages are listed once per print and language', () {
      expect(
        wantedLocalizations(
          parse(
            '1 Kambal, Profiteering Mayor (OTJ) 211\n'
            '2 Kambal, Profiteering Mayor (OTJ) 211\n'
            '4 Lightning Bolt (2ED) 162 [de]\n'
            '1 Sol Ring (C21) 263 [en]',
          ),
          {kambal.key: kambal, bolt.key: bolt},
          preferred: CardLanguage.fr,
        ),
        {(kambal.key, CardLanguage.fr), (bolt.key, CardLanguage.de)},
      );
    });
  });

  group('FT-079 AC-2 LanguageLocalizer', () {
    test('one request per print and language, then the binding', () async {
      final gateway = FakeLocalized({
        'otj/211/fr': scryfall('otj', '211', 'fr'),
      });
      final localizer = LanguageLocalizer(
        gateway: gateway,
        faces: const FaceExtractor(),
      );
      final progress = <(int, int)>[];
      final b = await localizer.localize(
        parse(
          '1 Kambal, Profiteering Mayor (OTJ) 211\n'
          '1 Kambal, Profiteering Mayor (OTJ) 211\n'
          '1 Slaughter Specialist (PMID) 122p',
        ),
        {kambal.key: kambal, slaughter.key: slaughter},
        preferred: CardLanguage.fr,
        onProgress: (done, total) => progress.add((done, total)),
      );
      expect(gateway.requests, ['otj/211/fr', 'pmid/122p/fr']);
      expect(progress.last, (2, 2));
      final fr = b.resolved[const CardKey('otj-211~fr')]!;
      expect(fr.name, 'Kambal, Profiteering Mayor');
      expect(fr.printedName, 'Kambal, maire profiteur');
      expect(fr.lang, 'fr');
      expect(fr.lowRes, isTrue);
      expect(fr.thumbnailUrl, Uri.parse('https://c/normal/otj-211-fr.jpg'));
      expect(b.fallbacks.single.code, 'PMID 122p');
    });

    test(
      'Requests run in parallel, results stay bound to their print',
      () async {
        final gateway = _SlowLocalized();
        final localizer = LanguageLocalizer(
          gateway: gateway,
          faces: const FaceExtractor(),
          concurrency: 4,
        );
        final cards = {
          for (var i = 1; i <= 10; i++)
            CardKey('otj-$i'): card('otj-$i', 'Card $i'),
        };
        final b = await localizer.localize(
          parse(
            [for (var i = 1; i <= 10; i++) '1 Card $i (OTJ) $i'].join('\n'),
          ),
          cards,
          preferred: CardLanguage.fr,
        );
        expect(gateway.maxInFlight, 4);
        expect(gateway.requests, hasLength(10));
        expect(b.entries.map((e) => e.key.value), [
          for (var i = 1; i <= 10; i++) 'otj-$i~fr',
        ]);
      },
    );

    group('mémo des localisations (une requête par impression × langue '
        'et par session)', () {
      const deck =
          '1 Kambal, Profiteering Mayor (OTJ) 211\n'
          '1 Slaughter Specialist (PMID) 122p';

      test('A second pass asks nothing again, 404 included, and reports '
          'no progress', () async {
        final gateway = FakeLocalized({
          'otj/211/fr': scryfall('otj', '211', 'fr'),
        });
        final localizer = LanguageLocalizer(
          gateway: gateway,
          faces: const FaceExtractor(),
        );
        final resolved = {kambal.key: kambal, slaughter.key: slaughter};
        await localizer.localize(
          parse(deck),
          resolved,
          preferred: CardLanguage.fr,
        );
        final progress = <(int, int)>[];
        final b = await localizer.localize(
          parse(deck),
          resolved,
          preferred: CardLanguage.fr,
          onProgress: (done, total) => progress.add((done, total)),
        );
        expect(gateway.requests, ['otj/211/fr', 'pmid/122p/fr']);
        expect(progress, isEmpty);
        expect(b.resolved, contains(const CardKey('otj-211~fr')));
        expect(b.fallbacks.single.code, 'PMID 122p');
      });

      test(
        'Only a new print is asked, and the progress counts it alone',
        () async {
          final gateway = FakeLocalized({
            'otj/211/fr': scryfall('otj', '211', 'fr'),
          });
          final localizer = LanguageLocalizer(
            gateway: gateway,
            faces: const FaceExtractor(),
          );
          await localizer.localize(
            parse('1 Kambal, Profiteering Mayor (OTJ) 211'),
            {kambal.key: kambal},
            preferred: CardLanguage.fr,
          );
          final progress = <(int, int)>[];
          await localizer.localize(
            parse(deck),
            {kambal.key: kambal, slaughter.key: slaughter},
            preferred: CardLanguage.fr,
            onProgress: (done, total) => progress.add((done, total)),
          );
          expect(gateway.requests, ['otj/211/fr', 'pmid/122p/fr']);
          expect(progress, [(0, 1), (1, 1)]);
        },
      );

      test(
        'A failed request is not remembered: the next pass asks again',
        () async {
          final gateway = FakeLocalized({
            'otj/211/fr': scryfall('otj', '211', 'fr'),
          })..failOnce.add('otj/211/fr');
          final localizer = LanguageLocalizer(
            gateway: gateway,
            faces: const FaceExtractor(),
          );
          final entries = parse('1 Kambal, Profiteering Mayor (OTJ) 211');
          await expectLater(
            localizer.localize(entries, {
              kambal.key: kambal,
            }, preferred: CardLanguage.fr),
            throwsStateError,
          );
          final b = await localizer.localize(entries, {
            kambal.key: kambal,
          }, preferred: CardLanguage.fr);
          expect(gateway.requests, ['otj/211/fr', 'otj/211/fr']);
          expect(b.resolved, contains(const CardKey('otj-211~fr')));
        },
      );

      test('Two passes at once share the request in flight', () async {
        final gateway = FakeLocalized({
          'otj/211/fr': scryfall('otj', '211', 'fr'),
        });
        final hold = Completer<void>();
        gateway.holds['otj/211/fr'] = hold;
        final localizer = LanguageLocalizer(
          gateway: gateway,
          faces: const FaceExtractor(),
        );
        final entries = parse('1 Kambal, Profiteering Mayor (OTJ) 211');
        final first = localizer.localize(entries, {
          kambal.key: kambal,
        }, preferred: CardLanguage.fr);
        final second = localizer.localize(entries, {
          kambal.key: kambal,
        }, preferred: CardLanguage.fr);
        hold.complete();
        final both = await Future.wait([first, second]);
        expect(gateway.requests, ['otj/211/fr']);
        for (final b in both) {
          expect(b.resolved, contains(const CardKey('otj-211~fr')));
        }
      });
    });

    test('English everywhere: no request at all', () async {
      final gateway = FakeLocalized(const {});
      final b =
          await LanguageLocalizer(
            gateway: gateway,
            faces: const FaceExtractor(),
          ).localize(parse('1 Kambal, Profiteering Mayor (OTJ) 211'), {
            kambal.key: kambal,
          }, preferred: CardLanguage.en);
      expect(gateway.requests, isEmpty);
      expect(b.entries.single.key, kambal.key);
    });
  });
}

/// Répond après quelques tours de boucle et compte les requêtes en vol.
class _SlowLocalized implements LocalizedCardGateway {
  final List<String> requests = [];
  int _inFlight = 0;
  int maxInFlight = 0;

  @override
  Future<Map<String, Object?>?> localized(
    String set,
    String number,
    String lang,
  ) async {
    requests.add('$set/$number/$lang');
    _inFlight++;
    if (_inFlight > maxInFlight) maxInFlight = _inFlight;
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    _inFlight--;
    return {...scryfall(set, number, lang), 'name': 'Card $number'};
  }
}
