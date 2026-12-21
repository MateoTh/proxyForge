import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/forge_failure.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/presentation/game_copy.dart';
import 'package:proxyforge/l10n/app_strings.dart';
import 'package:proxyforge/l10n/app_strings_en.dart';
import 'package:proxyforge/l10n/app_strings_fr.dart';

/// FT-130 AC-13 : le tableau « Typographie et formats » (A8), cas par cas,
/// dans les deux langues. Le français est celui de `main`, au caractère près
/// (espaces insécables comprises).
void main() {
  const AppStrings fr = AppStringsFr();
  const AppStrings en = AppStringsEn();
  const nbsp = '\u00a0';
  final gameCopyPokemon = gameCopy(GameId.pokemon);

  group('FT-130 AC-13 — formats by language', () {
    test('bytes: decimal mark, units, space before the unit', () {
      expect(fr.formatBytes(412000000), '412${nbsp}Mo');
      expect(en.formatBytes(412000000), '412 MB');
      expect(fr.formatBytes(1300000000), '1,3${nbsp}Go');
      expect(en.formatBytes(1300000000), '1.3 GB');
    });

    test('percent', () {
      expect(fr.percentText('100'), '100 %');
      expect(en.percentText('100'), '100%');
    });

    test('plural at 0', () {
      expect(fr.sheetsLabel(0), '0 planche');
      expect(en.sheetsLabel(0), '0 sheets');
      expect(fr.copiesCount(0), '0 exemplaire');
      expect(en.copiesCount(0), '0 copies');
      expect(en.copiesCount(1), '1 copy');
    });

    test('quotes and colon: « … » and “ : ” in French, “…” and “:” in '
        'English', () {
      const noCard = NoCardRecognized(lineCount: 3);
      expect(
        fr.failureBody(noCard, copy: GameCopy.magic),
        'Aucune des 3 lignes lues ne correspond au format attendu '
        '« 1 Nom de la carte (EXT) 123 ». Rien n’a été envoyé à Scryfall.',
      );
      expect(
        en.failureBody(noCard, copy: GameCopy.magic),
        'None of the 3 lines read match the expected format '
        '“1 Card name (SET) 123”. Nothing was sent to Scryfall.',
      );
      const write = OutputWriteFailed(path: '/out/deck.pdf', reason: 'EACCES');
      expect(
        fr.failureBody(write),
        'Le fichier /out/deck.pdf n’a pas pu être écrit : EACCES.',
      );
      expect(
        en.failureBody(write),
        'The file /out/deck.pdf could not be written: EACCES.',
      );
    });
  });

  group('FT-130 L4 (AC-12) — blocking errors', () {
    const unreachable = SourceUnreachable(attempts: 3, timeoutSeconds: 30);
    const noCard = NoCardRecognized(lineCount: 3);
    const write = OutputWriteFailed(path: '/out/deck.pdf', reason: 'EACCES');

    test('French titles and bodies are those of main', () {
      expect(fr.failureTitle(unreachable), 'Scryfall injoignable');
      expect(fr.failureTitle(noCard), 'Aucune carte reconnue');
      expect(fr.failureTitle(write), 'Écriture impossible');
      expect(
        fr.failureBody(unreachable),
        'api.scryfall.com n’a pas répondu après 3 tentatives (délai 30 s). '
        'Vérifiez la connexion réseau, puis relancez.',
      );
      expect(
        fr.failureBody(noCard, copy: gameCopyPokemon),
        'Aucune des 3 lignes lues ne correspond au format attendu, par '
        'exemple ${gameCopyPokemon.lineExample}. Rien n’a été envoyé à '
        '${gameCopyPokemon.source}.',
      );
    });

    test('in English', () {
      expect(en.failureTitle(unreachable), 'Can’t reach Scryfall');
      expect(en.failureTitle(noCard), 'No card recognized');
      expect(en.failureTitle(write), 'Couldn’t write the file');
      expect(
        en.failureBody(unreachable),
        'api.scryfall.com didn’t answer after 3 attempts (30 s timeout). '
        'Check your network connection, then try again.',
      );
      expect(
        en.failureBody(noCard, copy: gameCopyPokemon),
        'None of the 3 lines read match the expected format, for example '
        '${gameCopyPokemon.lineExample}. Nothing was sent to '
        '${gameCopyPokemon.source}.',
      );
    });
  });
}
