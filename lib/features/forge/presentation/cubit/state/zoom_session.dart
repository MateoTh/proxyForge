import 'package:equatable/equatable.dart';

import '../../../domain/models/card_face.dart';
import '../../../domain/models/deck_entry.dart';

/// Mode de la vue grande carte (FT-084) : les tuiles de la grille, les
/// impressions de la bande, ou les images MPC Autofill montrées (FT-138).
enum ZoomMode { cards, printings, mpc }

/// Vue grande carte ouverte (FT-084) : la carte montrée (ou la carte ouverte
/// en mode impressions ou MPC), la variante ou l'image montrée, la face.
class ZoomSession extends Equatable {
  const ZoomSession({
    required this.mode,
    required this.card,
    this.variant,
    this.image,
    this.face = FaceSide.front,
  });

  final ZoomMode mode;
  final CardKey card;
  final CardKey? variant;

  /// Identifiant de l'image MPC montrée.
  final String? image;
  final FaceSide face;

  ZoomSession copyWith({
    CardKey? card,
    CardKey? variant,
    String? image,
    FaceSide? face,
  }) => ZoomSession(
    mode: mode,
    card: card ?? this.card,
    variant: variant ?? this.variant,
    image: image ?? this.image,
    face: face ?? this.face,
  );

  @override
  List<Object?> get props => [mode, card, variant, image, face];
}
