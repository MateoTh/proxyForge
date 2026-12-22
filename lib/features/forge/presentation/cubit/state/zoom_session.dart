import 'package:equatable/equatable.dart';

import '../../../domain/models/card_face.dart';
import '../../../domain/models/deck_entry.dart';

/// Mode de la vue grande carte (FT-084) : les tuiles de la grille, ou les
/// impressions de la bande.
enum ZoomMode { cards, printings }

/// Vue grande carte ouverte (FT-084) : la carte montrée (ou la carte ouverte
/// en mode impressions), la variante montrée en mode impressions, la face.
class ZoomSession extends Equatable {
  const ZoomSession({
    required this.mode,
    required this.card,
    this.variant,
    this.face = FaceSide.front,
  });

  final ZoomMode mode;
  final CardKey card;
  final CardKey? variant;
  final FaceSide face;

  ZoomSession copyWith({CardKey? card, CardKey? variant, FaceSide? face}) =>
      ZoomSession(
        mode: mode,
        card: card ?? this.card,
        variant: variant ?? this.variant,
        face: face ?? this.face,
      );

  @override
  List<Object?> get props => [mode, card, variant, face];
}
