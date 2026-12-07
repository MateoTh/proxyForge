import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/ports/scan_source.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';

import '../../../../support/forge_fakes.dart';
import 'forge_cubit_card_language_test.dart'
    show card, kambal, kambalLine, localized, printing, slaughter;

/// FT-084 AC-2, AC-4, AC-6, AC-7 : session de la vue grande carte (modes
/// cartes et impressions), face partagée avec la tuile, scans Gatherer
/// gardés, fermeture quand la clé disparaît, annulation sans la vue.

ResolvedCard _dfc() => ResolvedCard(
  key: const CardKey('mom-241'),
  name: 'Invasion of Tolvada // The Broken Sky',
  faces: [
    CardFace(
      side: FaceSide.front,
      imageUrl: Uri.parse('https://c/mom-241.png'),
    ),
    CardFace(
      side: FaceSide.back,
      imageUrl: Uri.parse('https://c/b/mom-241.png'),
    ),
  ],
  oracleId: 'OT',
  thumbnailUrl: Uri.parse('https://c/normal/mom-241.jpg'),
  backThumbnailUrl: Uri.parse('https://c/normal/b/mom-241.jpg'),
  set: 'mom',
  number: '241',
);

/// Carte résolue sans vignette : pas de loupe, sautée par ← →.
ResolvedCard _blind() => ResolvedCard(
  key: const CardKey('tst-1'),
  name: 'Blind',
  faces: [
    CardFace(side: FaceSide.front, imageUrl: Uri.parse('https://c/t.png')),
  ],
  oracleId: 'OB',
  set: 'tst',
  number: '1',
);

final _plainsOtj = card('otj-272', 'Plains', 'OP');
final _plainsBlb = card('blb-262', 'Plains', 'OP');

const _text =
    '$kambalLine\n'
    '1 Blind (TST) 1\n'
    '2 Invasion of Tolvada (MOM) 241\n'
    '1 Slaughter Specialist (PMID) 122p';

