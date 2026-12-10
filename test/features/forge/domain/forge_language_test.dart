import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/magic/face_extractor.dart';
import 'package:proxyforge/features/forge/domain/forge_orchestrator.dart';
import 'package:proxyforge/features/forge/domain/language_binding.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_request.dart';

import '../../../support/forge_fakes.dart' show readyEngine;
import '../../../support/orchestrator_fakes.dart';
import 'language_binding_test.dart' show card, scryfall;

import 'package:proxyforge/features/forge/data/magic/scryfall_localizer.dart';

import '../../../support/game_fakes.dart';

final kambal = card('otj-211', 'Kambal, Profiteering Mayor');
final slaughter = card('pmid-122p', 'Slaughter Specialist');
final plains = card('otj-272', 'Plains');

void main() {
  group('FT-079 AC-4 forge in the preferred language', () {
    Future<(List<ForgeEvent>, FakePdfWriter, FakeTextWriter, FakeLocalized)>
    forge(String text, {CardLanguage preferred = CardLanguage.fr}) async {
      final pdf = FakePdfWriter();
      final texts = FakeTextWriter();
      final localized = FakeLocalized({
        'otj/211/fr': scryfall('otj', '211', 'fr'),
        'otj/272/fr': {
          ...scryfall('otj', '272', 'fr'),
          'name': 'Plains',
          'printed_name': 'Plaine',
          'oracle_id': 'O-Plains',
        },
      });
      final o = ForgeOrchestrator(
        game: testGame(
          resolver: FakeResolver(
            result: ResolveResult(
              resolved: {
                for (final c in [kambal, slaughter, plains]) c.key: c,
              },
              notFound: const [],
            ),
          ),
          tokenResolver: FakeTokenResolver(),
          localizer: LanguageLocalizer(
            gateway: localized,
            faces: const FaceExtractor(),
          ),
        ),
        cache: FakeCache(),
        workspaces: FakeWorkspaceFactory(FakeWorkspace()),
        runner: FakeRunner(),
        pdfWriter: pdf,
        upscaleCache: FakeUpscaleCache(),
        textWriter: texts,
      );
      final events = await o
          .run(
            ForgeRequest(
              text: text,
              settings: ForgeSettings(
                outputDir: '/out',
                skipUpscale: true,
                preferredLanguage: preferred,
              ),
              baseName: 'deck',
              engine: readyEngine,
            ),
          )
          .toList();
      return (events, pdf, texts, localized);
    }

    test('a French print is printed, a missing one falls back', () async {
      final (events, pdf, texts, localized) = await forge(
        '1 Kambal, Profiteering Mayor (OTJ) 211\n'
        '1 Slaughter Specialist (PMID) 122p',
      );
      expect(events.last, isA<PdfCompleted>());
      expect(localized.requests, ['otj/211/fr', 'pmid/122p/fr']);
      final sources = pdf.images;
      expect(sources, contains('/cache/otj-211~fr.png'));
      expect(sources, isNot(contains('/cache/otj-211.png')));
      expect(
        events.whereType<ResolveCompleted>().single.languageFallbacks,
        const [
          LanguageFallback(
            name: 'Slaughter Specialist',
            code: 'PMID 122p',
            language: CardLanguage.fr,
            printKey: CardKey('pmid-122p'),
          ),
        ],
      );
      expect(
        texts.writes.single.$2,
        '1 Kambal, Profiteering Mayor (OTJ) 211 [fr]\n'
        '1 Slaughter Specialist (PMID) 122p\n',
      );
    });

    test(
      'homonyms of two languages are each printed in their language',
      () async {
        final (_, pdf, texts, _) = await forge(
          '5 Plains (OTJ) 272 [en]\n6 Plains (OTJ) 272',
        );
        final images = pdf.images;
        expect(images, hasLength(11));
        expect(images.where((p) => p == '/cache/otj-272.png'), hasLength(5));
        expect(images.where((p) => p == '/cache/otj-272~fr.png'), hasLength(6));
        expect(
          texts.writes.single.$2,
          '5 Plains (OTJ) 272 [en]\n6 Plains (OTJ) 272 [fr]\n',
        );
      },
    );

    test('English preference: no localization request', () async {
      final (_, _, _, localized) = await forge(
        '1 Kambal, Profiteering Mayor (OTJ) 211',
        preferred: CardLanguage.en,
      );
      expect(localized.requests, isEmpty);
    });
  });
}
