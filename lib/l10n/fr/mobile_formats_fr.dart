// FT-130 : le français de l'app, déplacé tel quel depuis
// features/forge/presentation/mobile/mobile_formats.dart (I1).
import '../../features/forge/domain/models/decklist_parse_result.dart';

const String pasteLabel = 'Coller';

const String forgeLabel = 'Forger';

/// « Ligne 20 non reconnue », « 2 lignes non reconnues » ; `null` sans ligne.
String? mobileUnrecognizedLabel(List<UnrecognizedLine> lines) =>
    switch (lines.length) {
      0 => null,
      1 => 'Ligne ${lines.single.lineNumber} non reconnue',
      final n => '$n lignes non reconnues',
    };

/// Titre de l'entrée d'Accueil et de la barre du Repos ouvert depuis elle.
const String deckFlowTitle = "Proxies d'un deck";

const String deckFlowSubtitle = 'Decklist → PDF à imprimer';
