import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/decklist_export.dart';
import 'package:proxyforge/features/forge/domain/decklist_parser.dart';
import 'package:proxyforge/features/forge/domain/decklist_rewriter.dart';
import 'package:proxyforge/features/forge/domain/design_binding.dart';
import 'package:proxyforge/features/forge/domain/design_library.dart';
import 'package:proxyforge/features/forge/domain/forge_orchestrator.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/design.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/related_part.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_request.dart';

import '../../../support/forge_fakes.dart' show readyEngine;
import '../../../support/game_fakes.dart';
import '../../../support/orchestrator_fakes.dart';
import 'forge_designs_test.dart' show RecordingCache, bolt, alter;
import 'forge_orchestrator_illustration_test.dart' show FakeBlender;

/// FT-113 : designs perso des jetons (domaine).
ResolvedCard token(String key, String name, String oracle) => ResolvedCard(
  key: CardKey(key),
  name: name,
  faces: [
    CardFace(side: FaceSide.front, imageUrl: Uri.parse('https://c/$key.png')),
  ],
  identity: oracle,
  set: key.split('-').first,
  number: key.split('-').last,
  kind: CardKind.token,
);

final treasure = token('tafr-15', 'Treasure', 'OT');
final soldier = token('tmkc-3', 'Soldier', 'OS');

Design tokenDesign(String id, String name, String oracle, String cardName) =>
    Design(
      id: id,
      name: name,
      identity: oracle,
      cardName: cardName,
      createdAt: DateTime.utc(2026, 12, 10),
      frontPath: '/designs/$id-front.png',
      size: const ImageSize(744, 1039),
    );

final gold = tokenDesign('t1', 'Or', 'OT', 'Treasure');
final guard = tokenDesign('t2', 'Garde', 'OS', 'Soldier');

