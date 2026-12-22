part of '../forge_cubit.dart';

/// Réglages : upscale, mise en page, dos, cache, calibrage, langue affichée.
mixin _SettingsOps on _ForgeCubitBase {
  void setScale(Scale scale) =>
      emit(state.copyWith(settings: state.settings.copyWith(scale: scale)));

  /// FT-063 : upscale de l'illustration, borné à 0–100 et arrondi au pas.
  void setIllustrationUpscale(int percent) {
    const step = ForgeSettings.illustrationStep;
    final value = ((percent / step).round() * step).clamp(0, 100);
    emit(
      state.copyWith(
        settings: state.settings.copyWith(illustrationUpscale: value),
      ),
    );
  }

  /// FT-043 : réglage bidirectionnel, exposé dans Réglages → Installation.
  void setSkipUpscale(bool value) => emit(
    state.copyWith(settings: state.settings.copyWith(skipUpscale: value)),
  );

  void continueWithoutUpscale() => setSkipUpscale(true);

  // --- Sortie et impression (FT-012) ----------------------------------------

  @override
  void _setPrint(PrintSettings print) =>
      _setSettings(state.settings.copyWith(print: print));

  /// FT-076 : la sortie et les réglages d'impression changent le PDF, donc
  /// le conseil de remplissage d'un Aperçu ouvert.
  @override
  void _setSettings(ForgeSettings settings) {
    final p = state.preview;
    emit(
      state.copyWith(
        settings: settings,
        preview: p == null ? null : _withFill(p, settings),
      ),
    );
  }

  /// FT-137 (Q13) : une perso faite pour un autre papier est oubliée.
  void setPaper(PaperSize paper) =>
      _setPrint(state.settings.print.withPaper(paper));

  void setBleed(Bleed bleed) =>
      _setPrint(state.settings.print.copyWith(bleed: bleed));

  void setDuplex(Duplex duplex) =>
      _setPrint(state.settings.print.copyWith(duplex: duplex));

  void setCutMarks(CutMarks cutMarks) =>
      _setPrint(state.settings.print.copyWith(cutMarks: cutMarks));

  /// FT-137 : choisir une fixe oublie la perso.
  void setCutLayout(CutLayout cutLayout) =>
      _setPrint(state.settings.print.withCutLayout(cutLayout));

  void setCardMarks(CardMarks cardMarks) =>
      _setPrint(state.settings.print.copyWith(cardMarks: cardMarks));

  // --- Détail des traits aux cartes (FT-132, Q2) ----------------------------

  void setCardMarkPlacement(CardMarkPlacement placement) =>
      _setPrint(state.settings.print.copyWith(cardMarkPlacement: placement));

  /// Bornée à 1–6 mm et arrondie au pas de 0,5.
  void setCardMarkLength(double mm) =>
      _setPrint(state.settings.print.withCardMarkLength(mm));

  /// Bornée à 0,05–0,5 mm et arrondie au pas de 0,05.
  void setCardMarkWidth(double mm) =>
      _setPrint(state.settings.print.withCardMarkWidth(mm));

  void setCardMarkColor(CardMarkColor color) =>
      _setPrint(state.settings.print.copyWith(cardMarkColor: color));

  // --- Cartes à deux côtés (FT-132, Q3) --------------------------------------

  void setTwoSided(TwoSidedPrint value) =>
      _setPrint(state.settings.print.copyWith(twoSided: value));

  // --- Couleur d'impression (FT-060) ---------------------------------------

  void setColorPreset(ColorPreset preset) =>
      _setPrint(state.settings.print.withColorPreset(preset));

  void setCustomMidtones(int midtones) =>
      _setPrint(state.settings.print.withCustomColor(midtones: midtones));

  void setCustomVibrance(int vibrance) =>
      _setPrint(state.settings.print.withCustomColor(vibrance: vibrance));

  Future<void> chooseBackImage() async {
    final path = await _pathPicker.pickImage();
    if (path == null || isClosed) return;
    _setPrint(
      state.settings.print.copyWith(backImagePath: path, backPreset: null),
    );
  }

  /// Dos intégré (FT-030) : l'asset est copié sur disque, le pipeline lit ce
  /// chemin comme une image personnalisée.
  Future<void> chooseBackPreset(BackPreset preset) async {
    if (!preset.availableFor(_game.id)) return;
    final path = await _backImageStore.materialize(preset, game: _game.id);
    if (isClosed) return;
    _setPrint(
      state.settings.print.copyWith(backImagePath: path, backPreset: preset),
    );
  }

  void clearBackImage() => _setPrint(
    state.settings.print.copyWith(backImagePath: null, backPreset: null),
  );

  /// Le panneau Réglages affiche l'état du cache : on le relit après chaque
  /// run, qui a pu y ajouter des images.
  @override
  Future<void> _refreshCache() async {
    final stats = await _cacheInspector.stats();
    if (isClosed) return;
    emit(state.copyWith(cache: stats));
  }

  // --- Réglages -----------------------------------------------------------

  /// Langue d'affichage choisie dans les Réglages (FT-130) : enregistrée
  /// (EN-004) ; le reste de l'état ne bouge pas (I4).
  void setDisplayLanguage(DisplayLanguage language) {
    if (state.settings.displayLanguage == language) return;
    emit(
      state.copyWith(
        settings: state.settings.copyWith(displayLanguage: language),
      ),
    );
  }

  void openSettings() {
    if (state.phase == ForgePhase.running) return;
    emit(state.copyWith(settingsOpen: true));
  }

  void closeSettings() => emit(state.copyWith(settingsOpen: false));

  /// Planche de calibrage (FT-057) : une feuille recto-verso sans carte, aux
  /// cotes et aux repères du projet, écrite dans le dossier de sortie puis
  /// ouverte (desktop) ou partagée (mobile). L'imprimeur l'imprime, découpe un
  /// angle le long des repères et cale sa machine avant le tirage.
  Future<void> buildCalibrationSheet() async {
    if (state.calibration is CalibrationRunning) return;
    emit(state.copyWith(calibration: const CalibrationRunning()));
    final path = joinOutputPath(
      state.settings.outputDir,
      PrintPlanner.calibrationFileName,
    );
    try {
      await _pdfWriter.write(
        pdfPath: path,
        plan: PrintPlanner(
          format: _game.format,
          texts: strings.sheetTexts,
        ).calibrationPlan(state.settings.print),
      );
    } on Exception catch (e) {
      if (isClosed) return;
      emit(state.copyWith(calibration: CalibrationFailed('$e')));
      return;
    }
    if (isClosed) return;
    emit(state.copyWith(calibration: CalibrationReady(path)));
    final sharer = _sharer;
    if (sharer != null) {
      await sharer.shareFiles([path]);
    } else {
      await _fileRevealer.open(path);
    }
  }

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
}
