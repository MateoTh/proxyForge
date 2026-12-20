// FT-130 : le français de l'app, déplacé tel quel depuis
// features/forge/presentation/formats.dart (I1 : au caractère près).
import '../../features/forge/domain/models/decklist_parse_result.dart';
import '../../features/forge/domain/models/print_settings.dart';

String cutLayoutLabel(CutLayout layout) => switch (layout) {
  CutLayout.guillotine => 'Massicot',
  CutLayout.press => 'Presse',
  CutLayout.silhouette => 'Silhouette',
};

/// Action de Repos qui ouvre l'Aperçu : la maquette nomme l'action, pas
/// l'écran.
const String changeArtworksLabel = 'Changer les artworks';

/// Message « aucune carte reconnue » (X1) : début en gras, aide, exemple en
/// mono, point final.
const String noCardRecognizedLead = 'Aucune carte reconnue.';

const String noCardRecognizedHelp =
    ' Une carte par ligne : quantité, nom, (SET) et numéro — par exemple ';

/// « Ligne 20 non reconnue : » + le texte de la ligne ; à plusieurs,
/// « 3 lignes non reconnues : » + leurs numéros (cinq au plus, puis « … »).
({String lead, String detail})? unrecognizedNotice(
  List<UnrecognizedLine> lines,
) {
  if (lines.isEmpty) return null;
  if (lines.length == 1) {
    return (
      lead: 'Ligne ${lines.single.lineNumber} non reconnue :',
      detail: lines.single.raw,
    );
  }
  const shown = 5;
  final numbers = lines.take(shown).map((l) => l.lineNumber).join(', ');
  return (
    lead: '${lines.length} lignes non reconnues :',
    detail: lines.length > shown ? '$numbers…' : numbers,
  );
}

/// Étiquette de la planche : « 23 cartes reconnues ».
String recognizedCardsLabel(int count) =>
    count > 1 ? '$count cartes reconnues' : '$count carte reconnue';

/// FT-092, FT-107 : libellé du segmenté d'échelle.
const String scaleLabel = 'Échelle';
