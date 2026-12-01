import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/ports/scan_source.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';

import '../../../../support/forge_fakes.dart';
import 'forge_cubit_card_language_test.dart'
    show kambal, kambalLine, localized, plains, printing, slaughter;

/// FT-082 AC-8 : l'Aperçu retire « basse déf. » des impressions × langues
/// que Gatherer imprimera nettes, sans attendre Gatherer pour s'afficher.

final gatherer = Scan(
  front: Uri.parse('https://gatherer-static.wizards.com/Cards/medium/A.webp'),
);

void main() {
  late ForgeHarness h;

  setUp(() {
    h = ForgeHarness();
    h.localized.cards['otj/211/fr'] = localized(
      'otj',
      '211',
      'Kambal, Profiteering Mayor',
      'Kambal, maire profiteur',
      'OK',
    );
    when(
      () => h.printings.printings('OK', multilingual: false),
    ).thenAnswer((_) async => [printing('big', '1'), printing('otj', '211')]);
    when(() => h.printings.printLanguages('otj', '211')).thenAnswer(
      (_) async => [
        printing('otj', '211'),
        printing('otj', '211', lang: 'fr', low: true),
        printing('otj', '211', lang: 'de', low: true),
      ],
    );
    when(() => h.printings.printingsIn('OK', CardLanguage.fr)).thenAnswer(
      (_) async => [
        printing('otj', '211', lang: 'fr', low: true),
        printing('big', '1', lang: 'fr', low: true),
      ],
    );
  });

  Future<void> settle() async {
    for (var i = 0; i < 30; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  Future<ForgeCubit> opened({CardLanguage preferred = CardLanguage.fr}) async {
    final c = h.build();
    await c.start();
    if (preferred != CardLanguage.en) await c.setPreferredLanguage(preferred);
    c.pasteText(kambalLine);
    when(() => h.resolver.resolve(any(), onProgress: any(named: 'onProgress')))
        .thenAnswer(
          (_) async => ResolveResult(
            resolved: {
              for (final x in [kambal, slaughter, plains]) x.key: x,
            },
            notFound: const [],
          ),
        );
    await c.openPreview();
    return c;
  }

  PreviewCard kambalTile(ForgeCubit c) => c.state.preview!.cards.firstWhere(
    (x) => x.name == 'Kambal, Profiteering Mayor',
  );

  group('FT-082 AC-8 card tiles', () {
    test('a French card Gatherer has loses « basse déf. »', () async {
      h.scans.scans['otj/211/fr'] = gatherer;
      final c = await opened();
      await settle();
      expect(h.scans.requests, contains('otj/211/fr'));
      expect(kambalTile(c).lowRes, isFalse);
      await c.close();
    });

    test('no Gatherer image: the marker stays', () async {
      final c = await opened();
      await settle();
      expect(h.scans.requests, contains('otj/211/fr'));
      expect(kambalTile(c).lowRes, isTrue);
      await c.close();
    });

    test('a Gatherer error: the marker stays', () async {
      h.scans.scans['otj/211/fr'] = gatherer;
      h.scans.fail.add('otj/211/fr');
      final c = await opened();
      await settle();
      expect(kambalTile(c).lowRes, isTrue);
      await c.close();
    });

    test('the Aperçu does not wait for Gatherer', () async {
      h.scans.scans['otj/211/fr'] = gatherer;
      final gate = h.scans.gate = Completer<void>();
      final c = await opened();
      await settle();
      expect(kambalTile(c).key, const CardKey('otj-211~fr'));
      expect(kambalTile(c).lowRes, isTrue);
      gate.complete();
      await settle();
      expect(kambalTile(c).lowRes, isFalse);
      await c.close();
    });

    test('English cards: Gatherer is never asked', () async {
      final c = await opened(preferred: CardLanguage.en);
      await settle();
      expect(h.scans.requests, isEmpty);
      await c.close();
    });

    test('a rebuild keeps the card sharp without asking again', () async {
      h.scans.scans['otj/211/fr'] = gatherer;
      final c = await opened();
      await settle();
      await c.setPreferredLanguage(CardLanguage.de);
      await settle();
      await c.setPreferredLanguage(CardLanguage.fr);
      expect(kambalTile(c).lowRes, isFalse);
      await settle();
      expect(h.scans.requests.where((r) => r == 'otj/211/fr'), hasLength(1));
      await c.close();
    });
  });

  group('FT-082 AC-8 opened card', () {
    test('language menu: only the languages Gatherer has lose it', () async {
      h.scans.scans['otj/211/fr'] = gatherer;
      final c = await opened();
      await settle();
      await c.openCard(const CardKey('otj-211~fr'));
      await settle();
      expect(h.scans.requests, contains('otj/211/de'));
      expect(
        {
          for (final l in c.state.preview!.openPrintLanguages!)
            l.language: l.lowRes,
        },
        {CardLanguage.en: false, CardLanguage.fr: false, CardLanguage.de: true},
      );
      await c.close();
    });

    test('band: printings in the language Gatherer has lose it', () async {
      h.scans.scans['otj/211/fr'] = gatherer;
      final c = await opened();
      await settle();
      await c.openCard(const CardKey('otj-211~fr'));
      await settle();
      expect(h.scans.requests, contains('big/1/fr'));
      final shown = {
        for (final v in c.state.preview!.openVariants!)
          v.key.value: v.shown('fr').lowRes,
      };
      expect(shown, {'otj-211': false, 'big-1': true});
      await c.close();
    });
  });
}
