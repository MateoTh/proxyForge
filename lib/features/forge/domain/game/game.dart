import '../models/card_language.dart';
import '../models/deck_entry.dart';
import '../ports/card_localizer.dart';
import '../ports/card_resolver.dart';
import '../ports/edge_color_sampler.dart';
import '../ports/printings_gateway.dart';
import '../ports/scan_source.dart';
import '../ports/token_resolver.dart';
import '../token_detector.dart';
import 'card_format.dart';
import 'deck_parser.dart';
import 'game_id.dart';

/// Les jetons d'un jeu (FT-020 à FT-023) : ce que les cartes créent, et où
/// le trouver.
class TokenSupport {
  const TokenSupport({required this.detector, required this.resolver});

  final TokenDetector detector;
  final TokenResolver resolver;
}

/// Un jeu de cartes (EN-006) : tout ce que le pipeline, l'Aperçu et la
/// planche ont besoin de savoir de lui. L'orchestrateur et le Cubit ne
/// connaissent que cette interface ; Magic (Scryfall, Gatherer) en est une
/// implémentation parmi d'autres.
///
/// La zone d'illustration (upscale partiel, FT-063) et la couleur du fond
/// perdu arrivent avec chaque carte résolue (`ResolvedCard.illustration`,
/// `borderColor`) : c'est le résolveur du jeu qui les remplit ou non. Quand
/// la source ne connaît pas la couleur de bordure (Pokémon, FT-112),
/// [edgeSampler] la lit sur l'image téléchargée.
class Game {
  const Game({
    required this.id,
    required this.sourceName,
    required this.sourceHost,
    required this.format,
    required this.parser,
    required this.resolver,
    required this.printings,
    this.tokens,
    this.localizer,
    this.scans,
    this.languages = const [CardLanguage.en],
    this.cacheNamespace,
    this.edgeSampler,
  });

  final GameId id;

  /// Nom de la source des cartes, tel qu'il s'affiche (« Scryfall »).
  final String sourceName;

  /// Hôte interrogé, cité quand la source ne répond pas
  /// (« api.scryfall.com »).
  final String sourceHost;
  final CardFormat format;
  final DeckParser parser;
  final CardResolver resolver;

  /// Impressions d'une carte, pour le choix de l'artwork et des langues.
  final PrintingsGateway printings;

  /// `null` : le jeu n'a pas de jetons ; ni détection ni section Jetons.
  final TokenSupport? tokens;

  /// `null` : tout reste dans la langue de la source.
  final CardLocalizer? localizer;

  /// Images d'une autre source que la principale (FT-082, Gatherer pour
  /// Magic) ; `null` : aucune.
  final ScanSource? scans;

  /// Langues proposées ; l'anglais seul sans localisateur.
  final List<CardLanguage> languages;

  /// Préfixe des clés de cache ; `null` : clés historiques, celles de Magic
  /// avant EN-006, pour n'invalider aucun cache existant.
  final String? cacheNamespace;

  /// Couleur du fond perdu lue sur chaque image téléchargée (FT-112) ;
  /// `null` : celle de la carte résolue.
  final EdgeColorSampler? edgeSampler;

  bool get hasTokens => tokens != null;

  /// Clé d'une impression dans les caches (brut, upscale, mélange).
  CardKey cacheKey(CardKey key) => switch (cacheNamespace) {
    null => key,
    final ns => CardKey('${ns}_${key.value}'),
  };
}
