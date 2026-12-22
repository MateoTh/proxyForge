import 'package:equatable/equatable.dart';

import '../../../domain/crop_frame.dart';
import '../../../domain/models/design.dart';
import '../../../domain/models/deck_entry.dart';

/// Sentinelle des `copyWith` : « paramètre non fourni », distinct de `null`.
const Object _unset = Object();

/// Une image en cours de cadrage (FT-077) : le fichier et son cadre.
class CropSide extends Equatable {
  const CropSide({required this.sourcePath, required this.frame});

  final String sourcePath;
  final CropFrame frame;

  @override
  List<Object?> get props => [sourcePath, frame];
}

/// Le dialogue (desktop) / la feuille (mobile) de cadrage (FT-077) : recto,
/// verso perso éventuel (double face), et ce que la confirmation fera —
/// appliquer à [applyTo] exemplaires de [target], ou remplacer [replacing].
class CropSession extends Equatable {
  const CropSession({
    required this.sourcePath,
    required this.frame,
    required this.cardName,
    required this.code,
    required this.suggestedName,
    required this.applyTo,
    this.dfc = false,
    this.back,
    this.target,
    this.replacing,
  });

  final String sourcePath;
  final CropFrame frame;
  final String cardName;

  /// Impression de la ligne (`M11 149`), pour la colonne « Pour ».
  final String code;
  final String suggestedName;
  final int applyTo;
  final bool dfc;
  final CropSide? back;

  /// Groupe visé par « Enregistrer et appliquer ».
  final CardKey? target;

  /// « Remplacer l'image… » : le design dont on change les images.
  final Design? replacing;

  String get fileName => sourcePath.split(RegExp(r'[/\\]')).last;

  CropSession copyWith({CropFrame? frame, Object? back = _unset}) =>
      CropSession(
        sourcePath: sourcePath,
        frame: frame ?? this.frame,
        cardName: cardName,
        code: code,
        suggestedName: suggestedName,
        applyTo: applyTo,
        dfc: dfc,
        back: back == _unset ? this.back : back as CropSide?,
        target: target,
        replacing: replacing,
      );

  @override
  List<Object?> get props => [
    sourcePath,
    frame,
    cardName,
    code,
    suggestedName,
    applyTo,
    dfc,
    back,
    target,
    replacing,
  ];
}

/// Message d'erreur de Mes designs (FT-077).
enum DesignNotice { unreadable, saveFailed }
