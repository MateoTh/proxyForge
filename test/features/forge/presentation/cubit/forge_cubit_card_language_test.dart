import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/decklist_parser.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/models/scryfall_error.dart';
import 'package:proxyforge/features/forge/domain/print_languages.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';

import '../../../../support/forge_fakes.dart';

/// FT-080 : langue par carte (sélecteur du panneau, repères de bande, autre
/// impression dans la langue) et AC-0 (impression courante d'une carte
/// localisée).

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

Map<String, Object?> localized(
  String set,
  String number,
  String name,
  String printed,
  String oracle,
) => {
  'object': 'card',
  'name': name,
  'printed_name': printed,
  'lang': 'fr',
  'set': set,
  'collector_number': number,
  'oracle_id': oracle,
  'image_status': 'lowres',
  'layout': 'normal',
  'image_uris': {
    'normal': 'https://c/normal/$set-$number-fr.jpg',
    'large': 'https://c/large/$set-$number-fr.jpg',
  },
};

Printing printing(
  String set,
  String number, {
  String lang = 'en',
  bool low = false,
}) => Printing(
  set: set,
  setName: set.toUpperCase(),
  number: number,
  lang: lang,
  name: 'Card',
  printedName: null,
  artist: 'A',
  frameEffects: const [],
  releasedAt: DateTime(2024),
  paper: true,
  digital: false,
  thumbnailUrl: Uri.parse('https://c/normal/$set-$number-$lang.jpg'),
  layout: 'normal',
  lowRes: low,
);

final kambal = card('otj-211', 'Kambal, Profiteering Mayor', 'OK');
final slaughter = card('pmid-122p', 'Slaughter Specialist', 'OS');
final plains = card('otj-272', 'Plains', 'OP');

const kambalLine = '1 Kambal, Profiteering Mayor (OTJ) 211';

