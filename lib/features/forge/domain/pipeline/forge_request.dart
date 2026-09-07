import 'package:equatable/equatable.dart';

import '../models/forge_settings.dart';

class ForgeRequest extends Equatable {
  const ForgeRequest({
    required this.text,
    required this.settings,
    required this.zipBaseName,
  });

  /// Texte brut de la decklist.
  final String text;
  final ForgeSettings settings;

  /// `<nom-du-.txt>` ou `decklist` pour une decklist collée.
  final String zipBaseName;

  @override
  List<Object?> get props => [text, settings, zipBaseName];
}
