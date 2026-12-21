import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/decklist_export.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/display_language.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';
import 'package:proxyforge/features/forge/presentation/game_copy.dart';
import 'package:proxyforge/l10n/app_strings.dart';
import 'package:proxyforge/l10n/app_strings_en.dart';
import 'package:proxyforge/l10n/app_strings_fr.dart';

import '../support/forge_fakes.dart';

/// FT-130 AC-15 (A5, I5) : ce qui ne change pas avec la langue — la section
/// `// Jetons` de la decklist, les noms de fichiers et du ZIP, les noms de
/// cartes, de jeux et de sources, les demandes envoyées aux sources. Les
/// noms des PDF du run et le `// Jetons` du `.decklist.txt` sont prouvés
/// dans `forge_orchestrator_test` (groupe FT-130).
void main() {
  group('FT-130 AC-15 — out of scope stays as it is', () {
    test('the token section of a copied decklist is « // Jetons »', () {
      expect(tokenSectionHeader, '// Jetons');
    });

    test('sheet file names do not follow the language', () {
      expect(PrintPlanner.calibrationFileName, 'proxyforge-calibrage.pdf');
      expect(PrintPlanner.colorSheetFileName, 'proxyforge-planche-couleur.pdf');
    });

    test('game and source names are never translated', () {
      for (final game in GameId.values) {
        final fr = gameCopyIn(game, DisplayLanguage.fr);
        final en = gameCopyIn(game, DisplayLanguage.en);
        expect(en.name, fr.name, reason: game.name);
        // One Piece (FT-117, reporté) n'a pas de source : « la source » est
        // une tournure, traduite.
        if (game != GameId.onePiece) {
          expect(en.source, fr.source, reason: game.name);
        }
      }
    });

    for (final (language, AppStrings strings) in [
      ('French', const AppStringsFr()),
      ('English', const AppStringsEn()),
    ]) {
      test('$language: the deck ZIP keeps its name', () async {
        final h = ForgeHarness();
        when(
          () => h.resolver.resolve(any(), onProgress: any(named: 'onProgress')),
        ).thenAnswer(
          (_) async => const ResolveResult(resolved: {}, notFound: []),
        );
        final c = h.build()..strings = strings;
        addTearDown(c.close);
        await c.start();
        c.loadFile(name: 'deck-test.txt', text: '4 Lightning Bolt (2X2) 117');
        await c.exportDeck();
        expect(h.deckSaver.saved.single.$1, 'deck-test.zip');
      });
    }

    test('the forge request sent to the sources is the same in both '
        'languages, the sheet texts aside', () async {
      final requests = [
        for (final AppStrings strings in [
          const AppStringsFr(),
          const AppStringsEn(),
        ])
          await () async {
            final h = ForgeHarness();
            final c = h.build()..strings = strings;
            addTearDown(c.close);
            await c.start();
            c.pasteText('1 Sol Ring (C21) 263\n1 Treasure (TAFR) 15');
            await c.forge();
            return h.pipeline.requests.single;
          }(),
      ];
      final (fr, en) = (requests.first, requests.last);
      expect(en.text, fr.text);
      expect(en.settings, fr.settings);
      expect(en.baseName, fr.baseName);
      expect(en.game?.id, fr.game?.id);
    });
  });
}
