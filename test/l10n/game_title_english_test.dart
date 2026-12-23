import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/presentation/game_copy.dart';
import 'package:proxyforge/l10n/app_strings_en.dart';

/// FT-130 : le nom du jeu suit la première ligne du titre. « Your proxies
/// Magic » serait du mot à mot ; la phrase doit se lire d'un trait.
void main() {
  test('FT-130 the English title reads as one sentence for every game', () {
    const en = AppStringsEn();
    String title(GameId game) =>
        '${en.gameTitleLead} ${gameCopy(game).name}, ${en.gameTitleAccent}';
    expect(title(GameId.magic), 'Proxies for Magic, ready to print.');
    for (final game in GameId.values) {
      expect(title(game), startsWith('Proxies for ${gameCopy(game).name}, '));
    }
  });
}