void main() {
  const parser = DecklistParser();

  group('FT-113 AC-1 — parseur', () {
    test('AC-1 - Le suffixe d\'un jeton est lu dans la section Jetons', () {
      final e = parser
          .parse('// Jetons\n2 Treasure (TAFR) 15 [perso: Or]')
          .entries
          .single;
      expect(e.section, DeckSection.tokens);
      expect(e.qty, 2);
      expect(e.name, 'Treasure');
      expect(e.setCode, 'tafr');
      expect(e.number, '15');
      expect(e.design, 'Or');
      expect(e.back, isNull);
    });

    test('AC-1 - Une paire porte un design par face', () {
      final e = parser
          .parse(
            '// Jetons\n'
            '2 Treasure (TAFR) 15 [perso: Or] // Soldier (TMKC) 3 [perso: Garde]',
          )
          .entries
          .single;
      expect(e.name, 'Treasure');
      expect(e.setCode, 'tafr');
      expect(e.number, '15');
      expect(e.design, 'Or');
      expect(
        e.back,
        const CardRef(
          name: 'Soldier',
          setCode: 'tmkc',
          number: '3',
          design: 'Garde',
        ),
      );
    });

    test('AC-1 - Un dos seul peut avoir un design', () {
      final e = parser
          .parse(
            '// Jetons\n1 Treasure (TAFR) 15 // Soldier (TMKC) 3 [perso: Garde]',
          )
          .entries
          .single;
      expect(e.design, isNull);
      expect(e.back!.design, 'Garde');
      expect(e.backAsEntry!.design, 'Garde');
    });

    test('a pair tolerates other tags on its front, the last design wins', () {
      final e = parser
          .parse(
            '// Jetons\n'
            '1 Treasure (TAFR) 15 [Ramp] [perso: A] [perso: Or] *F* // Soldier (TMKC) 3',
          )
          .entries
          .single;
      expect(e.name, 'Treasure');
      expect(e.design, 'Or');
      expect(e.back!.name, 'Soldier');
      expect(e.back!.design, isNull);
    });

    test('a pair without tags is unchanged (FT-023)', () {
      final e = parser
          .parse('// Jetons\n2 Treasure (TAFR) 15 // Soldier (TMKC) 3')
          .entries
          .single;
      expect(e.design, isNull);
      expect(
        e.back,
        const CardRef(name: 'Soldier', setCode: 'tmkc', number: '3'),
      );
    });

    test('the language suffix is still ignored in the token section', () {
      final e = parser
          .parse('// Jetons\n2 Treasure (TAFR) 15 [fr] [perso: Or]')
          .entries
          .single;
      expect(e.lang, isNull);
      expect(e.design, 'Or');
    });

    test('a bound back is keyed by its design', () {
      const ref = CardRef(
        name: 'Soldier',
        setCode: 'tmkc',
        number: '3',
        design: 'Garde',
      );
      expect(ref.key, const CardKey('tmkc-3'));
      expect(ref.printKey, const CardKey('tmkc-3'));
      final bound = ref.withDesignId('t2');
      expect(bound.key, const CardKey('perso-t2'));
      expect(bound.printKey, const CardKey('tmkc-3'));
    });
  });

  group('FT-113 AC-2 — liaison', () {
    List<DeckEntry> parse(String text) => parser.parse(text).entries;

    test('a token line and a pair back are rekeyed with the design faces', () {
      final b = bindDesigns(
        parse(
          '// Jetons\n'
          '2 Treasure (TAFR) 15 [perso: Or] // Soldier (TMKC) 3 [perso: Garde]',
        ),
        {treasure.key: treasure, soldier.key: soldier},
        DesignLibrary([gold, guard]),
      );
      final e = b.entries.single;
      expect(e.key, const CardKey('perso-t1'));
      expect(e.backKey, const CardKey('perso-t2'));
      expect(e.back!.printKey, soldier.key);
      expect(
        b.resolved[const CardKey('perso-t1')]!.faces.single.imageUrl,
        Uri.file('/designs/t1-front.png'),
      );
      expect(
        b.resolved[const CardKey('perso-t2')]!.faces.single.imageUrl,
        Uri.file('/designs/t2-front.png'),
      );
      expect(b.resolved[const CardKey('perso-t1')]!.kind, CardKind.token);
      expect(b.missing, isEmpty);
    });

    test(
      'AC-2 - Un design d\'une autre carte ne s\'applique pas à un jeton',
      () {
        final b = bindDesigns(
          parse('// Jetons\n1 Treasure (TAFR) 15 [perso: Bolt alter]'),
          {treasure.key: treasure},
          DesignLibrary([alter]),
        );
        expect(b.entries.single.key, treasure.key);
        expect(b.missing, const [
          MissingDesign(
            name: 'Bolt alter',
            cardName: 'Treasure',
            code: 'TAFR 15',
          ),
        ]);
      },
    );

    test(
      'an unknown back design is a missing image, the back keeps Scryfall',
      () {
        final b = bindDesigns(
          parse(
            '// Jetons\n1 Treasure (TAFR) 15 // Soldier (TMKC) 3 [perso: X]',
          ),
          {treasure.key: treasure, soldier.key: soldier},
          DesignLibrary([gold]),
        );
        expect(b.entries.single.backKey, soldier.key);
        expect(b.missing, const [
          MissingDesign(name: 'X', cardName: 'Soldier', code: 'TMKC 3'),
        ]);
      },
    );
  });

  group('FT-113 AC-2, AC-3 — forge et export', () {
    test('AC-2 - La forge imprime le design d\'un jeton et d\'un dos', () async {
      final cache = RecordingCache();
      final workspace = FakeWorkspace(
        existing: {
          '/work/upscaled/perso-t1.png',
          '/work/upscaled/perso-t2.png',
          '/work/upscaled/2x2-117.png',
        },
      );
      final pdf = FakePdfWriter();
      final texts = FakeTextWriter();
      final o = ForgeOrchestrator(
        game: testGame(
          resolver: FakeResolver(
            result: ResolveResult(
              resolved: {
                bolt.key: bolt,
                treasure.key: treasure,
                soldier.key: soldier,
              },
              notFound: const [],
            ),
          ),
          tokenResolver: FakeTokenResolver(),
        ),
        cache: cache,
        workspaces: FakeWorkspaceFactory(workspace),
        runner: FakeRunner(),
        pdfWriter: pdf,
        upscaleCache: FakeUpscaleCache(),
        textWriter: texts,
        blender: FakeBlender(),
        designs: FakeDesignStore(designs: [gold, guard]),
      );
      final events = await o
          .run(
            ForgeRequest(
              text:
                  '1 Lightning Bolt (2X2) 117\n'
                  '// Jetons\n'
                  '1 Treasure (TAFR) 15 [perso: Or] // Soldier (TMKC) 3 [perso: Garde]',
              settings: const ForgeSettings(
                outputDir: '/out',
                model: 'realesrgan-x4plus',
              ),
              baseName: 'deck',
              engine: readyEngine,
            ),
          )
          .toList();
      expect(events.last, isA<PdfCompleted>());
      expect(cache.fetched, [(bolt.key, FaceSide.front)]);
      expect(
        workspace.copies,
        containsAll([
          ('/designs/t1-front.png', 'perso-t1.png'),
          ('/designs/t2-front.png', 'perso-t2.png'),
        ]),
      );
      expect(pdf.images.where((i) => i.endsWith('perso-t1.png')), hasLength(1));
      expect(pdf.images.where((i) => i.endsWith('perso-t2.png')), hasLength(1));
      // AC-3 - L'export garde les designs des jetons.
      expect(
        texts.writes.single.$2,
        '1 Lightning Bolt (2X2) 117\n'
        '\n'
        '// Jetons\n'
        '1 Treasure (TAFR) 15 [perso: Or] // Soldier (TMKC) 3 [perso: Garde]\n',
      );
    });

    test('a design on a pair back alone is bound by the forge', () async {
      final cache = RecordingCache();
      final texts = FakeTextWriter();
      final o = ForgeOrchestrator(
        game: testGame(
          resolver: FakeResolver(
            result: ResolveResult(
              resolved: {treasure.key: treasure, soldier.key: soldier},
              notFound: const [],
            ),
          ),
          tokenResolver: FakeTokenResolver(),
        ),
        cache: cache,
        workspaces: FakeWorkspaceFactory(
          FakeWorkspace(
            existing: {
              '/work/upscaled/tafr-15.png',
              '/work/upscaled/perso-t2.png',
            },
          ),
        ),
        runner: FakeRunner(),
        pdfWriter: FakePdfWriter(),
        upscaleCache: FakeUpscaleCache(),
        textWriter: texts,
        blender: FakeBlender(),
        designs: FakeDesignStore(designs: [guard]),
      );
      await o
          .run(
            ForgeRequest(
              text:
                  '// Jetons\n'
                  '1 Treasure (TAFR) 15 // Soldier (TMKC) 3 [perso: Garde]',
              settings: const ForgeSettings(
                outputDir: '/out',
                model: 'realesrgan-x4plus',
              ),
              baseName: 'deck',
              engine: readyEngine,
            ),
          )
          .toList();
      expect(cache.fetched, [(treasure.key, FaceSide.front)]);
      expect(
        texts.writes.single.$2,
        '// Jetons\n1 Treasure (TAFR) 15 // Soldier (TMKC) 3 [perso: Garde]\n',
      );
    });

    test('printedDecklist writes a single token design', () {
      final b = bindDesigns(
        parser.parse('// Jetons\n2 Treasure (TAFR) 15 [perso: Or]').entries,
        {treasure.key: treasure},
        DesignLibrary([gold]),
      );
      expect(
        printedDecklist(b.entries, b.resolved),
        '// Jetons\n2 Treasure (TAFR) 15 [perso: Or]\n',
      );
    });

    test('AC-3 - Renommer un design réécrit le recto d\'une paire', () {
      const line = '1 Treasure (TAFR) 15 [perso: Or] // Soldier (TMKC) 3';
      expect(
        rewriteDesignName(line, from: 'Or', to: 'Trésor'),
        '1 Treasure (TAFR) 15 [perso: Trésor] // Soldier (TMKC) 3',
      );
      expect(
        rewriteDesignName(line, from: 'Or'),
        '1 Treasure (TAFR) 15 // Soldier (TMKC) 3',
      );
      expect(
        rewriteDesignName(
          '1 Treasure (TAFR) 15 // Soldier (TMKC) 3 [perso: Garde]\n',
          from: 'garde',
        ),
        '1 Treasure (TAFR) 15 // Soldier (TMKC) 3\n',
      );
    });

    test('tokens stay in English with a design', () {
      final e = parser
          .parse('// Jetons\n1 Treasure (TAFR) 15 [perso: Or]')
          .entries
          .single;
      expect(e.lang, isNot(CardLanguage.fr));
    });
  });
}