void main() {
  late ForgeHarness h;

  setUp(() {
    h = ForgeHarness();
    h.localized.cards.addAll({
      'otj/211/fr': localized(
        'otj',
        '211',
        'Kambal, Profiteering Mayor',
        'Kambal, maire profiteur',
        'OK',
      ),
      'otj/272/fr': localized('otj', '272', 'Plains', 'Plaine', 'OP'),
    });
    when(
      () => h.printings.printings('OK', multilingual: false),
    ).thenAnswer((_) async => [printing('big', '1'), printing('otj', '211')]);
    when(() => h.printings.printings('OS', multilingual: false)).thenAnswer(
      (_) async => [printing('mid', '122'), printing('pmid', '122p')],
    );
    when(
      () => h.printings.printings('OP', multilingual: false),
    ).thenAnswer((_) async => [printing('otj', '272'), printing('blb', '262')]);
    when(() => h.printings.printLanguages('otj', '211')).thenAnswer(
      (_) async => [
        printing('otj', '211'),
        printing('otj', '211', lang: 'fr', low: true),
      ],
    );
    when(
      () => h.printings.printingsIn('OK', CardLanguage.fr),
    ).thenAnswer((_) async => [printing('otj', '211', lang: 'fr', low: true)]);
    when(() => h.printings.printingsIn('OS', CardLanguage.fr))
        .thenAnswer((_) async => [printing('mid', '122', lang: 'fr')]);
  });

  Future<void> settle() async {
    for (var i = 0; i < 30; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  Future<ForgeCubit> opened({
    String text = '$kambalLine\n1 Slaughter Specialist (PMID) 122p',
    CardLanguage preferred = CardLanguage.fr,
  }) async {
    final c = h.build();
    await c.start();
    if (preferred != CardLanguage.en) await c.setPreferredLanguage(preferred);
    c.pasteText(text);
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

  PreviewCard tile(ForgeCubit c, String name) =>
      c.state.preview!.cards.firstWhere((x) => x.name == name);

  group('FT-080 AC-0 — impression courante d\'une carte localisée', () {
    test('A French card has its print selected in the band', () async {
      final c = await opened();
      await c.openCard(const CardKey('otj-211~fr'));
      await settle();
      final current = c.state.preview!.openVariants!.where((v) => v.isCurrent);
      expect(current.single.key, const CardKey('otj-211'));
      await c.close();
    });

    test('Clicking its own print changes nothing', () async {
      final c = await opened();
      await c.openCard(const CardKey('otj-211~fr'));
      await settle();
      final before = h.localized.requests.length;
      final text = c.state.input.text;
      c.selectVariant(
        c.state.preview!.openVariants!.singleWhere((v) => v.isCurrent),
      );
      await settle();
      expect(h.localized.requests, hasLength(before));
      expect(c.state.input.text, text);
      expect(
        tile(c, 'Kambal, Profiteering Mayor').key,
        const CardKey('otj-211~fr'),
      );
      await c.close();
    });
  });

  group('FT-080 — choisir un artwork d\'une carte en français tient', () {
    test('A line without set: the new print stays after the rebuild', () async {
      const line = '1 Kambal, Profiteering Mayor';
      final nameKey = const DecklistParser().parse(line).entries.single.key;
      final big = card('big-1', 'Kambal, Profiteering Mayor', 'OK');
      final c = h.build();
      await c.start();
      await c.setPreferredLanguage(CardLanguage.fr);
      c.pasteText(line);
      when(
        () => h.resolver.resolve(any(), onProgress: any(named: 'onProgress')),
      ).thenAnswer(
        (_) async => ResolveResult(
          resolved: {nameKey: kambal, big.key: big},
          notFound: const [],
        ),
      );
      await c.openPreview();
      await settle();
      final opened = tile(c, 'Kambal, Profiteering Mayor');
      expect(opened.key, const CardKey('otj-211~fr'));
      await c.openCard(opened.key);
      await settle();
      c.selectVariant(
        c.state.preview!.openVariants!.singleWhere((v) => v.set == 'big'),
      );
      await settle();
      expect(c.state.input.text, '1 Kambal, Profiteering Mayor (BIG) 1');
      expect(
        tile(c, 'Kambal, Profiteering Mayor').printKey,
        const CardKey('big-1'),
      );
      await c.close();
    });
  });

  group('FT-080 AC-3 — repères de langue dans la bande', () {
    test('Under French, the band knows which prints exist in French', () async {
      final c = await opened();
      await c.openCard(const CardKey('otj-211~fr'));
      await settle();
      final p = c.state.preview!;
      final byKey = {for (final v in p.openVariants!) v.key.value: v};
      expect(p.openLanguage, CardLanguage.fr);
      expect(p.inLanguage(byKey['otj-211']!), isTrue);
      expect(p.inLanguage(byKey['big-1']!), isFalse);
      expect(byKey['otj-211']!.shown('fr').lowRes, isTrue);
      await c.close();
    });

    test('One search per card and language for the session', () async {
      final c = await opened();
      await c.openCard(const CardKey('otj-211~fr'));
      await settle();
      c.closeCard();
      await c.openCard(const CardKey('otj-211~fr'));
      await settle();
      verify(() => h.printings.printingsIn('OK', CardLanguage.fr)).called(1);
      await c.close();
    });

    test('Under English, no search and no marker', () async {
      final c = await opened(preferred: CardLanguage.en);
      await c.openCard(const CardKey('otj-211'));
      await settle();
      final p = c.state.preview!;
      verifyNever(() => h.printings.printingsIn(any(), any()));
      expect(p.openLanguage, CardLanguage.en);
      expect(p.inLanguage(p.openVariants!.first), isNull);
      await c.close();
    });

    test('A failed search leaves the band without markers', () async {
      when(
        () => h.printings.printingsIn('OK', CardLanguage.fr),
      ).thenThrow(const ScryfallNetworkError(attempts: 3, timeoutSeconds: 10));
      final c = await opened();
      await c.openCard(const CardKey('otj-211~fr'));
      await settle();
      final p = c.state.preview!;
      expect(p.inLanguage(p.openVariants!.first), isNull);
      expect(p.printings, PrintingsLoad.ready);
      await c.close();
    });
  });

  group('FT-080 AC-4 — sélecteur « Langue »', () {
    test('Opening a card loads the languages of its print', () async {
      final c = await opened();
      await c.openCard(const CardKey('otj-211~fr'));
      await settle();
      expect(c.state.preview!.openPrintLanguages, const [
        PrintLanguage(CardLanguage.en, lowRes: false),
        PrintLanguage(CardLanguage.fr, lowRes: true),
      ]);
      expect(c.state.preview!.openLanguageChosen, isFalse);
      c.closeCard();
      await c.openCard(const CardKey('otj-211~fr'));
      await settle();
      verify(() => h.printings.printLanguages('otj', '211')).called(1);
      await c.close();
    });

    test('A failure can be retried', () async {
      var fail = true;
      when(() => h.printings.printLanguages('otj', '211'))
          .thenAnswer((_) async {
            if (fail) {
              throw const ScryfallNetworkError(attempts: 3, timeoutSeconds: 10);
            }
            return [printing('otj', '211')];
          });
      final c = await opened();
      await c.openCard(const CardKey('otj-211~fr'));
      await settle();
      expect(c.state.preview!.openLanguagesFailed, isTrue);
      expect(c.state.preview!.openPrintLanguages, isNull);
      fail = false;
      await c.retryLanguages();
      await settle();
      expect(c.state.preview!.openLanguagesFailed, isFalse);
      expect(c.state.preview!.openPrintLanguages, hasLength(1));
      await c.close();
    });

    test('Choosing English writes [en] on the open group only', () async {
      final c = await opened();
      await c.openCard(const CardKey('otj-211~fr'));
      await settle();
      await c.setGroupLanguage(CardLanguage.en);
      await settle();
      expect(
        c.state.input.text,
        '$kambalLine [en]\n1 Slaughter Specialist (PMID) 122p',
      );
      final p = c.state.preview!;
      expect(
        tile(c, 'Kambal, Profiteering Mayor').key,
        const CardKey('otj-211'),
      );
      expect(p.openCard?.key, const CardKey('otj-211'));
      expect(p.openLanguage, CardLanguage.en);
      expect(p.openLanguageChosen, isTrue);
      expect(p.undo, isNull);
      await c.close();
    });

    test('« Langue préférée » removes the suffix', () async {
      final c = await opened(
        text: '$kambalLine [en]\n1 Slaughter Specialist (PMID) 122p',
      );
      await c.openCard(const CardKey('otj-211'));
      await settle();
      await c.setGroupLanguage(null);
      await settle();
      expect(
        c.state.input.text,
        '$kambalLine\n1 Slaughter Specialist (PMID) 122p',
      );
      expect(
        tile(c, 'Kambal, Profiteering Mayor').key,
        const CardKey('otj-211~fr'),
      );
      expect(c.state.preview!.openCard?.key, const CardKey('otj-211~fr'));
      expect(c.state.preview!.openLanguageChosen, isFalse);
      await c.close();
    });

    test('The preferred language chosen by hand is written too', () async {
      final c = await opened();
      await c.openCard(const CardKey('otj-211~fr'));
      await settle();
      await c.setGroupLanguage(CardLanguage.fr);
      await settle();
      expect(
        c.state.input.text,
        '$kambalLine [fr]\n1 Slaughter Specialist (PMID) 122p',
      );
      expect(c.state.preview!.openLanguageChosen, isTrue);
      await c.close();
    });

    test('Two groups of the same print and language merge', () async {
      final c = await opened(
        text: '6 Plains (OTJ) 272\n5 Plains (OTJ) 272 [en]',
      );
      await c.openCard(const CardKey('otj-272'));
      await settle();
      await c.setGroupLanguage(null);
      await settle();
      // Fin de ligne du gabarit gardée (rewriteCardLines, comme « Tout
      // regrouper »).
      expect(c.state.input.text, '11 Plains (OTJ) 272\n');
      final groups = c.state.preview!.cards.where((x) => x.name == 'Plains');
      expect(groups.map((g) => (g.key.value, g.qty)), [('otj-272~fr', 11)]);
      await c.close();
    });
  });

  group('FT-080 AC-5 — autre impression dans la langue', () {
    test('Opening the list asks for the other French prints', () async {
      final c = await opened();
      expect(
        c.state.preview!.alternativeFor(tile(c, 'Slaughter Specialist')),
        isNull,
      );
      c.showFallbacks();
      await settle();
      expect(
        c.state.preview!.alternativeFor(tile(c, 'Slaughter Specialist')),
        'MID 122',
      );
      await c.openCard(const CardKey('pmid-122p'));
      await settle();
      verify(() => h.printings.printingsIn('OS', CardLanguage.fr)).called(1);
      await c.close();
    });

    test('Without another French print, no alternative', () async {
      when(() => h.printings.printingsIn('OS', CardLanguage.fr))
          .thenAnswer((_) async => const <Printing>[]);
      final c = await opened();
      await c.openCard(const CardKey('pmid-122p'));
      await settle();
      expect(
        c.state.preview!.alternativeFor(tile(c, 'Slaughter Specialist')),
        isNull,
      );
      await c.close();
    });
  });
}
