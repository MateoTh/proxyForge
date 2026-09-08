import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/forge_failure.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/presentation/formats.dart';

void main() {
  group('formats', () {
    test('AC-8 - Bytes', () {
      expect(formatBytes(412000000), '412\u00a0Mo');
      expect(formatBytes(1300000000), '1,3\u00a0Go');
      expect(formatBytes(0), '0\u00a0Mo');
      expect(formatBytes(999999999), '1000\u00a0Mo');
    });

    test('AC-8 - Not-found chip', () {
      expect(
        notFoundChip(
          const NotFoundCard(
            name: 'Slaughter Specialist',
            setCode: 'pmid',
            number: '122p',
          ),
        ),
        '(PMID) 122p',
      );
      expect(
        notFoundChip(const NotFoundCard(name: 'Fire // Ice')),
        'Fire // Ice',
      );
    });
  });

  test('AC-8 (FT-006) - Output write failure copy', () {
    const f = OutputWriteFailed(path: '/out/deck.zip', reason: 'Disk full');
    expect(failureTitle(f), 'Écriture impossible');
    expect(
      failureBody(f),
      'Le ZIP n’a pas pu être écrit dans /out/deck.zip : Disk full.',
    );
    expect(f.retryable, isTrue);
  });

  group('Aperçu (FT-009)', () {
    Printing p({
      List<String> frames = const [],
      String border = 'black',
      bool promo = false,
    }) => Printing(
      set: 'cmm',
      setName: 'Commander Masters',
      number: '641',
      lang: 'en',
      name: 'x',
      printedName: null,
      artist: 'a',
      frameEffects: frames,
      releasedAt: DateTime(2023),
      paper: true,
      digital: false,
      thumbnailUrl: Uri.parse('https://c/x.jpg'),
      layout: 'normal',
      borderColor: border,
      promo: promo,
    );

    test('AC-7 - warningsSummary pluralizes and joins', () {
      expect(
        warningsSummary(unrecognized: 2, notFound: 1),
        '2 lignes non reconnues, 1 introuvable',
      );
      expect(
        warningsSummary(unrecognized: 1, notFound: 0),
        '1 ligne non reconnue',
      );
      expect(warningsSummary(unrecognized: 0, notFound: 2), '2 introuvables');
      expect(warningsSummary(unrecognized: 0, notFound: 0), '');
    });

    test('AC-4 - modifiedLabel', () {
      expect(modifiedLabel(0), '');
      expect(modifiedLabel(1), '1 carte modifiée');
      expect(modifiedLabel(3), '3 cartes modifiées');
    });

    test('AC-3 - printingsMeta', () {
      expect(printingsMeta(6), '6 impressions');
      expect(printingsMeta(1), '1 impression');
      expect(printingsMeta(0), '0 impression');
    });

    test('AC-5 - frameLabel priority', () {
      expect(
        frameLabel(p(frames: ['inverted', 'extendedart'])),
        'Cadre inversé',
      );
      expect(frameLabel(p(frames: ['extendedart'])), 'Bordure étendue');
      expect(frameLabel(p(border: 'borderless')), 'Sans bordure');
      expect(frameLabel(p(promo: true)), 'Promo');
      expect(frameLabel(p()), isNull);
    });

    test('AC-2 - cardCode', () {
      expect(cardCode('cmr', '136'), 'CMR 136');
      expect(cardCode('plst', 'BLC-184'), 'PLST BLC-184');
    });
  });
}
