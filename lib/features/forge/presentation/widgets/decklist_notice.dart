import '../../../../l10n/app_strings.dart';

import 'package:flutter/material.dart';

import '../../domain/models/engine_status.dart';
import '../cubit/forge_state.dart';
import '../forge_keys.dart';
import '../formats.dart';
import '../theme/forge_colors.dart';
import 'inline_notice.dart';

/// FT-092, FT-107 : message sous la carte decklist de l'accueil desktop. Un
/// seul à la fois : lignes non reconnues, puis upscale désactivé (« Ne pas
/// upscaler » coché, avec « Réactiver »), puis moteur indisponible. « Aucune
/// carte reconnue » est sur la ligne d'état de la carte.
Widget? desktopDecklistNotice({
  required ForgeColors colors,
  required AppStrings strings,
  required ForgeState state,
  required DecklistDraft draft,
  required VoidCallback onContinueWithoutUpscale,
  required VoidCallback onReactivateUpscale,
}) {
  final c = colors;
  if (draft.noCardRecognized) return null;
  final lines = strings.unrecognizedNotice(draft.unrecognized);
  if (lines != null) {
    return InlineNotice(
      key: ForgeKeys.decklistNotice,
      color: c.wa,
      lead: lines.lead,
      detail: lines.detail,
    );
  }
  if (state.settings.skipUpscale) {
    return InlineNotice(
      key: ForgeKeys.upscaleOffNotice,
      color: c.wa,
      lead: strings.upscaleOffLabel,
      action: strings.reactivateUpscaleLabel,
      onAction: onReactivateUpscale,
    );
  }
  if (state.engine is EngineUnavailable) {
    return InlineNotice(
      key: ForgeKeys.engineNotice,
      color: c.wa,
      lead: strings.engineUnavailableLabel,
      action: strings.continueWithoutUpscaleLabel,
      onAction: onContinueWithoutUpscale,
    );
  }
  return null;
}
