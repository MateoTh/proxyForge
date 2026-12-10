import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/formats.dart';

import '../../../../support/forge_fakes.dart';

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

final kambal = card('otj-211', 'Kambal, Profiteering Mayor', 'OK');
final slaughter = card('pmid-122p', 'Slaughter Specialist', 'OS');
final plainsOtj = card('otj-272', 'Plains', 'OP');
final plainsBlb = card('blb-262', 'Plains', 'OP');

const deck =
    '1 Kambal, Profiteering Mayor (OTJ) 211\n1 Slaughter Specialist (PMID) 122p';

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
      'blb/262/fr': localized('blb', '262', 'Plains', 'Plaine', 'OP'),
    });
  });

  Future<ForgeCubit> opened(
    ForgeCubit c, {
    String text = deck,
    CardLanguage preferred = CardLanguage.en,
  }) async {
    await c.start();
    if (preferred != CardLanguage.en) c.setPreferredLanguage(preferred);
    c.pasteText(text);
    when(
      () => h.resolver.resolve(any(), onProgress: any(named: 'onProgress')),
    ).thenAnswer(
      (_) async => ResolveResult(
        resolved: {
          for (final x in [kambal, slaughter, plainsOtj, plainsBlb]) x.key: x,
        },
        notFound: const [],
      ),
    );
    await c.openPreview();
    return c;
  }

  PreviewCard tile(ForgeCubit c, String name) =>
      c.state.preview!.cards.firstWhere((x) => x.name == name);

  group('FT-079 — progression de la recherche des langues', () {
    test('Opening in French reports each print, then clears', () async {
      final c = h.build();
      final seen = <LanguageProgress?>[];
      final sub = c.stream.listen((s) => seen.add(s.preview?.languageProgress));
      await opened(c, preferred: CardLanguage.fr);
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();
      expect(
        seen.whereType<LanguageProgress>().map((p) => (p.done, p.total)),
        containsAllInOrder([(0, 2), (1, 2), (2, 2)]),
      );
      expect(
        seen.whereType<LanguageProgress>().first.language,
        CardLanguage.fr,
      );
      expect(c.state.preview!.languageProgress, isNull);
      await c.close();
    });

    test('Switching language with the preview open reports too', () async {
      final c = await opened(h.build());
      final seen = <LanguageProgress?>[];
      final sub = c.stream.listen((s) => seen.add(s.preview?.languageProgress));
      await c.setPreferredLanguage(CardLanguage.fr);
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();
      expect(seen.whereType<LanguageProgress>(), isNotEmpty);
      expect(c.state.preview!.languageProgress, isNull);
      await c.close();
    });
  });

  group('FT-079 — choisir une impression en français ne relance pas tout', () {
    Future<void> settle() async {
      for (var i = 0; i < 20; i++) {
        await Future<void>.delayed(Duration.zero);
      }
    }

    test('Picking a print asks Scryfall for that print only', () async {
      final c = await opened(
        h.build(),
        text: '11 Plains (OTJ) 272\n1 Kambal, Profiteering Mayor (OTJ) 211',
        preferred: CardLanguage.fr,
      );
      when(() => h.printings.printings('OP', multilingual: false)).thenAnswer(
        (_) async => [
          for (final (s, n) in [('otj', '272'), ('blb', '262')])
            Printing(
              set: s,
              setName: s.toUpperCase(),
              number: n,
              lang: 'en',
              name: 'Plains',
              printedName: null,
              artist: 'A',
              frameEffects: const [],
              releasedAt: DateTime(2024),
              paper: true,
              digital: false,
              thumbnailUrl: Uri.parse('https://c/normal/$s-$n.jpg'),
              layout: 'normal',
            ),
        ],
      );
      await c.openCard(const CardKey('otj-272~fr'));
      final seen = <LanguageProgress?>[];
      final sub = c.stream.listen((s) => seen.add(s.preview?.languageProgress));
      c.selectVariant(
        c.state.preview!.openVariants!.singleWhere((v) => v.set == 'blb'),
      );
      await settle();
      await sub.cancel();
      expect(h.localized.requests, ['otj/272/fr', 'otj/211/fr', 'blb/262/fr']);
      expect(seen.whereType<LanguageProgress>().map((p) => (p.done, p.total)), [
        (0, 1),
        (1, 1),
      ]);
      expect(tile(c, 'Plains').key, const CardKey('blb-262~fr'));
      expect(c.state.preview!.languageProgress, isNull);
      await c.close();
    });

    test('A rebuild overtaken by a newer one is dropped', () async {
      final c = await opened(h.build());
      final hold = Completer<void>();
      h.localized.holds['otj/211/fr'] = hold;
      final french = c.setPreferredLanguage(CardLanguage.fr);
      await settle();
      expect(c.state.preview!.languageProgress, isNotNull);
      await c.setPreferredLanguage(CardLanguage.en);
      hold.complete();
      await french;
      await settle();
      final p = c.state.preview!;
      expect(c.state.settings.preferredLanguage, CardLanguage.en);
      expect(p.preferredLanguage, CardLanguage.en);
      expect(
        tile(c, 'Kambal, Profiteering Mayor').key,
        const CardKey('otj-211'),
      );
      expect(p.languageProgress, isNull);
      expect(p.undo, isNull);
      await c.close();
    });
  });

  group('FT-079 AC-6 — Aperçu dans la langue préférée', () {
    blocTest<ForgeCubit, ForgeState>(
      'Cards open in French; a print without French falls back',
      build: () => h.build(),
      act: (c) => opened(c, preferred: CardLanguage.fr),
      verify: (c) {
        final p = c.state.preview!;
        final k = tile(c, 'Kambal, Profiteering Mayor');
        expect(k.key, const CardKey('otj-211~fr'));
        expect(k.lang, CardLanguage.fr);
        expect(k.lowRes, isTrue);
        expect(k.printedName, 'Kambal, maire profiteur');
        expect(k.code, 'OTJ 211');
        final s = tile(c, 'Slaughter Specialist');
        expect(s.fallback, isTrue);
        expect(s.lang, CardLanguage.en);
        expect(p.languageFallbacks.single.code, 'PMID 122p');
        expect(p.preferredLanguage, CardLanguage.fr);
        expect(c.state.input.text, deck);
        expect(p.modifiedCount, 0, reason: 'chargé tel quel');
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'An explicit [en] stays English, without fallback',
      build: () => h.build(),
      act: (c) => opened(
        c,
        text: '1 Kambal, Profiteering Mayor (OTJ) 211 [en]',
        preferred: CardLanguage.fr,
      ),
      verify: (c) {
        final k = tile(c, 'Kambal, Profiteering Mayor');
        expect(k.key, const CardKey('otj-211'));
        expect(k.explicitLang, CardLanguage.en);
        expect(k.fallback, isFalse);
        expect(h.localized.requests, isEmpty);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'Changing the preference re-resolves without rewriting the decklist',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        await c.setPreferredLanguage(CardLanguage.fr);
      },
      verify: (c) {
        final p = c.state.preview!;
        expect(c.state.settings.preferredLanguage, CardLanguage.fr);
        expect(c.state.input.text, deck);
        expect(tile(c, 'Kambal, Profiteering Mayor').lang, CardLanguage.fr);
        expect(p.modifiedCount, 1);
        expect(p.undo!.kind, PreviewUndoKind.languageApplied);
        expect(
          undoMessage(p.undo!),
          'Français appliqué : 1 carte en français, 1 restée en anglais',
        );
        expect(p.fallbackCount, 1);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'Undo restores the previous preference and the cards',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        await c.setPreferredLanguage(CardLanguage.fr);
        c.undoPreview();
      },
      verify: (c) {
        expect(c.state.settings.preferredLanguage, CardLanguage.en);
        expect(
          tile(c, 'Kambal, Profiteering Mayor').key,
          const CardKey('otj-211'),
        );
        expect(c.state.preview!.fallbackCount, 0);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      '« Voir » toggles the list of cards left in English',
      build: () => h.build(),
      act: (c) async {
        await opened(c, preferred: CardLanguage.fr);
        c.showFallbacks();
      },
      verify: (c) => expect(c.state.preview!.fallbacksOpen, isTrue),
    );

    blocTest<ForgeCubit, ForgeState>(
      'A split keeps the [fr] suffix of its line',
      build: () => h.build(),
      act: (c) async {
        await opened(c, text: '11 Plains (OTJ) 272 [fr]');
        when(() => h.printings.printings('OP', multilingual: false)).thenAnswer(
          (_) async => [
            for (final (s, n) in [('otj', '272'), ('blb', '262')])
              Printing(
                set: s,
                setName: s.toUpperCase(),
                number: n,
                lang: 'en',
                name: 'Plains',
                printedName: null,
                artist: 'A',
                frameEffects: const [],
                releasedAt: DateTime(2024),
                paper: true,
                digital: false,
                thumbnailUrl: Uri.parse('https://c/normal/$s-$n.jpg'),
                layout: 'normal',
              ),
          ],
        );
        await c.openCard(const CardKey('otj-272~fr'));
        c.setApplyCount(5);
        c.selectVariant(
          c.state.preview!.openVariants!.singleWhere((v) => v.set == 'blb'),
        );
        await Future<void>.delayed(Duration.zero);
      },
      verify: (c) {
        expect(
          c.state.input.text,
          '6 Plains (OTJ) 272 [fr]\n5 Plains (BLB) 262 [fr]',
        );
        expect(c.state.preview!.cards.map((x) => (x.key.value, x.qty)), [
          ('otj-272~fr', 6),
          ('blb-262~fr', 5),
        ]);
      },
    );
  });

  group('FT-079 AC-6 — copy', () {
    test('progress while languages load', () {
      expect(
        languageProgressLabel(CardLanguage.fr, 34, 83),
        'Français 34 / 83',
      );
    });

    test('fallback, low resolution and footer', () {
      expect(
        fallbackTooltip(CardLanguage.fr, 'PMID 122p'),
        "Pas d'impression française pour PMID 122p — la carte reste en anglais.",
      );
      expect(
        lowResTooltip(CardLanguage.fr),
        "Image française en basse définition — l'upscale la compense en partie.",
      );
      expect(fallbacksLabel(2), '2 restées en anglais');
      expect(fallbacksLabel(1), '1 restée en anglais');
      expect(fallbacksTitle, 'Restées en anglais');
      expect(fallbackReason, "Cette impression n'existe qu'en anglais.");
      expect(
        fallbacksHint(CardLanguage.fr),
        'Ouvrez une carte pour choisir une impression qui existe en français.',
      );
      expect(languageGroupTitle, 'Langue des cartes');
      expect(preferredLanguageLabel, 'Langue préférée');
      expect(
        preferredLanguageNote,
        "S'applique aux cartes dont la langue n'est pas choisie dans "
        "l'Aperçu. Une impression absente dans cette langue reste en "
        'anglais. Les jetons restent en anglais : Scryfall ne les traduit '
        'pas.',
      );
      expect(tokensInEnglish, '· en anglais');
    });
  });
}
