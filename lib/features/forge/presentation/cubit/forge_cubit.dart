import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/models/forge_settings.dart';
import '../../domain/models/upscayl_status.dart';
import '../../domain/pipeline/forge_event.dart';
import '../../domain/pipeline/forge_request.dart';
import '../../domain/ports/cache_inspector.dart';
import '../../domain/ports/file_revealer.dart';
import '../../domain/ports/forge_pipeline.dart';
import '../../domain/ports/pickers.dart';
import '../../domain/ports/upscayl_locator.dart';
import '../formats.dart';
import 'forge_state.dart';

/// Modèle retenu par défaut s'il est proposé par l'installation détectée.
const String _preferredModel = 'upscayl-standard-4x';

/// Pilote l'écran unique. Délègue tout le travail aux ports ; ne contient
/// aucune règle de pipeline — il **projette** les `ForgeEvent` en état UI.
class ForgeCubit extends Cubit<ForgeState> {
  ForgeCubit({
    required this._pipeline,
    required this._upscaylLocator,
    required this._cacheInspector,
    required this._fileRevealer,
    required this._decklistPicker,
    required this._pathPicker,
    required ForgeSettings initialSettings,
  }) : super(ForgeState(settings: initialSettings));

  final ForgePipeline _pipeline;
  final UpscaylLocator _upscaylLocator;
  final CacheInspector _cacheInspector;
  final FileRevealer _fileRevealer;
  final DecklistPicker _decklistPicker;
  final PathPicker _pathPicker;

  StreamSubscription<ForgeEvent>? _run;

  /// Détection Upscayl + état du cache.
  Future<void> start() async {
    final upscayl = await _upscaylLocator.detect(
      override: state.settings.upscaylOverride,
    );
    final cache = await _cacheInspector.stats();
    if (isClosed) return;
    emit(
      state.copyWith(
        upscayl: upscayl,
        cache: cache,
        settings: state.settings.copyWith(model: _defaultModel(upscayl)),
      ),
    );
  }

  String? _defaultModel(UpscaylStatus status) {
    if (status is! UpscaylDetected) return null;
    final current = state.settings.model;
    if (current != null && status.models.contains(current)) return current;
    if (status.models.contains(_preferredModel)) return _preferredModel;
    return status.models.firstOrNull;
  }

  // --- Saisie -------------------------------------------------------------

  void pasteText(String text) {
    emit(
      state.copyWith(
        input: text.trim().isEmpty ? const NoDecklist() : PastedDecklist(text),
      ),
    );
  }

  void loadFile({required String name, required String text}) {
    emit(
      state.copyWith(
        input: FileDecklist(name: name, text: text),
      ),
    );
  }

  Future<void> pickFile() async {
    final picked = await _decklistPicker.pick();
    if (picked == null || isClosed) return;
    loadFile(name: picked.name, text: picked.text);
  }

  void setScale(Scale scale) =>
      emit(state.copyWith(settings: state.settings.copyWith(scale: scale)));

  void setModel(String? model) =>
      emit(state.copyWith(settings: state.settings.copyWith(model: model)));

  void continueWithoutUpscale() => emit(
    state.copyWith(settings: state.settings.copyWith(skipUpscale: true)),
  );

  // --- Run ----------------------------------------------------------------

  Future<void> forge() async {
    if (!state.canForge) return;
    await _run?.cancel();
    final request = ForgeRequest(
      text: state.input.text!,
      settings: state.settings,
      zipBaseName: state.input.zipBaseName,
      upscayl: state.upscayl,
    );
    emit(
      state.copyWith(
        phase: ForgePhase.running,
        settingsOpen: false,
        summary: null,
        outcome: null,
        failure: null,
        warnings: const ForgeWarnings(),
        steps: [
          for (final step in ForgeStep.values)
            StepProgress(step: step, status: StepStatus.todo),
        ],
      ),
    );
    _run = _pipeline.run(request).listen(_onEvent);
  }

  Future<void> retry() => forge();

  Future<void> cancel() async {
    await _run?.cancel();
    _run = null;
    emit(
      state.copyWith(
        phase: ForgePhase.idle,
        summary: null,
        steps: const [],
        warnings: const ForgeWarnings(),
      ),
    );
  }

