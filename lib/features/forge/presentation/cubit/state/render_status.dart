import 'package:equatable/equatable.dart';

import '../../../domain/models/render_sample.dart';

/// Carte d'exemple de l'onglet Rendu (FT-060).
sealed class RenderSampleState extends Equatable {
  const RenderSampleState();

  @override
  List<Object?> get props => const [];
}

/// Pas de decklist, ou decklist modifiée depuis la dernière résolution.
class RenderSampleNone extends RenderSampleState {
  const RenderSampleNone();
}

class RenderSampleLoading extends RenderSampleState {
  const RenderSampleLoading();
}

class RenderSampleReady extends RenderSampleState {
  const RenderSampleReady(this.sample);

  final RenderSample sample;

  @override
  List<Object?> get props => [sample];
}

/// Aucune carte retenue, ou Scryfall en échec.
class RenderSampleFailed extends RenderSampleState {
  const RenderSampleFailed(this.reason);

  final String reason;

  @override
  List<Object?> get props => [reason];
}

/// Planche couleur (FT-060) : suite du dernier appui, comme la planche de
/// calibrage (FT-057).
sealed class ColorSheetStatus extends Equatable {
  const ColorSheetStatus();

  @override
  List<Object?> get props => const [];
}

class ColorSheetRunning extends ColorSheetStatus {
  const ColorSheetRunning({this.upscaling = false, this.scales = '×2, ×4'});

  /// FT-061 : la carte d'exemple passe par le moteur (×2 puis ×4).
  final bool upscaling;

  /// FT-067 : facteurs calculés, pour la légende (`×2` seul sur A3).
  final String scales;

  @override
  List<Object?> get props => [upscaling, scales];
}

class ColorSheetReady extends ColorSheetStatus {
  const ColorSheetReady(this.path);

  final String path;

  @override
  List<Object?> get props => [path];
}

class ColorSheetFailed extends ColorSheetStatus {
  const ColorSheetFailed(this.reason);

  final String reason;

  @override
  List<Object?> get props => [reason];
}

/// Planche de calibrage (FT-057) : suite du dernier appui sur le bouton.
/// `null` tant qu'il n'a jamais été pressé.
sealed class CalibrationStatus extends Equatable {
  const CalibrationStatus();

  @override
  List<Object?> get props => const [];
}

/// Le PDF s'écrit.
class CalibrationRunning extends CalibrationStatus {
  const CalibrationRunning();
}

/// Écrit à [path], puis ouvert (desktop) ou partagé (mobile).
class CalibrationReady extends CalibrationStatus {
  const CalibrationReady(this.path);

  final String path;

  @override
  List<Object?> get props => [path];
}

/// Écriture impossible : rien n'a été ouvert ni partagé.
class CalibrationFailed extends CalibrationStatus {
  const CalibrationFailed(this.reason);

  final String reason;

  @override
  List<Object?> get props => [reason];
}
