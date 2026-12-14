import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/domain/printing_strip.dart';

/// FT-084 AC-2 : langue montrée, partagée par la bande
/// (`printings_panel.dart`) et la vue en mode impressions (← →).

Printing _p(String set, String number, {String lang = 'en'}) => Printing(
  set: set,
  setName: set.toUpperCase(),
  number: number,
  lang: lang,
  name: 'Swords to Plowshares',
  printedName: null,
  artist: null,
  frameEffects: const [],
  releasedAt: DateTime(2024),
  paper: true,
  digital: false,
  thumbnailUrl: Uri.parse('https://c/$set-$number-$lang.jpg'),
  layout: 'normal',
);

ArtworkVariant _v(String set, String number, {bool current = false}) =>
    ArtworkVariant(
      set: set,
      number: number,
      languages: {'en': _p(set, number)},
      isCurrent: current,
    );

final _who = _v('who', '212', current: true);

void main() {
  // FT-125 : `PrintingStrip.order` et `stops` retirés (plus d'usage).

  group('FT-084 AC-2 — PrintingStrip.shownLanguage', () {
    test('the current variant is shown in the card language', () {
      expect(
        PrintingStrip.shownLanguage(
          current: true,
          cardLanguage: 'fr',
          inLanguage: false,
          language: CardLanguage.fr,
        ),
        'fr',
      );
    });

    test('another variant that exists in the group language uses it', () {
      expect(
        PrintingStrip.shownLanguage(
          current: false,
          cardLanguage: 'fr',
          inLanguage: true,
          language: CardLanguage.fr,
        ),
        'fr',
      );
    });

    test('otherwise null: the primary (English) printing', () {
      expect(
        PrintingStrip.shownLanguage(
          current: false,
          cardLanguage: 'fr',
          inLanguage: false,
          language: CardLanguage.fr,
        ),
        isNull,
      );
      expect(
        PrintingStrip.shownLanguage(
          current: false,
          cardLanguage: 'en',
          inLanguage: null,
          language: null,
        ),
        isNull,
      );
    });
  });

  test('FT-084 AC-2 — CardKey of a variant is set-number', () {
    expect(_who.key, const CardKey('who-212'));
  });
}
