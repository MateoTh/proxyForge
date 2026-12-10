import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/domain/print_languages.dart';
import 'package:proxyforge/features/forge/domain/printing_catalog.dart';

import '../../../support/fixtures.dart';

import 'package:proxyforge/features/forge/data/magic/scryfall_printing.dart';

List<Printing> fixture(String name) => [
  for (final c in scryfallFixture(name)['data'] as List)
    ScryfallPrinting.fromJson((c as Map).cast<String, Object?>())!,
];

Printing printing(String set, String number, String lang, {bool low = false}) =>
    Printing(
      set: set,
      setName: set.toUpperCase(),
      number: number,
      lang: lang,
      name: 'Swords to Plowshares',
      printedName: lang == 'en' ? null : 'Retour au pays',
      artist: 'A',
      frameEffects: const [],
      releasedAt: DateTime(2024),
      paper: true,
      digital: false,
      thumbnailUrl: Uri.parse('https://c/$set-$number-$lang.jpg'),
      layout: 'normal',
      lowRes: low,
    );

void main() {
  group('FT-080 AC-2 — langues d\'une impression', () {
    test('English first, then the CardLanguage order, low res kept', () {
      final langs = printLanguagesOf(fixture('languages_moc_211'));
      expect(langs.map((l) => l.language), [
        CardLanguage.en,
        CardLanguage.fr,
        CardLanguage.de,
        CardLanguage.it,
        CardLanguage.es,
        CardLanguage.pt,
        CardLanguage.ja,
        CardLanguage.zhs,
      ]);
      expect(langs.first.lowRes, isFalse);
      expect(langs.skip(1).every((l) => l.lowRes), isTrue);
    });

    test('Unknown languages are dropped, a language counts once', () {
      final langs = printLanguagesOf([
        printing('moc', '211', 'ph'),
        printing('moc', '211', 'fr', low: true),
        printing('moc', '211', 'fr'),
        printing('moc', '211', 'en'),
      ]);
      expect(langs, const [
        PrintLanguage(CardLanguage.en, lowRes: false),
        PrintLanguage(CardLanguage.fr, lowRes: true),
      ]);
    });

    test('A print in English only', () {
      final langs = printLanguagesOf(
        fixture('languages_pmid_122p').where((p) => p.number == '122p'),
      );
      expect(langs.single.language, CardLanguage.en);
    });
  });

  group('FT-080 AC-3 — le catalogue reçoit les impressions localisées', () {
    test('Localized prints join their variant, never add one', () {
      final english = [
        printing('frc', '37', 'en'),
        printing('sld', '2167', 'en'),
        printing('moc', '211', 'en'),
      ];
      final variants = PrintingCatalog.build(
        english,
        current: const CardKey('moc-211'),
        localized: [
          printing('frc', '37', 'fr'),
          printing('moc', '211', 'fr', low: true),
          printing('trc', '429', 'fr'),
        ],
      );
      expect(variants.map((v) => v.key.value), [
        'moc-211',
        'sld-2167',
        'frc-37',
      ]);
      final byKey = {for (final v in variants) v.key.value: v};
      expect(byKey['frc-37']!.languages.keys, ['en', 'fr']);
      expect(byKey['sld-2167']!.languages.keys, ['en']);
      expect(byKey['moc-211']!.languages['fr']!.lowRes, isTrue);
      expect(byKey['moc-211']!.primary.lang, 'en');
      expect(byKey['moc-211']!.isCurrent, isTrue);
    });

    test('shown(lang) is the print in that language, else English', () {
      final v = PrintingCatalog.build(
        [printing('frc', '37', 'en'), printing('sld', '2167', 'en')],
        current: const CardKey('frc-37'),
        localized: [printing('frc', '37', 'fr')],
      );
      final byKey = {for (final x in v) x.key.value: x};
      expect(byKey['frc-37']!.shown('fr').lang, 'fr');
      expect(byKey['sld-2167']!.shown('fr').lang, 'en');
      expect(byKey['frc-37']!.shown(null).lang, 'en');
    });
  });
}