  void _onEvent(ForgeEvent event) {
    if (state.phase != ForgePhase.running) return;
    switch (event) {
      case ParseCompleted(
        :final lineCount,
        :final cardCount,
        :final unrecognized,
      ):
        emit(
          state.copyWith(
            summary: RunSummary(lineCount: lineCount, cardCount: cardCount),
            warnings: state.warnings.copyWith(unrecognized: unrecognized),
            steps: _step(
              ForgeStep.parse,
              StepStatus.done,
              detail: parseDetail(lineCount, cardCount),
            ),
          ),
        );
      case ResolveProgress(
        :final uniqueCount,
        :final batchIndex,
        :final batchCount,
      ):
        emit(
          state.copyWith(
            steps: _step(
              ForgeStep.resolve,
              StepStatus.active,
              detail: resolveDetail(uniqueCount, batchIndex, batchCount),
              fraction: batchIndex / batchCount,
            ),
          ),
        );
      case ResolveCompleted(:final notFound):
        emit(
          state.copyWith(
            warnings: state.warnings.copyWith(notFound: notFound),
            steps: _step(ForgeStep.resolve, StepStatus.done),
          ),
        );
      case DownloadProgress(:final done, :final total, :final cacheHits):
        emit(
          state.copyWith(
            steps: _step(
              ForgeStep.download,
              done >= total ? StepStatus.done : StepStatus.active,
              detail: downloadDetail(done, total, cacheHits),
              fraction: total == 0 ? 1 : done / total,
            ),
          ),
        );
      case UpscaleStarted(:final model, :final scale):
        emit(
          state.copyWith(
            steps: _step(
              ForgeStep.upscale,
              StepStatus.active,
              detail: upscaleDetail(model, scale),
            ),
          ),
        );
      case UpscaleCompleted():
        emit(state.copyWith(steps: _step(ForgeStep.upscale, StepStatus.done)));
      case UpscaleSkipped(:final reason):
        emit(
          state.copyWith(
            warnings: state.warnings.copyWith(upscaleSkipped: reason),
            steps: _step(ForgeStep.upscale, StepStatus.skipped, detail: ''),
          ),
        );
      case ZipStarted():
        emit(state.copyWith(steps: _step(ForgeStep.zip, StepStatus.active)));
      case ZipCompleted(:final path, :final fileCount, :final bytes):
        _run = null;
        unawaited(_refreshCache());
        emit(
          state.copyWith(
            phase: ForgePhase.done,
            outcome: ForgeOutcome(
              zipPath: path,
              fileCount: fileCount,
              bytes: bytes,
            ),
            steps: _step(ForgeStep.zip, StepStatus.done),
          ),
        );
      case Failed(:final failure):
        _run = null;
        unawaited(_refreshCache());
        emit(
          state.copyWith(
            phase: ForgePhase.failed,
            failure: failure,
            steps: const [],
            summary: null,
          ),
        );
    }
  }

  /// Copie des étapes avec une étape mise à jour. `detail` absent = conservé,
  /// `fraction` absent = effacé (une étape terminée n'a plus de barre).
  List<StepProgress> _step(
    ForgeStep step,
    StepStatus status, {
    String? detail,
    double? fraction,
  }) {
    return [
      for (final s in state.steps)
        if (s.step == step)
          StepProgress(
            step: step,
            status: status,
            detail: detail ?? s.detail,
            fraction: fraction,
          )
        else
          s,
    ];
  }

  /// Le panneau Réglages affiche l'état du cache : on le relit après chaque
  /// run, qui a pu y ajouter des images.
  Future<void> _refreshCache() async {
    final stats = await _cacheInspector.stats();
    if (isClosed) return;
    emit(state.copyWith(cache: stats));
  }

  // --- Terminé ------------------------------------------------------------

  Future<void> reveal() async {
    final outcome = state.outcome;
    if (outcome == null) return;
    await _fileRevealer.reveal(outcome.zipPath);
  }

  void newDecklist() {
    emit(
      state.copyWith(
        phase: ForgePhase.idle,
        input: const NoDecklist(),
        summary: null,
        steps: const [],
        outcome: null,
        warnings: const ForgeWarnings(),
        failure: null,
      ),
    );
  }

  // --- Réglages -----------------------------------------------------------

  void openSettings() {
    if (state.phase == ForgePhase.running) return;
    emit(state.copyWith(settingsOpen: true));
  }

  void closeSettings() => emit(state.copyWith(settingsOpen: false));

  void setBackSuffix(String suffix) => emit(
    state.copyWith(settings: state.settings.copyWith(backSuffix: suffix)),
  );

  Future<void> clearCache() async {
    await _cacheInspector.clear();
    final stats = await _cacheInspector.stats();
    if (isClosed) return;
    emit(state.copyWith(cache: stats));
  }

  Future<void> chooseOutputDir() async {
    final dir = await _pathPicker.pickDirectory();
    if (dir == null || isClosed) return;
    emit(state.copyWith(settings: state.settings.copyWith(outputDir: dir)));
  }

  /// Désignation manuelle (`.app` ou binaire) : on enregistre l'override et
  /// on re-détecte, pour rafraîchir le statut et la liste des modèles.
  Future<void> chooseUpscaylManually() async {
    final path = await _pathPicker.pickFile();
    if (path == null || isClosed) return;
    final upscayl = await _upscaylLocator.detect(override: path);
    if (isClosed) return;
    emit(
      state.copyWith(
        upscayl: upscayl,
        settings: state.settings.copyWith(
          upscaylOverride: path,
          model: _defaultModel(upscayl),
        ),
      ),
    );
  }

  @override
  Future<void> close() async {
    await _run?.cancel();
    return super.close();
  }
}