void main() {
  late ForgeHarness h;

  setUp(() {
    h = ForgeHarness();
    when(
      () => h.printings.printings('OK', multilingual: false),
    ).thenAnswer((_) async => [printing('big', '1'), printing('otj', '211')]);
    when(
      () => h.printings.printings('OP', multilingual: false),
    ).thenAnswer((_) async => [printing('otj', '272'), printing('blb', '262')]);
    when(
      () => h.printings.printings('OT', multilingual: false),
    ).thenAnswer((_) async => [printing('mom', '241'), printing('moc', '1')]);
  });

  Future<void> settle() async {
    for (var i = 0; i < 30; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  Future<ForgeCubit> opened({
    String text = _text,
    List<ResolvedCard>? cards,
    CardLanguage preferred = CardLanguage.en,
  }) async {
    final c = h.build();
    await c.start();
    if (preferred != CardLanguage.en) await c.setPreferredLanguage(preferred);
    c.pasteText(text);
    final all = cards ?? [kambal, _blind(), _dfc(), slaughter];
    when(() => h.resolver.resolve(any(), onProgress: any(named: 'onProgress')))
        .thenAnswer(
          (_) async => ResolveResult(
            resolved: {for (final x in all) x.key: x},
            notFound: const [],
          ),
        );
    await c.openPreview();
    await settle();
    return c;
  }

  PreviewState p(ForgeCubit c) => c.state.preview!;

  group('FT-084 AC-4 — navigation en mode cartes', () {
    test('openZoom shows the card; stops skip a card without image', () async {
      final c = await opened();
      c.openZoom(const CardKey('otj-211'));
      expect(p(c).zoom!.mode, ZoomMode.cards);
      expect(p(c).zoom!.card, const CardKey('otj-211'));
      expect(p(c).zoomStops, [
        const CardKey('otj-211'),
        const CardKey('mom-241'),
        const CardKey('pmid-122p'),
      ]);
      c.zoomStep(1);
      expect(p(c).zoom!.card, const CardKey('mom-241'));
      await c.close();
    });

    test('steps stop at both ends (no wrap)', () async {
      final c = await opened();
      c.openZoom(const CardKey('otj-211'));
      c.zoomStep(-1);
      expect(p(c).zoom!.card, const CardKey('otj-211'));
      c.zoomStep(1);
      c.zoomStep(1);
      c.zoomStep(1);
      expect(p(c).zoom!.card, const CardKey('pmid-122p'));
      await c.close();
    });

    test('no zoom on a card without image', () async {
      final c = await opened();
      c.openZoom(const CardKey('tst-1'));
      expect(p(c).zoom, isNull);
      await c.close();
    });

    test('closeZoom closes', () async {
      final c = await opened();
      c.openZoom(const CardKey('otj-211'));
      c.closeZoom();
      expect(p(c).zoom, isNull);
      await c.close();
    });
  });

  group('FT-084 AC-2, AC-6 — face partagée avec la tuile', () {
    test('the view opens on the face the tile shows', () async {
      final c = await opened();
      c.toggleFace(const CardKey('mom-241'));
      expect(p(c).flipped, {const CardKey('mom-241')});
      c.openZoom(const CardKey('mom-241'));
      expect(p(c).zoom!.face, FaceSide.back);
      await c.close();
    });

    test('changing the face in the view flips the tile too', () async {
      final c = await opened();
      c.openZoom(const CardKey('mom-241'));
      c.zoomFace(FaceSide.back);
      expect(p(c).zoom!.face, FaceSide.back);
      expect(p(c).flipped, contains(const CardKey('mom-241')));
      c.closeZoom();
      expect(p(c).flipped, contains(const CardKey('mom-241')));
      await c.close();
    });

    test('stepping to another card shows its own face', () async {
      final c = await opened();
      c.toggleFace(const CardKey('mom-241'));
      c.openZoom(const CardKey('otj-211'));
      expect(p(c).zoom!.face, FaceSide.front);
      c.zoomStep(1);
      expect(p(c).zoom!.face, FaceSide.back);
      await c.close();
    });

    test('a single-faced card is never flipped', () async {
      final c = await opened();
      c.toggleFace(const CardKey('otj-211'));
      expect(p(c).flipped, isEmpty);
      await c.close();
    });

    test('a new printing puts the tile back on its front', () async {
      final c = await opened();
      c.toggleFace(const CardKey('mom-241'));
      await c.openCard(const CardKey('mom-241'));
      await settle();
      c.selectVariant(
        p(c).openVariants!.firstWhere((v) => v.key == const CardKey('moc-1')),
      );
      await settle();
      expect(p(c).flipped, isEmpty);
      await c.close();
    });
  });

  group('FT-084 AC-6 — sans effet de bord', () {
    test(
      'open, step, close: text, selection and open panel unchanged',
      () async {
        final c = await opened();
        await c.openCard(const CardKey('pmid-122p'));
        await settle();
        final text = c.state.input.text;
        final cards = p(c).cards;
        c.openZoom(const CardKey('otj-211'));
        c.zoomStep(1);
        c.closeZoom();
        expect(c.state.input.text, text);
        expect(p(c).cards, cards);
        expect(p(c).open, const CardKey('pmid-122p'));
        await c.close();
      },
    );

    test('changeZoomedPrinting closes and opens the shown card', () async {
      final c = await opened();
      c.openZoom(const CardKey('otj-211'));
      c.zoomStep(1);
      await c.changeZoomedPrinting();
      expect(p(c).zoom, isNull);
      expect(p(c).open, const CardKey('mom-241'));
      await c.close();
    });
  });

  group('FT-084 AC-7 — mode impressions', () {
    test(
      'opens on a printing of the open card, steps in strip order',
      () async {
        final c = await opened();
        await c.openCard(const CardKey('otj-211'));
        await settle();
        c.openZoomPrinting(const CardKey('big-1'));
        expect(p(c).zoom!.mode, ZoomMode.printings);
        expect(p(c).zoom!.variant, const CardKey('big-1'));
        expect(p(c).zoomPrintings.map((v) => v.key), [
          const CardKey('otj-211'),
          const CardKey('big-1'),
        ]);
        c.zoomStep(-1);
        expect(p(c).zoom!.variant, const CardKey('otj-211'));
        expect(c.state.input.text, contains('(OTJ) 211'));
        await c.close();
      },
    );

    test('needs an open panel', () async {
      final c = await opened();
      c.openZoomPrinting(const CardKey('big-1'));
      expect(p(c).zoom, isNull);
      await c.close();
    });

    test(
      'useZoomedPrinting closes the view, selects, keeps the panel',
      () async {
        final c = await opened();
        await c.openCard(const CardKey('otj-211'));
        await settle();
        c.openZoomPrinting(const CardKey('big-1'));
        c.useZoomedPrinting();
        await settle();
        expect(p(c).zoom, isNull);
        expect(c.state.input.text, contains('(BIG) 1'));
        expect(p(c).open, isNotNull);
        await c.close();
      },
    );

    test('undo after a merge never reopens the view', () async {
      final c = await opened(
        text: '1 Plains (OTJ) 272\n1 Plains (BLB) 262',
        cards: [_plainsOtj, _plainsBlb],
      );
      await c.openCard(const CardKey('blb-262'));
      await settle();
      c.openZoomPrinting(const CardKey('otj-272'));
      c.useZoomedPrinting();
      await settle();
      final undo = p(c).undo;
      expect(undo, isNotNull);
      expect(undo!.previous.zoom, isNull);
      c.undoPreview();
      expect(p(c).zoom, isNull);
      await c.close();
    });
  });

  group('FT-084 AC-2 — scans Gatherer gardés', () {
    test('a sharpened card shows the scan in large', () async {
      final scan = Scan(front: Uri.parse('https://gatherer/otj-211-fr.png'));
      h.scans.scans['otj/211/fr'] = scan;
      h.localized.cards['otj/211/fr'] = localized(
        'otj',
        '211',
        'Kambal, Profiteering Mayor',
        'Kambal, maire profiteur',
        'OK',
      );
      when(() => h.printings.printLanguages('otj', '211')).thenAnswer(
        (_) async => [
          printing('otj', '211'),
          printing('otj', '211', lang: 'fr', low: true),
        ],
      );
      final c = await opened(text: kambalLine, preferred: CardLanguage.fr);
      await settle();
      final tile = p(c).cards.single;
      expect(tile.lowRes, isFalse);
      expect(p(c).scans[PreviewState.sharpKey('otj', '211', 'fr')], scan);
      expect(tile.largeOf(FaceSide.front)!.imageUrl, scan.front);
      expect(tile.largeOf(FaceSide.front)!.source, CardFace.gatherer);
      await c.close();
    });
  });

  group('FT-084 AC-2 — clé disparue', () {
    test(
      'the view closes when its card key changes with the language',
      () async {
        h.localized.cards['otj/211/fr'] = localized(
          'otj',
          '211',
          'Kambal, Profiteering Mayor',
          'Kambal, maire profiteur',
          'OK',
        );
        final c = await opened(text: kambalLine, preferred: CardLanguage.fr);
        final key = p(c).cards.single.key;
        expect(key, const CardKey('otj-211~fr'));
        c.openZoom(key);
        await c.setPreferredLanguage(CardLanguage.en);
        await settle();
        expect(p(c).zoom, isNull);
        await c.close();
      },
    );
  });
}
