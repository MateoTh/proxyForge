import 'package:equatable/equatable.dart';

import '../name_prefix.dart';

/// Une carte proposée par la recherche (FT-140).
class CardSuggestion extends Equatable {
  const CardSuggestion({
    required this.name,
    this.printedName,
    this.aliases = const {},
    this.thumbnailUrl,
    this.imageUrl,
  });

  /// Le nom écrit dans la decklist : l'anglais, celui que l'app sait lire.
  final String name;

  /// Le nom dans la langue cherchée, quand la source le donne.
  final String? printedName;

  /// Les autres façons dont une ligne désigne cette carte (passcodes de
  /// Yu-Gi-Oh!, `Basic Grass Energy`).
  final Set<String> aliases;

  /// `null` : la carte neutre.
  final Uri? thumbnailUrl;

  /// L'image à lire en grand (RC14) ; `null` : la source n'en donne pas
  /// l'adresse avec la réponse.
  final Uri? imageUrl;

  /// Le nom à montrer pour [query] : celui de la langue cherchée s'il
  /// commence ainsi, sinon le nom écrit.
  String labelFor(String query) {
    final printed = printedName;
    return printed != null && prefixLength(printed, query) != null
        ? printed
        : name;
  }

  @override
  List<Object?> get props => [
    name,
    printedName,
    aliases,
    thumbnailUrl,
    imageUrl,
  ];
}
