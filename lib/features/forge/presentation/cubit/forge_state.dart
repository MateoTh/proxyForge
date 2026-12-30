import 'package:equatable/equatable.dart';

import '../../domain/models/cache_stats.dart';
import '../../domain/models/forge_failure.dart';
import '../../domain/models/forge_settings.dart';
import '../../domain/models/engine_status.dart';
import 'deck_transfer_state.dart';
import 'state/decklist_input.dart';
import 'state/run_progress.dart';
import 'state/card_search_state.dart';
import 'state/copy_art.dart';
import 'state/preview_state.dart';
import 'state/render_status.dart';
import 'state/layout_editor_state.dart';

export 'deck_transfer_state.dart';
export 'state/decklist_input.dart';
export 'state/run_progress.dart';
export 'state/preview_card.dart';
export 'state/crop_session.dart';
export 'state/preview_token.dart';
export 'state/card_search_state.dart';
export 'state/copy_art.dart';
export 'state/mpc_section.dart';
export 'state/zoom_session.dart';
export 'state/preview_state.dart';
export 'state/preview_undo.dart';
export 'state/render_status.dart';
export 'state/layout_editor_state.dart';

enum ForgePhase { idle, running, done, failed, preview }

/// Sentinelle des `copyWith` : « paramètre non fourni », distinct de `null`.
const Object _unset = Object();

class ForgeState extends Equatable {
  const ForgeState({
    required this.settings,
    this.phase = ForgePhase.idle,
    this.input = const NoDecklist(),
    this.engine = const EngineDetecting(),
    this.cache,
    this.settingsOpen = false,
    this.summary,
    this.steps = const [],
    this.outcome,
    this.warnings = const ForgeWarnings(),
    this.failure,
    this.preview,
    this.calibration,
    this.renderSample = const RenderSampleNone(),
    this.colorSheet,
    this.run = const RunProgress(),
    this.changedArtworks = 0,
    this.deckImport,
    this.importNotice,
    this.deckExport,
    this.deckTransfer = false,
    this.collapsed = const {},
    this.layoutEditor,
    this.layoutUndo,
    this.cutFileNotice,
    this.cardSearch = const CardSearchState(),
    this.cardAdded,
  });

  /// FT-140 : le champ de recherche de l'accueil et sa liste.
  final CardSearchState cardSearch;

  /// FT-140 : la carte ajoutée à l'instant ; `null` : ni mise en évidence ni
  /// message.
  final CardAdded? cardAdded;

  /// FT-137 L3 : toast après l'export du fichier de coupe ; `null` : aucun.
  final CutFileNotice? cutFileNotice;

  /// FT-137 : identifiant de la perso ouverte dans l'éditeur plein écran
  /// (desktop, web large) ; `null` : éditeur fermé.
  final String? layoutEditor;

  /// FT-137 : perso supprimée, en attente du toast « Annuler ».
  final LayoutUndo? layoutUndo;

  /// FT-123 : catégories repliées du panneau ; retenues jusqu'à la
  /// fermeture de l'app, jamais enregistrées.
  final Set<ArtCategory> collapsed;

  /// FT-121 : export et import d'un deck `.zip` disponibles (desktop, web) ;
  /// sans eux (mobile), « Copier la decklist » reste un bouton.
  final bool deckTransfer;

  /// FT-121 : import d'un deck `.zip` en cours ou refusé, à l'accueil.
  final DeckImportStatus? deckImport;

  /// FT-121 : bandeau de l'Aperçu après un import réussi.
  final DeckImportNotice? importNotice;

  /// FT-121 : export du deck (en cours, fait, refusé).
  final DeckExportStatus? deckExport;

  /// Artworks changés à l'Aperçu d'où la forge est partie (FT-097) ; 0
  /// depuis le Repos.
  final int changedArtworks;

  /// Avancement du run en cours (FT-096) ; vide hors run.
  final RunProgress run;

  final ForgePhase phase;
  final DecklistInput input;
  final ForgeSettings settings;
  final EngineStatus engine;
  final CacheStats? cache;
  final bool settingsOpen;
  final RunSummary? summary;
  final List<StepProgress> steps;
  final ForgeOutcome? outcome;
  final ForgeWarnings warnings;
  final ForgeFailure? failure;

  /// Non nul en phase `preview`.
  final PreviewState? preview;

  /// Planche de calibrage (FT-057) ; `null` tant qu'aucune n'a été demandée.
  final CalibrationStatus? calibration;

