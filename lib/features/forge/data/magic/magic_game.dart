import '../../domain/decklist_parser.dart';
import '../../domain/game/card_format.dart';
import '../../domain/game/game.dart';
import '../../domain/game/game_id.dart';
import '../../domain/ports/card_search.dart';
import '../../domain/models/card_language.dart';
import '../../domain/ports/scan_source.dart';
import '../../domain/token_detector.dart';
import 'face_extractor.dart';
import 'http_scryfall_gateway.dart';
import 'scryfall_localizer.dart';
import 'scryfall_resolver.dart';
import 'scryfall_token_resolver.dart';

/// Magic (EN-006) : Scryfall pour les cartes, les impressions, les jetons et
/// les langues, sur un même gateway (débit partagé) ; Gatherer pour les
/// images hors anglais quand [scans] est fourni (FT-082 ; pas sur le web).
/// [mpc] : MPC Autofill (FT-138), sur desktop et mobile hors store.
Game magicGame({
  required HttpScryfallGateway gateway,
  ScanSource? scans,
  MpcSupport? mpc,
  CardSearch? search,
}) {
  const faces = FaceExtractor();
  return Game(
    id: GameId.magic,
    sourceName: 'Scryfall',
    sourceHost: 'api.scryfall.com',
    format: CardFormat.magic,
    parser: const DecklistParser(),
    resolver: ScryfallResolver(gateway: gateway, faces: faces),
    printings: gateway,
    // FT-020/021/022 : jetons créés par les cartes.
    tokens: TokenSupport(
      detector: const TokenDetector(),
      resolver: ScryfallTokenResolver(gateway: gateway, faces: faces),
    ),
    // FT-079 : impressions localisées.
    localizer: LanguageLocalizer(gateway: gateway, faces: faces, scans: scans),
    scans: scans,
    mpc: mpc,
    search: search,
    languages: CardLanguage.values,
  );
}
