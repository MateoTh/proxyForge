import 'package:equatable/equatable.dart';

import '../models/forge_settings.dart';
import '../models/upscayl_status.dart';

class ForgeRequest extends Equatable {
  const ForgeRequest({
    required this.text,
    required this.settings,
    required this.zipBaseName,
    this.upscayl = const UpscaylUnknown(),
  });

  /// Texte brut de la decklist.
  final String text;
  final ForgeSettings settings;

  /// `<nom-du-.txt>` ou `decklist` pour une decklist collée.
  final String zipBaseName;

  /// Installation Upscayl telle que détectée au moment du lancement.
  final UpscaylStatus upscayl;

  @override
  List<Object?> get props => [text, settings, zipBaseName, upscayl];
}
