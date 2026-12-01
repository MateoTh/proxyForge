import 'package:equatable/equatable.dart';

import '../models/card_language.dart';

/// Images d'une impression hors Scryfall (FT-082) : le recto, et le verso
/// d'une carte à deux faces.
class Scan extends Equatable {
  const Scan({required this.front, this.back});

  final Uri front;
  final Uri? back;

  @override
  List<Object?> get props => [front, back];
}

/// Port : image d'une impression hors anglais prise ailleurs que sur Scryfall
/// (FT-082, Gatherer). Jamais d'exception : `null` quand il n'y a rien (page
/// absente, réseau, anglais).
abstract interface class ScanSource {
  /// [name] : nom anglais (slug) ; [printedName] : nom imprimé, pour refuser
  /// une page retombée sur une autre langue (cartes à une image seulement :
  /// le titre d'une double face peut rester en anglais).
  ///
  /// [twoSided] : la carte a deux faces imprimées ; le verso est alors exigé
  /// (distinct du recto), sinon `null` — jamais un recto seul.
  Future<Scan?> scan({
    required String set,
    required String number,
    required CardLanguage language,
    required String name,
    String? printedName,
    bool twoSided = false,
  });
}
