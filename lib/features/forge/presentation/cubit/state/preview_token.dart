import 'package:equatable/equatable.dart';

import '../../../domain/models/deck_entry.dart';
import '../../../domain/models/related_part.dart';
import '../forge_state.dart';
import 'preview_card.dart';

/// Segmenté de la section Jetons (maquette refs/jetons) : un jeton par
/// face, ou simple face.
enum TokenMode { single, duplex }

/// Une entrée du panneau « Choisir le dos » (FT-022) : le jeton, s'il est
/// le dos courant du recto ouvert, et le recto dont il est déjà le dos.
class BackChoice extends Equatable {
  const BackChoice({
    required this.token,
    required this.selected,
    this.busyWith,
  });

  final PreviewToken token;
  final bool selected;

  /// Nom du recto qui porte déjà ce jeton au dos ; `null` sinon.
  final String? busyWith;

  @override
  List<Object?> get props => [token, selected, busyWith];
}

/// Un jeton de l'Aperçu (FT-022) : la tuile, sa nature, et s'il s'imprime.
class PreviewToken extends Equatable {
  const PreviewToken({
    required this.card,
    required this.kind,
    required this.enabled,
    this.creators = const {},
  });

  final PreviewCard card;
  final CardKind kind;
  final bool enabled;

  /// Cartes qui créent ce jeton (FT-024) : l'appariement automatique ne met
  /// pas dos à dos deux jetons d'une même carte.
  final Set<CardKey> creators;

  CardKey get key => card.key;

  PreviewToken copyWith({PreviewCard? card, bool? enabled}) => PreviewToken(
    card: card ?? this.card,
    kind: kind,
    enabled: enabled ?? this.enabled,
    creators: creators,
  );

  @override
  List<Object?> get props => [card, kind, enabled, creators];
}
