part of '../forge_cubit.dart';

/// Rendu : carte d'exemple et planche couleur (FT-060 à FT-063).
mixin _RenderOps on _ForgeCubitBase {
  /// Carte d'exemple de l'onglet Rendu : les cinq premières entrées de la
  /// decklist sont résolues d'un coup, la première carte non extra avec une
  /// face avant est retenue. Une résolution par decklist.
  Future<void> loadRenderSample() async {
    final input = state.input;
    final text = input.text;
    if (text == null || text.trim().isEmpty) return;
    if (_sampleInput == input && state.renderSample is! RenderSampleFailed) {
      return;
    }
    final entries = _parser.parse(text).entries.take(5).toList();
    if (entries.isEmpty) return;
    _sampleInput = input;
    emit(state.copyWith(renderSample: const RenderSampleLoading()));
    RenderSampleState next;
    try {
      final result = await _cardResolver.resolve(entries);
      next = const RenderSampleFailed('aucune carte');
      for (final e in entries) {
        final card = result.resolved[e.key];
        if (card == null || card.kind.isExtra) continue;
        final front = card.faces
            .where((f) => f.side == FaceSide.front)
            .firstOrNull;
        if (front == null) continue;
        next = RenderSampleReady(
          RenderSample(
            key: card.key,
            name: card.name,
            code: [
              if (card.set case final set?) set.toUpperCase(),
              ?card.number,
            ].join(' '),
            front: front,
            thumbnailUrl: card.thumbnailUrl,
            illustration: card.illustration,
          ),
        );
        break;
      }
    } on SourceError catch (e) {
      next = RenderSampleFailed('$e');
    }
    if (isClosed || _sampleInput != input) return;
    emit(state.copyWith(renderSample: next));
  }

  /// Planche couleur (FT-060) : la carte d'exemple imprimée avec chaque
  /// correction, écrite dans le dossier de sortie puis ouverte — même geste
  /// que la planche de calibrage (FT-057).
  Future<void> buildColorSheet() async {
    if (state.colorSheet is ColorSheetRunning) return;
    emit(state.copyWith(colorSheet: const ColorSheetRunning()));
    final path = joinOutputPath(
      state.settings.outputDir,
      PrintPlanner.colorSheetFileName,
    );
    try {
      await loadRenderSample();
      final sample = switch (state.renderSample) {
        RenderSampleReady(:final sample) => sample,
        RenderSampleFailed(:final reason) => throw StateError(reason),
        _ => throw StateError('aucune decklist'),
      };
      final image = await _imageCache.fetch(
        _game.cacheKey(sample.key),
        sample.front,
      );
      final rows = [
        ColorSheetRow('Sans', imagePath: image.path),
        ...await _sheetUpscales(sample, image.path),
      ];
      if (isClosed) return;
      emit(state.copyWith(colorSheet: const ColorSheetRunning()));
      await _pdfWriter.write(
        pdfPath: path,
        plan: PrintPlanner(format: _game.format, texts: strings.sheetTexts)
            .colorSheetPlan(
              state.settings.print,
              rows: rows,
              title: sample.title,
              model: state.settings.model ?? '—',
            ),
      );
    } on Object catch (e) {
      if (isClosed) return;
      emit(state.copyWith(colorSheet: ColorSheetFailed(_reason(e))));
      return;
    }
    if (isClosed) return;
    emit(state.copyWith(colorSheet: ColorSheetReady(path)));
    final sharer = _sharer;
    if (sharer != null) {
      await sharer.shareFiles([path]);
    } else {
      await _fileRevealer.open(path);
    }
  }

  /// Lignes `×2` et `×4` de la planche (FT-061) : upscales de la carte
  /// d'exemple, repris du cache ou calculés, ou la raison de leur absence.
  /// FT-067 : sur A3 / Tabloid, une seule ligne, au facteur du réglage
  /// `Échelle` — la case choisie ressemble alors au tirage.
  Future<List<ColorSheetRow>> _sheetUpscales(
    RenderSample sample,
    String rawPath,
  ) async {
    final settings = state.settings;
    final scales = [
      for (final s
          in settings.print.paper.half != null
              ? [settings.scale]
              : const [Scale.x2, Scale.x4])
        (s, s.label),
    ];
    final engine = state.engine;
    final model = settings.model;
    final missing = settings.skipUpscale
        ? strings.sheetTexts.upscaleDisabled
        : engine is! EngineReady || model == null
        ? strings.sheetTexts.upscaleUnavailable
        : null;
    if (missing != null || engine is! EngineReady || model == null) {
      return [
        for (final (_, label) in scales) ColorSheetRow(label, missing: missing),
      ];
    }
    emit(
      state.copyWith(
        colorSheet: ColorSheetRunning(
          upscaling: true,
          scales: [for (final (_, label) in scales) label].join(', '),
        ),
      ),
    );
    return [
      for (final (scale, label) in scales)
        switch (await _sampleUpscaler.upscale(
          key: _game.cacheKey(sample.key),
          side: sample.front.side,
          rawPath: rawPath,
          engine: engine,
          model: model,
          scale: scale,
        )) {
          final path? => await _sheetBlend(sample, rawPath, path, label),
          null => ColorSheetRow(
            label,
            missing: strings.sheetTexts.upscaleFailed,
          ),
        },
    ];
  }

  /// FT-063 : sous 100 %, la ligne upscalée d'une carte au cadre reconnu
  /// mêle l'illustration d'origine, comme la forge ; sinon telle quelle, et
  /// en upscale complet si le mélange échoue.
  Future<ColorSheetRow> _sheetBlend(
    RenderSample sample,
    String rawPath,
    String upscaledPath,
    String label,
  ) async {
    final settings = state.settings;
    final percent = settings.illustrationUpscale;
    final blender = _illustrationBlender;
    final box = sample.illustration;
    final engine = state.engine;
    final model = settings.model;
    if (percent >= 100 ||
        blender == null ||
        box == null ||
        engine is! EngineReady ||
        model == null) {
      return ColorSheetRow(label, imagePath: upscaledPath);
    }
    final scale = Scale.values.firstWhere((s) => s.label == label);
    try {
      return ColorSheetRow(
        label,
        imagePath: await blender.blend(
          key: _game.cacheKey(sample.key),
          side: sample.front.side,
          rawPath: rawPath,
          upscaledPath: upscaledPath,
          box: box,
          percent: percent,
          engine: engine.version,
          model: model,
          scale: scale,
        ),
        illustration: percent,
      );
    } on Object {
      return ColorSheetRow(label, imagePath: upscaledPath);
    }
  }

  /// Vignettes de l'Aperçu en couleurs d'impression (FT-060) ; no-op hors
  /// `preview`.
  void togglePreviewPrintColors() {
    final preview = state.preview;
    if (preview == null) return;
    emit(
      state.copyWith(
        preview: preview.copyWith(printColors: !preview.printColors),
      ),
    );
  }
}

String _reason(Object e) => switch (e) {
  StateError(:final message) => message,
  _ => '$e',
};
