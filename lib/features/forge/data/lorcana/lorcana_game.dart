import '../../domain/game/card_format.dart';
import '../../domain/game/game.dart';
import '../../domain/game/game_id.dart';
import 'lorcana_card_search.dart';
import 'lorcana_decklist_parser.dart';
import 'lorcana_gateway.dart';
import 'lorcana_source.dart';

/// Lorcana (FT-116) : l'export texte de dreamborn.ink ; cartes, impressions
/// et langues sur une même [gateway] (LorcanaJSON sur desktop et mobile,
/// dreamborn.ink sur le web). Ni jetons, ni zone d'illustration (upscale de
/// la carte entière), ni autre source d'images.
Game lorcanaGame({required LorcanaGateway gateway}) {
  final source = LorcanaSource(gateway: gateway);
  return Game(
    id: GameId.lorcana,
    sourceName: gateway.sourceName,
    sourceHost: gateway.sourceHost,
    format: CardFormat.lorcana,
    parser: const LorcanaDecklistParser(),
    resolver: source,
    printings: source,
    localizer: source,
    languages: gateway.languages,
    search: LorcanaCardSearch(source: source),
    cacheNamespace: 'lorcana',
  );
}
