import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/display_language.dart';
import 'package:proxyforge/features/forge/presentation/game_copy.dart';

/// FT-130, décision de Matéo du 2026-12-20 : la mention d'usage de
/// l'accueil (pivot de FT-089 et FT-105) ne dit plus « pas pour la
/// revente » ; crédits et marque inchangés à la suite.
void main() {
  const credit =
      'Images et données : Scryfall. Magic: The Gathering est une marque de '
      "Wizards of the Coast ; proxyforge n'y est pas affilié.";
  const creditEn =
      'Images and data: Scryfall. Magic: The Gathering is a trademark of '
      'Wizards of the Coast; proxyforge is not affiliated with it.';

  test('French, long and short', () {
    final fr = gameCopyIn(GameId.magic, DisplayLanguage.fr);
    expect(
      fr.mentionLong,
      'Proxies pour jouer et tester un deck. Ils ne doivent pas être vendus '
      'comme des cartes authentiques. $credit',
    );
    expect(
      fr.mentionShort,
      'Proxies, à ne pas vendre comme cartes authentiques. $credit',
    );
  });

  test('English, long and short', () {
    final en = gameCopyIn(GameId.magic, DisplayLanguage.en);
    expect(
      en.mentionLong,
      'Proxies for playing and testing a deck. They must not be sold as '
      'genuine cards. $creditEn',
    );
    expect(
      en.mentionShort,
      'Proxies, not to be sold as genuine cards. $creditEn',
    );
  });

  test('no game says « revente » or « resale » any more', () {
    for (final game in GameId.values) {
      for (final language in DisplayLanguage.values) {
        final copy = gameCopyIn(game, language);
        for (final m in [copy.mentionLong, copy.mentionShort]) {
          expect(
            m,
            isNot(matches(RegExp('revente|resale|personnel|personal'))),
          );
        }
      }
    }
  });
}
