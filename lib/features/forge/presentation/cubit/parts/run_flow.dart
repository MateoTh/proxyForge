part of '../forge_cubit.dart';

/// La forge : lancement, projection des `ForgeEvent`, temps restant, sorties.
mixin _RunFlow on _ForgeCubitBase {
  /// FT-109 : début de la phase estimée (premier événement d'upscale ou de
  /// mélange) ; [_etaBlend] dit laquelle.
  DateTime? _etaStart;

  bool _etaBlend = false;

  /// FT-109 : temps restant par moyenne cumulée depuis [_etaStart] ;
  /// « Estimation… » tant que moins de 2 images sont faites et que 20 s ne
  /// sont pas passées.
  StepEta _eta({
    required bool blend,
    required int done,
    required double work,
    required int total,
  }) {
    final t = _now();
    if (_etaStart == null || _etaBlend != blend) {
      _etaStart = t;
      _etaBlend = blend;
    }
    final elapsed = t.difference(_etaStart!);
    if ((done < 2 && elapsed < const Duration(seconds: 20)) ||
        work <= 0 ||
        elapsed <= Duration.zero) {
      return const StepEta();
    }
    final left = (total - work).clamp(0, total) * elapsed.inMicroseconds / work;
    return StepEta(Duration(microseconds: left.round()));
  }

  // --- Run ----------------------------------------------------------------

  Future<void> forge() async {
    if (!state.canForge) return;
    await _run?.cancel();
    final request = ForgeRequest(
      text: state.input.text!,
      settings: state.settings,
      baseName: state.input.baseName,
      engine: state.engine,
      game: _game,
      sheetTexts: strings.sheetTexts,
    );
    // FT-097 : la phrase « N artworks changés » de Terminé.
    final changed = state.preview?.modifiedCount ?? 0;
    emit(
      state.copyWith(
        phase: ForgePhase.running,
        // FT-121 : l'export et l'avis d'import de l'Aperçu se referment.
        deckExport: null,
        importNotice: null,
        changedArtworks: changed,
        settingsOpen: false,
        preview: null,
        summary: null,
        outcome: null,
        failure: null,
        warnings: const ForgeWarnings(),
        run: const RunProgress(),
        steps: [
          for (final step in ForgeStep.values)
            StepProgress(step: step, status: StepStatus.todo),
        ],
      ),
    );
    _run = _pipeline.run(request).listen(_onEvent);
  }

  /// Le PDF est écrit : Terminé (FT-095, seule sortie).
  void _outputArrived(ForgeOutcome outcome) {
    _run = null;
    unawaited(_refreshCache());
    emit(
      state.copyWith(
        phase: ForgePhase.done,
        outcome: outcome,
        steps: _step(ForgeStep.pdf, StepStatus.done, detail: ''),
      ),
    );
  }

  Future<void> openPdf() => openPdfAt(0);

  /// Ouvre le PDF de rang [index] (FT-054 : un run peut en écrire deux).
  Future<void> openPdfAt(int index) async {
    final pdfs = state.outcome?.pdfs ?? const [];
    if (index >= pdfs.length) return;
    final pdf = pdfs[index];
    if (pdf.pageCount == 0) return;
    await _fileRevealer.open(pdf.path);
  }

  // --- Partage (EN-001, mobile) ---------------------------------------------

  /// Partage les PDF produits — les deux ensemble quand le plan a été scindé
  /// (FT-054) ; rien sans PDF ni sans port (desktop).
  Future<void> sharePdf() async {
    final sharer = _sharer;
    final paths = [
      for (final pdf in state.outcome?.pdfs ?? const <PdfOutcome>[])
        if (pdf.pageCount > 0) pdf.path,
    ];
    if (sharer == null || paths.isEmpty) return;
    await sharer.shareFiles(paths);
  }

  /// FT-086 : remet chaque PDF qui a des pages au révélateur, dans l'ordre du
  /// résultat (recto-verso puis recto, FT-054) — sur le web, un
  /// téléchargement. Ne passe jamais par le partageur.
  Future<void> downloadPdfs() async {
    for (final pdf in state.outcome?.pdfs ?? const <PdfOutcome>[]) {
      if (pdf.pageCount > 0) await _fileRevealer.reveal(pdf.path);
    }
  }

  /// Partage la decklist courante — celle réécrite par les choix d'impression
  /// de l'Aperçu ; rien à vide ni sans port (desktop).
  Future<void> shareDecklist() async {
    final sharer = _sharer;
    final text = state.input.text;
    if (sharer == null || text == null || text.trim().isEmpty) return;
    await sharer.shareText(text);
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
              detail: strings.parseDetail(lineCount, cardCount),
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
              detail: strings.resolveDetail(
                uniqueCount,
                batchIndex,
                batchCount,
              ),
              fraction: batchIndex / batchCount,
            ),
            run: state.run.copyWith(fraction: batchIndex / batchCount),
          ),
        );
      case ResolveCompleted(
        :final notFound,
        :final found,
        :final mpcUnavailable,
      ):
        emit(
          state.copyWith(
            warnings: state.warnings.copyWith(
              notFound: notFound,
              mpcUnavailable: mpcUnavailable,
            ),
            steps: _step(ForgeStep.resolve, StepStatus.done),
            run: state.run.copyWith(found: found, fraction: null),
          ),
        );
      case DownloadStarted(:final names):
        // FT-096 : la grille de l'écran En cours.
        emit(
          state.copyWith(
            run: state.run.copyWith(
              images: [for (final name in names) RunImage(name: name)],
              imageCount: names.length,
              done: 0,
              total: names.length,
              fraction: 0.0,
            ),
          ),
        );
      case DownloadProgress(
        :final done,
        :final total,
        :final cacheHits,
        :final path,
      ):
        emit(
          state.copyWith(
            steps: _step(
              ForgeStep.download,
              done >= total ? StepStatus.done : StepStatus.active,
              detail: strings.downloadDetail(done, total, cacheHits),
              fraction: total == 0 ? 1 : done / total,
            ),
            run: state.run.copyWith(
              images: [
                for (final (i, image) in state.run.images.indexed)
                  i == done - 1 ? image.copyWith(path: path) : image,
              ],
              done: done,
              total: total,
              fraction: total == 0 ? 1.0 : done / total,
              cacheHits: cacheHits,
              imageCount: total,
            ),
          ),
        );
      case UpscaleStarted(
        :final model,
        :final scale,
        :final reused,
        :final ready,
      ):
        _reused = reused;
        _etaStart = null;
        _etaBlend = false;
        final count = _imageTotal;
        emit(
          state.copyWith(
            steps: _step(
              ForgeStep.upscale,
              StepStatus.active,
              detail: upscaleDetail(model, scale),
            ),
            run: _ready(ready).copyWith(
              done: reused,
              total: count,
              fraction: count == 0 ? null : reused / count,
            ),
          ),
        );
      case UpscaleImagesReady(:final indexes):
        emit(state.copyWith(run: _ready(indexes)));
      case UpscaleProgress(:final done, :final total, :final fraction):
        // FT-096 : le compteur de l'écran En cours compte toutes les images,
        // cache compris ; sa barre avance aussi dans l'image en cours.
        final all = _reused + total;
        final finished = _reused + done;
        // FT-014 : compteur de la carte en cours, barre **par carte**.
        emit(
          state.copyWith(
            run: state.run.copyWith(
              done: finished,
              total: all,
              fraction: all == 0
                  ? 1.0
                  : ((finished + fraction) / all).clamp(0.0, 1.0),
            ),
            steps: _step(
              ForgeStep.upscale,
              StepStatus.active,
              detail: upscaleProgressDetail(
                state.settings.model ?? '',
                state.settings.scale,
                done,
                total,
              ),
              fraction: fraction,
              eta: _eta(
                blend: false,
                done: done,
                work: done + fraction,
                total: total,
              ),
            ),
          ),
        );
      case UpscaleCompleted():
        final count = _imageTotal;
        emit(
          state.copyWith(
            steps: _step(ForgeStep.upscale, StepStatus.done),
            run: _allReady().copyWith(done: count, total: count, fraction: 1.0),
          ),
        );
      case BlendProgress(:final done, :final total, :final percent):
        // FT-069 : l'étape 4 reprend pendant le mélange de l'illustration.
        final model = state.settings.model ?? '';
        final scale = state.settings.scale;
        emit(
          state.copyWith(
            run: state.run.copyWith(
              done: done,
              total: total,
              fraction: total == 0 ? 1.0 : done / total,
              blendPercent: percent,
            ),
            steps: done >= total
                ? _step(
                    ForgeStep.upscale,
                    StepStatus.done,
                    detail: strings.blendDetail(model, scale, percent),
                    fraction: 1,
                  )
                : _step(
                    ForgeStep.upscale,
                    StepStatus.active,
                    detail: strings.blendDetail(
                      model,
                      scale,
                      percent,
                      done: done,
                      total: total,
                    ),
                    fraction: total == 0 ? 1 : done / total,
                    eta: _eta(
                      blend: true,
                      done: done,
                      work: done.toDouble(),
                      total: total,
                    ),
                  ),
          ),
        );
      case UpscaleSkipped(:final reason):
        emit(
          state.copyWith(
            warnings: state.warnings.copyWith(upscaleSkipped: reason),
            steps: _step(ForgeStep.upscale, StepStatus.skipped, detail: ''),
            run: _allReady(),
          ),
        );
      case PdfStarted():
        emit(
          state.copyWith(
            steps: _step(ForgeStep.pdf, StepStatus.active, detail: ''),
            run: state.run.copyWith(fraction: null),
          ),
        );
      case PdfProgress(:final done, :final total):
        emit(
          state.copyWith(
            run: state.run.copyWith(
              done: done,
              total: total,
              fraction: total == 0 ? 1.0 : done / total,
            ),
            steps: _step(
              ForgeStep.pdf,
              StepStatus.active,
              detail: strings.pdfDetail(done, total),
              fraction: total == 0 ? 1 : done / total,
            ),
          ),
        );
      case PdfCompleted(:final documents, :final fill):
        if (fill != null && fill.free > 0) {
          emit(
            state.copyWith(warnings: state.warnings.copyWith(sheetFill: fill)),
          );
        }
        _outputArrived(
          ForgeOutcome(
            // FT-054 : un fichier, ou le recto-verso puis le recto.
            pdfs: [
              for (final pdf in documents)
                PdfOutcome(
                  path: pdf.path,
                  pageCount: pdf.pageCount,
                  bytes: pdf.bytes,
                  paper: state.settings.print.paper.label,
                  duplexPages: pdf.duplexPages,
                  kind: pdf.kind,
                  // FT-046 : les vignettes mobiles se rendent depuis le plan.
                  plan: pdf.plan,
                ),
            ],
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

  /// FT-096 : images reprises du cache d'upscale, comptées avec celles du
  /// moteur dans le compteur de l'écran En cours.
  int _reused = 0;

  /// Images du run : la grille si elle est connue, sinon le total du
  /// téléchargement.
  int get _imageTotal => state.run.images.isNotEmpty
      ? state.run.images.length
      : state.run.imageCount;

  RunProgress _ready(Set<int> indexes) => state.run.copyWith(
    images: [
      for (final (i, image) in state.run.images.indexed)
        indexes.contains(i) ? image.copyWith(ready: true) : image,
    ],
  );

  RunProgress _allReady() => state.run.copyWith(
    images: [for (final image in state.run.images) image.copyWith(ready: true)],
  );

  /// Copie des étapes avec une étape mise à jour. `detail` absent = conservé,
  /// `fraction` absent = effacé (une étape terminée n'a plus de barre).
  List<StepProgress> _step(
    ForgeStep step,
    StepStatus status, {
    String? detail,
    double? fraction,
    StepEta? eta,
  }) {
    return [
      for (final s in state.steps)
        if (s.step == step)
          StepProgress(
            step: step,
            status: status,
            detail: detail ?? s.detail,
            fraction: fraction,
            eta: eta,
          )
        else
          s,
    ];
  }

  // --- Terminé ------------------------------------------------------------

  Future<void> reveal() async {
    final path = state.outcome?.revealPath;
    if (path == null) return;
    await _fileRevealer.reveal(path);
  }

  /// Même carte d'erreur que le pipeline (FT-003 / FT-007).
  @override
  ForgeFailure _mapSourceError(SourceError e) => switch (e) {
    SourceNetworkError(:final attempts, :final timeoutSeconds) =>
      SourceUnreachable(
        attempts: attempts,
        timeoutSeconds: timeoutSeconds,
        source: _game.sourceName,
        host: _game.sourceHost,
      ),
    SourceRejected() => SourceUnreachable(
      attempts: 1,
      timeoutSeconds: 30,
      source: _game.sourceName,
      host: _game.sourceHost,
    ),
  };
}
