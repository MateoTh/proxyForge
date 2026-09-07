import 'package:flutter/foundation.dart';

import '../domain/models/forge_failure.dart';
import '../domain/models/forge_settings.dart';
import '../domain/pipeline/forge_event.dart';
import 'cubit/forge_state.dart';

const String _nbsp = ' ';

/// `412 Mo` sous 1 Go (entier), sinon `1,3 Go` (une décimale, virgule).
/// Unités décimales comme le script (`/1e6`). Espace insécable.
String formatBytes(int bytes) {
  if (bytes < 1000000000) {
    return '${(bytes / 1000000).round()}${_nbsp}Mo';
  }
  final go = (bytes / 1000000000).toStringAsFixed(1).replaceAll('.', ',');
  return '$go${_nbsp}Go';
}

/// `(PMID) 122p`, ou le nom pour un identifiant par nom.
String notFoundChip(NotFoundCard card) {
  final set = card.setCode;
  final number = card.number;
  if (set != null && number != null) return '(${set.toUpperCase()}) $number';
  return card.name;
}

String parseDetail(int lineCount, int cardCount) =>
    '$lineCount lignes, $cardCount cartes';

String resolveDetail(int uniqueCount, int batchIndex, int batchCount) =>
    '$uniqueCount cartes uniques, lot $batchIndex/$batchCount';

String downloadDetail(int done, int total, int cacheHits) =>
    '$done / $total images ($cacheHits depuis le cache)';

String upscaleDetail(String model, Scale scale) => '$model, ${scale.label}';

/// « ×2 · upscayl-standard-4x » ; sans modèle : « ×2 ».
String settingsSummary(ForgeSettings settings) {
  final model = settings.model;
  return model == null
      ? settings.scale.label
      : '${settings.scale.label} · $model';
}

/// Nom affiché dans le résumé de run. « Decklist collée » est une copy
/// arbitrée (absente de la maquette).
String inputDisplayName(DecklistInput input) => switch (input) {
  FileDecklist(:final name) => name,
  PastedDecklist() => 'Decklist collée',
  NoDecklist() => '',
};

String stepTitle(ForgeStep step) => switch (step) {
  ForgeStep.parse => 'Parsing de la decklist',
  ForgeStep.resolve => 'Résolution Scryfall',
  ForgeStep.download => 'Téléchargement',
  ForgeStep.upscale => 'Upscale',
  ForgeStep.zip => 'Construction du ZIP',
};

String revealLabel(TargetPlatform platform) =>
    platform == TargetPlatform.windows
    ? 'Révéler dans l’Explorateur'
    : 'Révéler dans le Finder';

String failureTitle(ForgeFailure failure) => switch (failure) {
  ScryfallUnreachable() => 'Scryfall injoignable',
  NoCardRecognized() => 'Aucune carte reconnue',
  PipelineUnavailable() => 'Pipeline indisponible',
};

String failureBody(ForgeFailure failure) => switch (failure) {
  ScryfallUnreachable(:final attempts, :final timeoutSeconds) =>
    'api.scryfall.com n’a pas répondu après $attempts tentatives '
        '(délai $timeoutSeconds s). Vérifiez la connexion réseau, puis '
        'relancez.',
  NoCardRecognized(:final lineCount) =>
    'Aucune des $lineCount lignes lues ne correspond au format attendu '
        '« 1 Nom de la carte (EXT) 123 ». Rien n’a été envoyé à '
        'Scryfall.',
  PipelineUnavailable() =>
    'Cette version ne sait pas encore résoudre, télécharger ni zipper.',
};
