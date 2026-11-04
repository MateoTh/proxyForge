import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/face_extractor.dart';
import 'package:proxyforge/features/forge/domain/forge_orchestrator.dart';
import 'package:proxyforge/features/forge/domain/language_binding.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_request.dart';

import '../../../support/forge_fakes.dart' show readyEngine;
import '../../../support/orchestrator_fakes.dart';
import 'language_binding_test.dart' show card, scryfall;

final kambal = card('otj-211', 'Kambal, Profiteering Mayor');
final slaughter = card('pmid-122p', 'Slaughter Specialist');
final plains = card('otj-272', 'Plains');

void main() {
  group('FT-079 AC-4 forge in the preferred language', () {
    Future<(List<ForgeEvent>, FakeZipWriter, FakeTextWriter, FakeLocalized)>
    forge(String text, {CardLanguage preferred = CardLanguage.fr}) async {
      final zip = FakeZipWriter();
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
        resolver: FakeResolver(
          result: ResolveResult(
            resolved: {
              for (final c in [kambal, slaughter, plains]) c.key: c,
            },
            notFound: const [],
          ),
        ),
        cache: FakeCache(),
        workspaces: FakeWorkspaceFactory(FakeWorkspace()),
        runner: FakeRunner(),
        zipWriter: zip,
        pdfWriter: FakePdfWriter(),
        upscaleCache: FakeUpscaleCache(),
        textWriter: texts,
        tokenResolver: FakeTokenResolver(),
        localizer: LanguageLocalizer(
          gateway: localized,
          faces: const FaceExtractor(),
        ),
      );
      final events = await o
          .run(
            ForgeRequest(
              text: text,
              settings: ForgeSettings(
                outputDir: '/out',
                output: OutputKind.both,
                skipUpscale: true,
                preferredLanguage: preferred,
              ),
              zipBaseName: 'deck',
              engine: readyEngine,
            ),
          )
          .toList();
      return (events, zip, texts, localized);
    }

    test('a French print is printed, a missing one falls back', () async {
      final (events, zip, texts, localized) = await forge(
        '1 Kambal, Profiteering Mayor (OTJ) 211\n'
        '1 Slaughter Specialist (PMID) 122p',
      );
      expect(events.last, isA<PdfCompleted>());
      expect(localized.requests, ['otj/211/fr', 'pmid/122p/fr']);
      final sources = zip.entries!.map((e) => e.sourcePath).toList();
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
      'homonyms of two languages get the language in the ZIP name',
      () async {
        final (_, zip, texts, _) = await forge(
          '5 Plains (OTJ) 272 [en]\n6 Plains (OTJ) 272',
        );
        final names = zip.entries!.map((e) => e.arcname).toSet();
        expect(names, contains('Plains (OTJ 272) [1].png'));
        expect(names, contains('Plains (OTJ 272 FR) [1].png'));
        expect(names, hasLength(11));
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