  /// Carte d'exemple de l'onglet Rendu (FT-060).
  final RenderSampleState renderSample;

  /// Planche couleur (FT-060) ; `null` tant qu'aucune n'a été demandée.
  final ColorSheetStatus? colorSheet;

  bool get hasDecklist => (input.text ?? '').trim().isNotEmpty;

  /// « Forger » : decklist non vide, pas de run en cours, et le moteur
  /// d'upscale prêt ou « Continuer sans upscale » accepté.
  bool get canForge =>
      hasDecklist &&
      phase != ForgePhase.running &&
      (engine is EngineReady || settings.skipUpscale);

  /// FT-129 : le logo de la barre ramène à l'accueil — en Aperçu (hors
  /// grande carte et cadrage) et à Terminé ; jamais à l'accueil ni pendant
  /// un run.
  bool get canGoHome => switch (phase) {
    ForgePhase.preview => preview?.zoom == null && preview?.crop == null,
    ForgePhase.done => true,
    ForgePhase.idle || ForgePhase.failed || ForgePhase.running => false,
  };

  ForgeState copyWith({
    ForgePhase? phase,
    DecklistInput? input,
    ForgeSettings? settings,
    EngineStatus? engine,
    Object? cache = _unset,
    bool? settingsOpen,
    Object? summary = _unset,
    List<StepProgress>? steps,
    Object? outcome = _unset,
    ForgeWarnings? warnings,
    Object? failure = _unset,
    Object? preview = _unset,
    Object? calibration = _unset,
    RenderSampleState? renderSample,
    Object? colorSheet = _unset,
    RunProgress? run,
    int? changedArtworks,
    Object? deckImport = _unset,
    Object? importNotice = _unset,
    Object? deckExport = _unset,
    Set<ArtCategory>? collapsed,
    Object? layoutEditor = _unset,
    Object? layoutUndo = _unset,
    Object? cutFileNotice = _unset,
    CardSearchState? cardSearch,
    Object? cardAdded = _unset,
  }) {
    return ForgeState(
      cardSearch: cardSearch ?? this.cardSearch,
      cardAdded: cardAdded == _unset ? this.cardAdded : cardAdded as CardAdded?,
      cutFileNotice: cutFileNotice == _unset
          ? this.cutFileNotice
          : cutFileNotice as CutFileNotice?,
      layoutEditor: layoutEditor == _unset
          ? this.layoutEditor
          : layoutEditor as String?,
      layoutUndo: layoutUndo == _unset
          ? this.layoutUndo
          : layoutUndo as LayoutUndo?,
      collapsed: collapsed ?? this.collapsed,
      deckImport: deckImport == _unset
          ? this.deckImport
          : deckImport as DeckImportStatus?,
      importNotice: importNotice == _unset
          ? this.importNotice
          : importNotice as DeckImportNotice?,
      deckExport: deckExport == _unset
          ? this.deckExport
          : deckExport as DeckExportStatus?,
      deckTransfer: deckTransfer,
      run: run ?? this.run,
      changedArtworks: changedArtworks ?? this.changedArtworks,
      phase: phase ?? this.phase,
      input: input ?? this.input,
      settings: settings ?? this.settings,
      engine: engine ?? this.engine,
      cache: cache == _unset ? this.cache : cache as CacheStats?,
      settingsOpen: settingsOpen ?? this.settingsOpen,
      summary: summary == _unset ? this.summary : summary as RunSummary?,
      steps: steps ?? this.steps,
      outcome: outcome == _unset ? this.outcome : outcome as ForgeOutcome?,
      warnings: warnings ?? this.warnings,
      failure: failure == _unset ? this.failure : failure as ForgeFailure?,
      preview: preview == _unset ? this.preview : preview as PreviewState?,
      calibration: calibration == _unset
          ? this.calibration
          : calibration as CalibrationStatus?,
      renderSample: renderSample ?? this.renderSample,
      colorSheet: colorSheet == _unset
          ? this.colorSheet
          : colorSheet as ColorSheetStatus?,
    );
  }

  @override
  List<Object?> get props => [
    phase,
    input,
    settings,
    engine,
    cache,
    settingsOpen,
    summary,
    steps,
    outcome,
    warnings,
    failure,
    preview,
    calibration,
    renderSample,
    colorSheet,
    run,
    changedArtworks,
    deckImport,
    importNotice,
    deckExport,
    deckTransfer,
    collapsed,
    layoutEditor,
    layoutUndo,
    cutFileNotice,
    cardSearch,
    cardAdded,
  ];
}
