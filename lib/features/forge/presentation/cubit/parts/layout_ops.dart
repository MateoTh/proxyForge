part of '../forge_cubit.dart';

/// FT-137 L2 : dispositions perso — créer (copie d'une fixe ou d'une perso),
/// dupliquer, choisir, enregistrer, supprimer avec « Annuler », et l'éditeur
/// plein écran (desktop, web large).
mixin _LayoutOps on _ForgeCubitBase {
  /// Choisit une perso ; une perso d'un autre papier est grisée (M6) : rien.
  void selectLayout(String id) {
    final print = state.settings.print;
    final layout = print.layouts.where((l) => l.id == id).firstOrNull;
    if (layout == null || layout.paper != print.paper) return;
    if (print.layoutId == id) return;
    _setPrint(print.withLayout(id));
  }

  /// Crée une copie de [from] nommée [name] (D4 : rendu unique parmi les
  /// perso et les fixes, casse ignorée), pour le papier choisi : enregistrée,
  /// choisie, ouverte dans l'éditeur (ED2 « Créer et modifier »).
  void createLayout(LayoutSource from, {required String name}) {
    final print = state.settings.print;
    final id = _nextLayoutId(print);
    final base = name.trim().isEmpty
        ? strings.layoutCopyName(_originName(from))
        : name.trim();
    final unique = CustomLayout.uniqueName(base, _takenLayoutNames(print));
    final CustomLayout made;
    switch (from) {
      case FixedLayoutSource(:final kind):
        made = CustomLayout.copyOf(
          kind,
          paper: print.paper,
          bleed: print.bleed,
          format: _game.format,
          id: id,
          name: unique,
        );
      case CustomLayoutSource(id: final originId):
        final origin = print.layouts.where((l) => l.id == originId).firstOrNull;
        if (origin == null) return;
        made = origin.duplicate(id: id, name: unique, paper: print.paper);
    }
    _setPrint(print.saveLayout(made).withLayout(made.id));
    emit(state.copyWith(layoutEditor: made.id, layoutUndo: null));
  }

  /// « Dupliquer » (liste, éditeur) : copie nommée « <origine> — copie »,
  /// puis l'éditeur, comme une création.
  void duplicateLayout(LayoutSource from) =>
      createLayout(from, name: strings.layoutCopyName(_originName(from)));

  void openLayoutEditor(String id) {
    if (!state.settings.print.layouts.any((l) => l.id == id)) return;
    emit(state.copyWith(layoutEditor: id, layoutUndo: null));
  }

  void closeLayoutEditor() => emit(state.copyWith(layoutEditor: null));

  /// « Enregistrer » : la perso remplace la sienne, à sa place.
  void saveLayout(CustomLayout layout) =>
      _setPrint(state.settings.print.saveLayout(layout));

  /// Supprime une perso. La perso en cours (confirmée par l'écran, ED6b) :
  /// l'impression revient à Massicot. Une autre : toast « Annuler » (ED6c).
  void deleteLayout(String id) {
    final print = state.settings.print;
    final index = print.layouts.indexWhere((l) => l.id == id);
    if (index < 0) return;
    final layout = print.layouts[index];
    final current = print.layoutId == id;
    _setPrint(print.removeLayout(id));
    emit(
      state.copyWith(
        layoutEditor: state.layoutEditor == id ? null : state.layoutEditor,
        layoutUndo: current ? null : LayoutUndo(layout: layout, index: index),
      ),
    );
  }

  /// « Annuler » du toast : la perso revient à sa place.
  void undoLayoutDelete() {
    final undo = state.layoutUndo;
    if (undo == null) return;
    final print = state.settings.print;
    final next = [...print.layouts]
      ..insert(undo.index.clamp(0, print.layouts.length), undo.layout);
    _setPrint(print.copyWith(layouts: next));
    emit(state.copyWith(layoutUndo: null));
  }

  void dismissLayoutUndo() {
    if (state.layoutUndo == null) return;
    emit(state.copyWith(layoutUndo: null));
  }

  String _originName(LayoutSource from) => switch (from) {
    FixedLayoutSource(:final kind) => strings.cutLayoutLabel(kind),
    CustomLayoutSource(:final id) =>
      state.settings.print.layouts.where((l) => l.id == id).firstOrNull?.name ??
          '',
  };

  /// D4 : noms des perso et des trois fixes.
  Iterable<String> _takenLayoutNames(PrintSettings print) => [
    for (final kind in CutLayout.values) strings.cutLayoutLabel(kind),
    for (final l in print.layouts) l.name,
  ];

  /// Identifiant stable, jamais réutilisé dans la liste courante.
  String _nextLayoutId(PrintSettings print) {
    final taken = {for (final l in print.layouts) l.id};
    for (var n = print.layouts.length + 1; ; n++) {
      final id = 'layout-$n';
      if (!taken.contains(id)) return id;
    }
  }

  /// FT-137 L3 : « Exporter le fichier de coupe (.studio3) » d'une copie de
  /// Silhouette en A4 (M7), enregistré (desktop) ou téléchargé (web) par le
  /// port de l'export du deck ; fenêtre annulée : rien. Toast H5.
  Future<void> exportCutFile(String id) async {
    final load = _cutFileTemplate;
    final saver = _deckSaver;
    final layout = state.settings.print.layouts
        .where((l) => l.id == id)
        .firstOrNull;
    final format = _game.format;
    if (load == null ||
        saver == null ||
        layout == null ||
        !exportsCutFile(layout, format: format)) {
      return;
    }
    try {
      final bytes = Studio3Writer().write(
        await load(),
        cutFileCards(layout, format: format),
      );
      final path = await saver.save(
        name: cutFileName(layout),
        bytes: bytes,
        mimeType: studio3MimeType,
      );
      if (isClosed || path == null) return;
      emit(state.copyWith(cutFileNotice: CutFileNotice.saved));
    } on Object {
      if (!isClosed) emit(state.copyWith(cutFileNotice: CutFileNotice.failed));
    }
  }

  void dismissCutFileNotice() {
    if (state.cutFileNotice != null) {
      emit(state.copyWith(cutFileNotice: null));
    }
  }
}
