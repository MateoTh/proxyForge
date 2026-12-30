import '../models/card_language.dart';
import '../models/deck_entry.dart';
import '../ports/card_localizer.dart';
import '../ports/card_resolver.dart';
import '../ports/card_search.dart';
import '../ports/mpc_catalog.dart';
import '../ports/mpc_images.dart';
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

/// Le catalogue communautaire MPC Autofill (FT-138) : chercher un art, et
/// l'imprimer.
class MpcSupport {
  const MpcSupport({required this.catalog, required this.images});

  final MpcCatalog catalog;
  final MpcImages images;
}

/// Un jeu de cartes (EN-006) : tout ce que le pipeline, l'Aperçu et la
/// planche ont besoin de savoir de lui. L'orchestrateur et le Cubit ne
/// connaissent que cette interface ; Magic (Scryfall, Gatherer) en est une
/// implémentation parmi d'autres.
///
/// La zone d'illustration (upscale partiel, FT-063) arrive avec chaque carte
/// résolue (`ResolvedCard.illustration`) : c'est le résolveur du jeu qui la
/// remplit ou non. Le fond perdu prolonge l'image (FT-131) : aucun jeu ne
/// donne de couleur de bordure.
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
    this.mpc,
    this.search,
    this.languages = const [CardLanguage.en],
    this.cacheNamespace,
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

  /// Les arts de MPC Autofill (FT-138, Magic sur desktop et mobile) ;
  /// `null` : pas de section, et les suffixes `[mpc: …]` sont ignorés.
  final MpcSupport? mpc;

  /// Chercher une carte par le début de son nom (FT-140) ; `null` : pas de
  /// champ à l'accueil.
  final CardSearch? search;

  /// Langues proposées ; l'anglais seul sans localisateur.
  final List<CardLanguage> languages;

  /// Préfixe des clés de cache ; `null` : clés historiques, celles de Magic
  /// avant EN-006, pour n'invalider aucun cache existant.
  final String? cacheNamespace;

  bool get hasTokens => tokens != null;

  /// Clé d'une impression dans les caches (brut, upscale, mélange).
  CardKey cacheKey(CardKey key) => switch (cacheNamespace) {
    null => key,
    final ns => CardKey('${ns}_${key.value}'),
  };
}
