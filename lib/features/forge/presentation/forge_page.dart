import '../../../l10n/app_strings.dart';
import '../domain/color_correction.dart';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/app_info.dart';
import 'cubit/forge_cubit.dart';
import 'cubit/forge_state.dart';
import 'forge_keys.dart';
import 'formats.dart';
import 'theme/forge_colors.dart';
import 'theme/forge_icons.dart';
import 'theme/forge_text.dart';
import '../domain/models/engine_status.dart';
import 'motion/panel_presence.dart';
import 'motion/phase_motion.dart';
import 'motion/toast_presence.dart';
import 'theme/forge_motion.dart';
import 'widgets/design_dialogs.dart';
import 'widgets/deck_conflict_dialog.dart';
import 'widgets/export_menu.dart';
import 'game_copy.dart';
import '../domain/deck_archive/deck_archive.dart' show persoNames;
import 'widgets/fallbacks_list.dart';
import 'widgets/error_card.dart';
import 'widgets/back_picker_panel.dart';
import 'widgets/preview_grid.dart';
import 'widgets/preview_view.dart';
import 'widgets/mpc_section.dart';
import 'widgets/printings_panel.dart';
import 'widgets/decklist_notice.dart';
import 'widgets/settings_panel.dart';
import 'widgets/token_section.dart';
import 'widgets/card_search_field.dart';
import 'widgets/card_tile.dart';
import 'widgets/card_zoom_view.dart';
import 'widgets/corrected_image.dart';
import 'widgets/forge_switch.dart';
import 'widgets/done_view.dart';
import 'widgets/running_view.dart';
import 'widgets/undo_banner.dart';
import 'web/web_app_bar.dart';
import 'web/web_strokes.dart';
import 'web/web_home_view.dart';
import 'widgets/game_scope.dart';
import 'widgets/card_format_scope.dart';
import 'widgets/layouts/cut_file_toast.dart';
import 'widgets/layouts/layout_dialogs.dart';
import 'widgets/layouts/layout_editor.dart';
import 'widgets/layouts/layout_keys.dart';
import 'widgets/layouts/layout_list.dart';
import 'widgets/layouts/new_layout_dialog.dart';
import '../domain/models/layout_source.dart';
import '../domain/models/print_settings.dart';

/// L'écran unique. Un formulaire, pas un assistant : le contenu dépend de
/// `ForgeState.phase`, le panneau Réglages se superpose.
class ForgePage extends StatefulWidget {
  const ForgePage({
    super.key,
    this.thumbnailImage = _networkThumbnail,
    this.isWeb = kIsWeb,
    this.onWindowsDownload,
  });

  /// FT-110 : ouvre le lien de la version Windows (web seulement).
  final VoidCallback? onWindowsDownload;

  /// Vignettes de l'Aperçu (CDN Scryfall) ; injectable pour les tests.
  final ThumbnailImage thumbnailImage;

  /// FT-088 : dans un navigateur, ni indicateur moteur ni « Upscale ignoré »
  /// — le moteur ne peut pas y exister.
  final bool isWeb;

  static ImageProvider _networkThumbnail(Uri url) => cardThumbnail(url);

  @override
  State<ForgePage> createState() => _ForgePageState();
}

class _ForgePageState extends State<ForgePage> {
  final _decklistFocus = FocusNode();

  /// Nœud de la page, sous le raccourci Échap.
  final _pageFocus = FocusNode(debugLabel: 'forge page');
  ForgePhase? _phase;

  /// FT-089 : quitter l'accueil web retire son champ ; s'il avait le focus,
  /// celui-ci retombe sur la portée de la route, au-dessus du raccourci
  /// Échap. Après un changement de phase, la page le reprend s'il est sorti
  /// d'elle (même principe que la vue grande carte, FT-084).
  void _keepFocusOnPhaseChange(ForgePhase phase) {
    if (_phase == phase) return;
    final first = _phase == null;
    _phase = phase;
    if (first) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _pageFocus.hasFocus) return;
      // Seulement si le focus est tombé sur la portée de la route (ou nulle
      // part) : jamais au détriment d'une fenêtre ouverte par-dessus.
      final primary = FocusManager.instance.primaryFocus;
      if (primary != null && primary != FocusScope.of(context)) return;
      _pageFocus.requestFocus();
    });
  }

  /// FT-097 : le champ decklist reprend le focus à l'arrivée sur l'accueil.
  void _focusDecklistNextFrame() => WidgetsBinding.instance
      .addPostFrameCallback((_) => _decklistFocus.requestFocus());

  /// FT-129 : le logo de la barre ; depuis Terminé, le focus va au champ
  /// decklist, comme « Modifier la decklist ».
  void _goHome(ForgeCubit cubit, ForgeState state) {
    final fromDone = state.phase == ForgePhase.done;
    cubit.goHome();
    if (fromDone) _focusDecklistNextFrame();
  }

  /// FT-089 : bloc des étapes de l'accueil web, cible de « Comment ça
  /// marche ».
  /// FT-089 : Réglages de la barre web, désactivés pendant un run et sous la
  /// vue grande carte ou le cadrage.
  VoidCallback? _webSettings(ForgeState state, ForgeCubit cubit) {
    if (state.phase == ForgePhase.running) return null;
    if (state.preview?.zoom != null || state.preview?.crop != null) {
      return null;
    }
    return cubit.openSettings;
  }

  /// FT-096 : En cours, compteur à gauche et grille à droite (FT-106 : le
  /// web aussi, dans une colonne de 1000).
  bool _runningDesktop(ForgeState state) => state.phase == ForgePhase.running;

  /// FT-097 : Terminé, les planches produites en héros (FT-106 : le web
  /// aussi).
  bool _doneDesktop(ForgeState state) => state.phase == ForgePhase.done;

  /// FT-098 : Aperçu recomposé (FT-106 : le web aussi, note de la maquette).
  bool _previewDesktop(ForgeState state) => state.phase == ForgePhase.preview;

  /// Haut du pied de l'Aperçu : le panneau des impressions s'y pose.
  double get _previewFooter => PreviewView.footerHeight;

  /// FT-105, FT-106 : traits de la signature d'accueil — accueil, forge et
  /// résultat du web.
  /// FT-107 : sur desktop aussi.
  bool _webStrokes(ForgeState state) => switch (state.phase) {
    ForgePhase.idle ||
    ForgePhase.failed ||
    ForgePhase.running ||
    ForgePhase.done => true,
    ForgePhase.preview => false,
  };

  /// FT-111 : marge gauche de la barre, sur le titre ; 80 au moins sous
  /// macOS (pastilles de la fenêtre).
  double _barPadLeft(BuildContext context) {
    final pad = _barPadRight(context);
    final mac =
        !widget.isWeb && Theme.of(context).platform == TargetPlatform.macOS;
    return mac && pad < WebAppBar.macPadLeft ? WebAppBar.macPadLeft : pad;
  }

  /// FT-111 : marge de la composition, décalée au-delà de 1600.
  double _barPadRight(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return WebHomeView.offsetFor(width) + WebAppBar.padFor(width);
  }

  /// FT-106, FT-107 : la colonne de 1000 centrée d'En cours et de Terminé.
  Widget _webColumn(Widget child) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 1000),
      child: SizedBox.expand(child: child),
    ),
  );

  /// FT-089, FT-107 : l'accueil du web, Repos et Erreur, sur toutes les
  /// plateformes.
  bool _webHome(ForgeState state) =>
      state.phase == ForgePhase.idle || state.phase == ForgePhase.failed;

  /// FT-107 : sous la carte decklist — carte d'erreur, sinon (desktop) la
  /// notice.
  Widget? _homeBelow(BuildContext context, ForgeState state, ForgeCubit cubit) {
    if (state.phase == ForgePhase.failed) {
      return ErrorCard(
        failure: state.failure!,
        stacked: true,
        onRetry: cubit.retry,
        onEdit: () {
          cubit.editAfterFailure();
          _decklistFocus.requestFocus();
        },
      );
    }
    if (widget.isWeb) return null;
    return desktopDecklistNotice(
      colors: ForgeColors.of(context),
      strings: AppStrings.of(context),
      state: state,
      draft: decklistDraft(
        state.input.text ?? '',
        parser: GameScope.parserOf(context),
      ),
      onContinueWithoutUpscale: cubit.continueWithoutUpscale,
      onReactivateUpscale: () => cubit.setSkipUpscale(false),
    );
  }

  /// FT-088 : sur le web, sans l'upscale ignoré.
  ForgeWarnings _warnings(ForgeState state) =>
      widget.isWeb ? state.warnings.withoutUpscale : state.warnings;

  @override
  void dispose() {
    _decklistFocus.dispose();
    _pageFocus.dispose();
    super.dispose();
  }

  /// FT-084 : branchements de la vue grande carte sur les tuiles.
  TileZoomHooks _tileHooks(ForgeCubit cubit, PreviewState preview) =>
      TileZoomHooks(
        flipped: preview.flipped,
        onFlip: cubit.toggleFace,
        onZoom: cubit.openZoom,
      );

  /// FT-060 : vignettes en couleurs d'impression, sur demande.
  ThumbnailImage _previewThumbnails(ForgeState state) {
    final print = state.settings.print;
    final colorOn =
        print.colorPreset != ColorPreset.neutral &&
        (state.preview?.printColors ?? false);
    return colorOn
        ? (url) =>
              CorrectedImage(widget.thumbnailImage(url), print.colorCorrection)
        : widget.thumbnailImage;
  }

  /// FT-121 : les gestes d'export, sans eux (mobile) le bouton de copie.
  DeckExportActions? _exportActions(ForgeState state, ForgeCubit cubit) =>
      !state.deckTransfer
      ? null
      : DeckExportActions(
          status: state.deckExport,
          designs: persoNames(state.input.text ?? '').length,
          onSaveText: cubit.saveDecklistText,
          onExportZip: cubit.exportDeck,
          onReveal: cubit.revealExport,
          onDismiss: cubit.dismissExport,
          onRemoveDesigns: cubit.removeMissingDesigns,
        );

  /// FT-121 (E6) : le dialogue de conflit, une fois par plan.
  Future<void> _onDeckImport(BuildContext context, ForgeState state) async {
    final conflicts = state.deckImport;
    if (conflicts is! DeckImportConflicts) return;
    final cubit = context.read<ForgeCubit>();
    final resolutions = await DeckConflictDialog.show(
      context,
      conflicts,
      widget.thumbnailImage,
    );
    if (!mounted || cubit.state.deckImport != conflicts) return;
    if (resolutions == null) {
      cubit.cancelImport();
    } else {
      await cubit.resolveImport(resolutions);
    }
  }

  /// FT-121 (E5b, E5c) : « Deck importé : … ».
  Widget? _importBar(BuildContext context, ForgeState state, ForgeCubit cubit) {
    final notice = state.importNotice;
    if (notice == null) return null;
    return ImportNoticeBar(
      text: AppStrings.of(context).importNoticeText(
        notice,
        gameName: switch (notice.game) {
          final id? => gameCopy(id).name,
          null => null,
        },
        fromName: switch (notice.switchedFrom) {
          final id? => gameCopy(id).name,
          null => null,
        },
      ),
      onSeeDesigns: () => DesignsDialog.show(context, widget.thumbnailImage),
      onDismiss: cubit.dismissImportNotice,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return BlocConsumer<ForgeCubit, ForgeState>(
      listenWhen: (a, b) =>
          b.deckImport is DeckImportConflicts && a.deckImport != b.deckImport,
      listener: _onDeckImport,
      builder: (context, state) {
        final cubit = context.read<ForgeCubit>();
        if (widget.isWeb) _keepFocusOnPhaseChange(state.phase);
        // FT-027 : Échap ferme le panneau superposé — Réglages d'abord (ils
        // recouvrent l'écran), puis le choix du dos, puis les impressions.
        // Le raccourci est sur la page : il reçoit la touche même quand le
        // champ decklist a le focus.
        return CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.escape): () =>
                _onEscape(cubit, state),
            // FT-122 : ← → changent d'exemplaire, panneau ouvert.
            const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
                _onArrow(cubit, state, -1),
            const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
                _onArrow(cubit, state, 1),
          },
          child: Focus(
            focusNode: _pageFocus,
            autofocus: true,
            child: Scaffold(
              backgroundColor: c.bg,
              // FT-039 : barre de marque en tête, contenu et panneaux dessous.
              body: Stack(
                children: [
                  // FT-105 : signature de l'accueil web, sous la barre.
                  // FT-111 : la zone suit la composition, les barres sa
                  // largeur. FT-128 (E2) : ils s'effacent et apparaissent au
                  // rythme du changement d'étape (MA13).
                  Positioned(
                    left:
                        660 +
                        WebHomeView.offsetFor(MediaQuery.sizeOf(context).width),
                    top: 0,
                    right: 0,
                    bottom: 0,
                    child: PhaseFade(
                      shown: _webStrokes(state),
                      child: const WebStrokes(
                        bars: WebStrokes.wide,
                        reference: WebStrokes.wideReference,
                      ),
                    ),
                  ),
                  // FT-128 (MA13) : clé stable — les traits qui apparaissent ou
                  // disparaissent avec l'Aperçu ne doivent pas reconstruire la page
                  // (l'écran sortant serait perdu).
                  Positioned.fill(
                    key: PhaseMotion.hostKey,
                    child: Column(
                      children: [
                        // FT-107 : la barre du web sur desktop aussi, à la
                        // place de la barre de titre.
                        WebAppBar(
                          padX: WebAppBar.padFor(
                            MediaQuery.sizeOf(context).width,
                          ),
                          // FT-111 : la barre suit la composition (logo sur
                          // le titre) ; macOS garde la place des pastilles.
                          padLeft: _barPadLeft(context),
                          padRight: _barPadRight(context),
                          onSettings: _webSettings(state, cubit),
                          // FT-129 : hors de l'accueil, la marque ramène à
                          // l'accueil (désactivée en cours, grande carte,
                          // cadrage).
                          homeButton: !_webHome(state),
                          onHome: state.canGoHome
                              ? () => _goHome(cubit, state)
                              : null,
                          onWindowsDownload: widget.isWeb
                              ? widget.onWindowsDownload
                              : null,
                        ),
                        Expanded(
                          child: Stack(
                            children: [
                              // FT-128 (MA13) : l'écran de la phase et ses
                              // panneaux glissent d'une phase à l'autre ; la
                              // barre, au-dessus, et les Réglages, par-dessus,
                              // ne bougent pas.
                              Positioned.fill(
                                child: PhaseMotion(
                                  phase: state.phase,
                                  child: Stack(
                                    children: [
                                      if (_webHome(state))
                                        Positioned.fill(
                                          child: PhaseSlide(
                                            child: WebHomeView(
                                              state: state,
                                              thumbnailImage:
                                                  widget.thumbnailImage,
                                              focusNode: _decklistFocus,
                                              onText: cubit.pasteText,
                                              onFile: (name, text) =>
                                                  cubit.loadFile(
                                                    name: name,
                                                    text: text,
                                                  ),
                                              onPickFile: () => cubit.pickFile(
                                                archives: state.deckTransfer,
                                              ),
                                              // FT-121 : un deck `.zip` déposé.
                                              onArchive: state.deckTransfer
                                                  ? (name, bytes) =>
                                                        cubit.loadArchive(
                                                          name: name,
                                                          bytes: bytes,
                                                        )
                                                  : null,
                                              onCancelImport:
                                                  cubit.cancelImport,
                                              isWeb: widget.isWeb,
                                              search:
                                                  GameScope.cardSearchOf(
                                                    context,
                                                  )
                                                  ? CardSearchActions.of(cubit)
                                                  : null,
                                              onPreview: cubit.openPreview,
                                              onForge: cubit.forge,
                                              firstPrintings:
                                                  cubit.firstPrintings,
                                              onScale: widget.isWeb
                                                  ? null
                                                  : cubit.setScale,
                                              stepsLine: widget.isWeb
                                                  ? AppStrings.of(
                                                      context,
                                                    ).webStepsLineFor(
                                                      GameScope.copyOf(context),
                                                    )
                                                  : AppStrings.of(
                                                      context,
                                                    ).desktopStepsLineFor(
                                                      GameScope.copyOf(context),
                                                    ),
                                              below: _homeBelow(
                                                context,
                                                state,
                                                cubit,
                                              ),
                                              showPreview:
                                                  state.phase !=
                                                  ForgePhase.failed,
                                              showStatus:
                                                  state.phase !=
                                                  ForgePhase.failed,
                                            ),
                                          ),
                                        )
                                      else if (_doneDesktop(state))
                                        Positioned.fill(
                                          child: PhaseSlide(
                                            child: _webColumn(
                                              DoneView(
                                                export: _exportActions(
                                                  state,
                                                  cubit,
                                                ),
                                                isWeb: widget.isWeb, // FT-088 : sans l'avertissement d'upscale.
                                                state: widget.isWeb
                                                    ? state.copyWith(
                                                        warnings: _warnings(
                                                          state,
                                                        ),
                                                      )
                                                    : state,
                                                thumbnailImage:
                                                    widget.thumbnailImage,
                                                // FT-086 : sur le web, chaque PDF se télécharge.
                                                onReveal: widget.isWeb
                                                    ? cubit.downloadPdfs
                                                    : cubit.reveal,
                                                onOpenPdfAt: cubit.openPdfAt,
                                                onNewDecklist:
                                                    cubit.newDecklist,
                                                onEditDecklist: () {
                                                  cubit.editDecklist();
                                                  _focusDecklistNextFrame();
                                                },
                                              ),
                                            ),
                                          ),
                                        )
                                      else if (_previewDesktop(state))
                                        Positioned.fill(
                                          child: _previewView(
                                            context,
                                            state,
                                            cubit,
                                          ),
                                        )
                                      else if (_runningDesktop(state))
                                        Positioned.fill(
                                          child: PhaseSlide(
                                            child: _webColumn(
                                              RunningView(
                                                isWeb: widget.isWeb,
                                                state: state,
                                                thumbnailImage:
                                                    widget.thumbnailImage,
                                                onCancel: cubit.cancel,
                                              ),
                                            ),
                                          ),
                                        ),
                                      if (state.phase == ForgePhase.preview &&
                                          state.preview?.backPicker != null)
                                        Positioned(
                                          left: 0,
                                          right: 0,
                                          bottom: _previewFooter,
                                          child: BackPickerPanel(
                                            preview: state.preview!,
                                            front: state.preview!.backPicker!,
                                            thumbnailImage:
                                                widget.thumbnailImage,
                                            onClose: cubit.closeBackPicker,
                                            onSelect: (back) =>
                                                cubit.setTokenBack(
                                                  state.preview!.backPicker!,
                                                  back,
                                                ),
                                          ),
                                        )
                                      else if (state.phase ==
                                          ForgePhase.preview)
                                        // FT-128 (MA2) : le panneau monte et descend.
                                        Positioned(
                                          left: 0,
                                          right: 0,
                                          bottom: _previewFooter,
                                          child: PanelPresence(
                                            duration: ForgeMotion.panel,
                                            lead: ForgeMotion.panelOutlineLead,
                                            panel: state.preview?.open == null
                                                ? null
                                                : PrintingsPanel(
                                                    preview: state.preview!,
                                                    thumbnailImage:
                                                        widget.thumbnailImage,
                                                    onClose: cubit.closeCard,
                                                    onSelect:
                                                        cubit.selectVariant,
                                                    onRetry:
                                                        cubit.retryPrintings,
                                                    onImportDesign:
                                                        cubit.pickDesignImage,
                                                    onSelectDesign:
                                                        cubit.selectDesign,
                                                    onRevert:
                                                        cubit.revertToScryfall,
                                                    onDropImage:
                                                        cubit.importDesign,
                                                    onLanguage:
                                                        cubit.setGroupLanguage,
                                                    onRetryLanguages:
                                                        cubit.retryLanguages,
                                                    onZoomPrinting:
                                                        cubit.openZoomPrinting,
                                                    onZoomCard: cubit.openZoom,
                                                    onStepCopy: cubit.stepCopy,
                                                    onStepCardCopies:
                                                        cubit.stepCardCopies,
                                                    onRemoveCard:
                                                        cubit.removeCard,
                                                    twoSided: state
                                                        .settings
                                                        .print
                                                        .twoSided,
                                                    onCardSides:
                                                        cubit.setCardSides,
                                                    onApplyAll:
                                                        cubit.applyToAllCopies,
                                                    onApplyVariantToAll:
                                                        cubit.applyVariantToAll,
                                                    collapsed: state.collapsed,
                                                    onToggleCategory:
                                                        cubit.toggleCategory,
                                                    onApplyArt:
                                                        cubit.applyArtToCopy,
                                                    onApplyDesignToAll:
                                                        cubit.applyDesignToAll,
                                                    onFullArtFilter:
                                                        cubit.setFullArtFilter,
                                                    onSetFilter:
                                                        cubit.setSetFilter,
                                                    onArtistFilter:
                                                        cubit.setArtistFilter,
                                                    onClearFilters:
                                                        cubit.clearFilters,
                                                    mpc: MpcActions(
                                                      onToggle: cubit.toggleMpc,
                                                      onRetry: cubit.retryMpc,
                                                      onFace: cubit.setMpcFace,
                                                      onFilters:
                                                          cubit.setMpcFilters,
                                                      onMore: cubit.showMoreMpc,
                                                      onApply: cubit.applyMpc,
                                                      onApplyAll:
                                                          cubit.applyMpcToAll,
                                                      onZoom: cubit.openZoomMpc,
                                                      onRetryThumbnail: cubit
                                                          .retryMpcThumbnail,
                                                      thumbnailsRefused: () => cubit
                                                          .mpcThumbnailsRefused,
                                                    ),
                                                  ),
                                          ),
                                        ),
                                      // FT-077 : message d'erreur de Mes designs.
                                      if (state.phase == ForgePhase.preview &&
                                          state.preview?.notice != null)
                                        Positioned(
                                          left: 0,
                                          right: 0,
                                          bottom: state.preview!.open != null
                                              ? _previewFooter +
                                                    PrintingsPanel.heightOf(
                                                      state.preview!,
                                                      MediaQuery.sizeOf(
                                                        context,
                                                      ),
                                                    ) +
                                                    16
                                              : 96,
                                          child: Center(
                                            child: NoticeBanner(
                                              notice: state.preview!.notice!,
                                              onDismiss: cubit.dismissNotice,
                                            ),
                                          ),
                                        ),
                                      // FT-065 : au-dessus du panneau s'il est ouvert.
                                      // FT-128 (MA8) : le bandeau monte et redescend.
                                      if (state.phase == ForgePhase.preview &&
                                          state.preview != null)
                                        Positioned(
                                          left: 0,
                                          right: 0,
                                          bottom: state.preview!.open != null
                                              ? _previewFooter +
                                                    PrintingsPanel.heightOf(
                                                      state.preview!,
                                                      MediaQuery.sizeOf(
                                                        context,
                                                      ),
                                                    ) +
                                                    16
                                              : 96,
                                          child: ToastPresence(
                                            toast: state.preview!.undo == null
                                                ? null
                                                : Center(
                                                    child: UndoBanner(
                                                      undo:
                                                          state.preview!.undo!,
                                                      undoKey:
                                                          ForgeKeys.undoButton,
                                                      secondaryKey: ForgeKeys
                                                          .undoSecondary,
                                                      onSecondary:
                                                          state
                                                                      .preview!
                                                                      .undo!
                                                                      .kind ==
                                                                  PreviewUndoKind
                                                                      .languageApplied &&
                                                              state
                                                                      .preview!
                                                                      .undo!
                                                                      .fallbacks >
                                                                  0
                                                          ? cubit.showFallbacks
                                                          : null,
                                                      onUndo: cubit.undoPreview,
                                                      onDismiss:
                                                          cubit.dismissUndo,
                                                    ),
                                                  ),
                                          ),
                                        ),
                                      // FT-077 : cadrage d'une image perso, par-dessus tout
                                      // l'Aperçu.
                                      if (state.phase == ForgePhase.preview &&
                                          state.preview?.crop != null) ...[
                                        Positioned.fill(
                                          child: ColoredBox(color: c.scrim),
                                        ),
                                        Center(
                                          child: SingleChildScrollView(
                                            child: CropDialog(
                                              key: ValueKey(
                                                state.preview!.crop!.sourcePath,
                                              ),
                                              session: state.preview!.crop!,
                                              thumbnailImage:
                                                  widget.thumbnailImage,
                                              upscale:
                                                  !state.settings.skipUpscale &&
                                                  state.engine is EngineReady,
                                              onChanged: (f, {back = false}) =>
                                                  cubit.updateCrop(
                                                    f,
                                                    back: back,
                                                  ),
                                              onConfirm: cubit.confirmCrop,
                                              onCancel: cubit.cancelCrop,
                                              onPickBack: cubit.pickDesignBack,
                                            ),
                                          ),
                                        ),
                                      ],
                                      // FT-084 : vue grande carte, au-dessus du panneau.
                                      if (state.phase == ForgePhase.preview &&
                                          state.preview?.zoom != null)
                                        Positioned.fill(
                                          child: CardZoomView(
                                            preview: state.preview!,
                                            thumbnailImage: _previewThumbnails(
                                              state,
                                            ),
                                            onClose: cubit.closeZoom,
                                            onStep: cubit.zoomStep,
                                            onFace: cubit.zoomFace,
                                            onChange:
                                                cubit.changeZoomedPrinting,
                                            onUse: cubit.useZoomedPrinting,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                              if (state.settingsOpen) ...[
                                Positioned.fill(
                                  child: GestureDetector(
                                    key: ForgeKeys.settingsScrim,
                                    behavior: HitTestBehavior.opaque,
                                    onTap: cubit.closeSettings,
                                    child: ColoredBox(color: c.scrim),
                                  ),
                                ),
                                Positioned(
                                  top: 0,
                                  right: 0,
                                  bottom: 0,
                                  child: SettingsPanel(
                                    isWeb: widget.isWeb,
                                    state: state,
                                    onClose: cubit.closeSettings,
                                    onClearCache: cubit.clearCache,
                                    onChooseOutputDir: cubit.chooseOutputDir,
                                    onPaper: cubit.setPaper,
                                    onPreferredLanguage:
                                        cubit.setPreferredLanguage,
                                    onDisplayLanguage: cubit.setDisplayLanguage,
                                    onBleed: cubit.setBleed,
                                    onDuplex: cubit.setDuplex,
                                    onCutMarks: cubit.setCutMarks,
                                    onCutLayout: cubit.setCutLayout,
                                    onCardMarks: cubit.setCardMarks,
                                    onCardMarkPlacement:
                                        cubit.setCardMarkPlacement,
                                    onCardMarkLength: cubit.setCardMarkLength,
                                    onCardMarkWidth: cubit.setCardMarkWidth,
                                    onCardMarkColor: cubit.setCardMarkColor,
                                    onTwoSided: cubit.setTwoSided,
                                    onLayout: cubit.selectLayout,
                                    layoutEdit: _layoutEdit(context, cubit),
                                    onCalibrate: cubit.buildCalibrationSheet,
                                    onChooseBackImage: cubit.chooseBackImage,
                                    onChooseBackPreset: cubit.chooseBackPreset,
                                    onClearBackImage: cubit.clearBackImage,
                                    onSkipUpscale: cubit.setSkipUpscale,
                                    onColorGroup: cubit.loadRenderSample,
                                    onColorPreset: cubit.setColorPreset,
                                    onCustomMidtones: cubit.setCustomMidtones,
                                    onCustomVibrance: cubit.setCustomVibrance,
                                    onIllustrationUpscale:
                                        cubit.setIllustrationUpscale,
                                    onColorSheet: cubit.buildColorSheet,
                                    thumbnailImage: widget.thumbnailImage,
                                    onShowLicenses: () => showLicensePage(
                                      context: context,
                                      applicationName: appName,
                                      applicationVersion:
                                          '$appVersion (build $appBuild)',
                                      applicationLegalese: appCopyright,
                                    ),
                                  ),
                                ),
                              ],
                              // FT-137 (ED3) : l'éditeur couvre l'écran sous
                              // la barre.
                              ?_layoutEditor(context, state, cubit),
                              // FT-137 (ED6c) : « … supprimée · Annuler ».
                              Positioned(
                                left: 0,
                                right: 0,
                                bottom: 24,
                                child: ToastPresence(
                                  toast: switch (state.layoutUndo) {
                                    final undo? => Center(
                                      child: UndoBanner(
                                        message: AppStrings.of(context)
                                            .layoutDeleted(undo.layout.name),
                                        undoKey: LayoutKeys.undoDelete,
                                        onUndo: cubit.undoLayoutDelete,
                                        onDismiss: cubit.dismissLayoutUndo,
                                      ),
                                    ),
                                    null => null,
                                  },
                                ),
                              ),
                              // FT-137 L3 (H5) : après l'export du fichier
                              // de coupe.
                              Positioned(
                                left: 0,
                                right: 0,
                                bottom: 96,
                                child: ToastPresence(
                                  toast: switch (state.cutFileNotice) {
                                    final notice? => Center(
                                      child: CutFileToast(
                                        key: ValueKey(notice),
                                        notice: notice,
                                        onDismiss: cubit.dismissCutFileNotice,
                                      ),
                                    ),
                                    null => null,
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// FT-137 : gestes d'édition de la liste des dispositions.
  LayoutEditActions _layoutEdit(BuildContext context, ForgeCubit cubit) =>
      LayoutEditActions(
        onNew: () async {
          final choice = await showNewLayoutDialog(
            context,
            print: cubit.state.settings.print,
            format: CardFormatScope.of(context),
          );
          if (choice == null || !mounted) return;
          cubit.createLayout(choice.$1, name: choice.$2);
        },
        onEdit: cubit.openLayoutEditor,
        onDuplicate: cubit.duplicateLayout,
        onDelete: (id) => _deleteLayout(context, cubit, id),
      );

  Future<void> _deleteLayout(
    BuildContext context,
    ForgeCubit cubit,
    String id,
  ) async {
    if (!await confirmDeleteLayout(context, cubit.state.settings.print, id) ||
        !mounted) {
      return;
    }
    cubit.deleteLayout(id);
  }

  /// FT-137 (ED3) : l'éditeur de la perso ouverte, s'il y en a une.
  Widget? _layoutEditor(
    BuildContext context,
    ForgeState state,
    ForgeCubit cubit,
  ) {
    final id = state.layoutEditor;
    if (id == null) return null;
    final print = state.settings.print;
    final layout = print.layouts.where((l) => l.id == id).firstOrNull;
    if (layout == null) return null;
    final s = AppStrings.of(context);
    return Positioned.fill(
      child: LayoutEditor(
        layout: layout,
        bleed: print.bleed,
        format: CardFormatScope.of(context),
        takenNames: {
          for (final kind in CutLayout.values) s.cutLayoutLabel(kind),
          for (final l in print.layouts)
            if (l.id != id) l.name,
        },
        onSave: cubit.saveLayout,
        onClose: cubit.closeLayoutEditor,
        onDuplicate: () => cubit.duplicateLayout(CustomLayoutSource(id)),
        onDelete: () => _deleteLayout(context, cubit, id),
        onExportCutFile: () => cubit.exportCutFile(id),
      ),
    );
  }

  /// FT-122 : exemplaire précédent / suivant, sauf vue grande carte
  /// ouverte ou champ de saisie en focus.
  void _onArrow(ForgeCubit cubit, ForgeState state, int delta) {
    final preview = state.preview;
    if (state.phase != ForgePhase.preview ||
        preview == null ||
        preview.zoom != null ||
        preview.crop != null ||
        preview.openCopyRef == null) {
      return;
    }
    final focus = FocusManager.instance.primaryFocus?.context;
    if (focus != null &&
        (focus.widget is EditableText ||
            focus.findAncestorWidgetOfExactType<EditableText>() != null)) {
      return;
    }
    cubit.stepCopy(delta);
  }

  void _onEscape(ForgeCubit cubit, ForgeState state) {
    // FT-137 : l'éditeur garde la main (son retour demande confirmation).
    if (state.layoutEditor != null) return;
    if (state.preview?.zoom != null) {
      cubit.closeZoom();
    } else if (state.preview?.crop != null) {
      cubit.cancelCrop();
    } else if (state.settingsOpen) {
      cubit.closeSettings();
    } else if (state.preview?.backPicker != null) {
      cubit.closeBackPicker();
    } else if (state.preview?.open != null) {
      cubit.closeCard();
    }
  }

  /// Le défilement commun de l'Aperçu : cartes, cartes restées en anglais,
  /// jetons (FT-022).
  Widget _previewBody(ForgeState state, ForgeCubit cubit) {
    final preview = state.preview!;
    final ThumbnailImage thumbnails = _previewThumbnails(state);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          PreviewGrid(
            preview: preview,
            thumbnailImage: thumbnails,
            onOpen: cubit.openCard,
            embedded: true,
            frameBadges: state.settings.illustrationUpscale < 100,
            twoSided: state.settings.print.twoSided,
            onDropImage: cubit.dropDesignOn,
            zoom: _tileHooks(cubit, preview),
            onOpenCopy: cubit.openCopy,
            onFlipCopy: cubit.toggleCopyFace,
            onDropCopy: cubit.dropDesignOnCopy,
            revealLimit: () =>
                MediaQuery.sizeOf(context).height -
                PreviewView.footerHeight -
                PrintingsPanel.heightOf(preview, MediaQuery.sizeOf(context)),
          ),
          // FT-079 : cartes restées en anglais (« Voir »).
          if (preview.fallbacksOpen && preview.fallbackCount > 0)
            FallbacksList(preview: preview, onOpen: cubit.openFirstCopy),
          if (preview.tokens.isNotEmpty || preview.tokensLoading)
            TokenSection(
              preview: preview,
              thumbnailImage: thumbnails,
              onMode: cubit.setTokenDuplex,
              onCheckAll: cubit.setAllTokens,
              onToggleTile: cubit.toggleTile,
              onToggleToken: cubit.toggleToken,
              onPairQty: cubit.setPairQty,
              onBackAction: cubit.openBackPicker,
              // FT-125 : une tuile s'ouvre sur le premier exemplaire de son
              // art ; en simple face, un éventail par jeton.
              onOpen: cubit.openFirstCopy,
              onDropImage: cubit.dropDesignOn,
              onOpenCopy: cubit.openCopy,
              onToggleGroup: cubit.setTokenGroupEnabled,
              onStepGroup: cubit.stepTokenGroup,
              onDropCopy: cubit.dropDesignOnCopy,
            ),
          // FT-122 : la dernière rangée peut remonter au-dessus du panneau.
          if (preview.open != null)
            SizedBox(
              height: PrintingsPanel.heightOf(
                preview,
                MediaQuery.sizeOf(context),
              ),
            ),
        ],
      ),
    );
  }

  /// Gauche du pied de l'Aperçu (FT-060, FT-077, FT-079).
  Widget _previewLeading(
    BuildContext context,
    ForgeState state,
    ForgeCubit cubit,
  ) {
    final preview = state.preview!;
    final print = state.settings.print;
    final colorOn =
        print.colorPreset != ColorPreset.neutral && preview.printColors;
    // FT-134 (Q1) : « 22 cartes · 3 planches · 5 emplacements libres » à la
    // place de « n cartes modifiées ».
    final fill = preview.fill;
    final count = fill == null
        ? ''
        : AppStrings.of(context).previewFooterCount(fill);
    return colorOn
        ? Row(
            spacing: 16,
            children: [
              for (final (text, mono) in [
                (count, false),
                (AppStrings.of(context).previewPrintColorsFooter, false),
                (AppStrings.of(context).previewPrintColorsDetail(print), true),
              ])
                Flexible(
                  child: Text(
                    text,
                    overflow: TextOverflow.ellipsis,
                    style: mono
                        ? ForgeText.mono(12, color: ForgeColors.of(context).fg4)
                        : ForgeText.ui(13, color: ForgeColors.of(context).fg3),
                  ),
                ),
            ],
          )
        : Row(
            spacing: 12,
            children: [
              Flexible(
                child: Text(
                  // FT-099 (M5) : le compte (FT-134), puis « 1 image
                  // manquante » sur desktop ; la barre au-dessus dit le reste.
                  widget.isWeb
                      ? count
                      : [
                          count,
                          if (preview.missingDesignCount > 0)
                            AppStrings.of(
                              context,
                            ).missingDesignsCount(preview.missingDesignCount),
                        ].where((t) => t.isNotEmpty).join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ForgeText.ui(
                    widget.isWeb ? 13 : ForgeSize.body,
                    color: ForgeColors.of(context).fg3,
                  ),
                ),
              ),
              // FT-079 : cartes restées en anglais.
              if (preview.fallbackCount > 0) ...[
                Flexible(
                  child: Text(
                    AppStrings.of(context)
                        .fallbacksLabel(preview.fallbackCount),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ForgeText.ui(
                      widget.isWeb ? 13 : ForgeSize.body,
                      color: ForgeColors.of(context).fg3,
                    ),
                  ),
                ),
                TextButton(
                  key: ForgeKeys.fallbacksButton,
                  onPressed: cubit.showFallbacks,
                  child: Text(
                    AppStrings.of(context).seeLabel,
                    style: ForgeText.ui(
                      13,
                      color: ForgeColors.of(context).fg1,
                      weight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
              // FT-077 : images perso manquantes (web ; FT-099 : la barre
              // et le compte du pied sur desktop).
              if (widget.isWeb && preview.missingDesignCount > 0)
                Flexible(
                  child: Row(
                    spacing: 6,
                    children: [
                      Icon(
                        ForgeIcons.alert,
                        size: 14,
                        color: ForgeColors.of(context).wa,
                      ),
                      Flexible(
                        child: Text(
                          AppStrings.of(context).missingDesignsLabel(
                            preview.missingDesignCount,
                            code: preview.firstMissingDesign!.code,
                            copy: GameScope.copyOf(context),
                          ),
                          overflow: TextOverflow.ellipsis,
                          style: ForgeText.ui(
                            13,
                            color: ForgeColors.of(context).fg3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          );
  }

  /// FT-098 : l'Aperçu desktop recomposé.
  Widget _previewView(
    BuildContext context,
    ForgeState state,
    ForgeCubit cubit,
  ) {
    final preview = state.preview!;
    final print = state.settings.print;
    return PreviewView(
      state: state,
      // FT-128 (MA13) : seul le corps glisse ; l'en-tête et le pied restent.
      body: PhaseSlide(child: _previewBody(state, cubit)),
      footerLeading: _previewLeading(context, state, cubit),
      printColors: print.colorPreset == ColorPreset.neutral
          ? null
          : ForgeSwitch(
              key: ForgeKeys.previewPrintColors,
              label: AppStrings.of(context).previewPrintColorsLabel,
              value: preview.printColors,
              onChanged: (_) => cubit.togglePreviewPrintColors(),
            ),
      // FT-113 : la première carte, sinon le premier jeton.
      missingBar: switch (preview.firstMissingDesign) {
        final missing? => MissingDesignBar(
          name: missing.missingDesign!,
          code: missing.code,
          onImport: () async {
            await cubit.openFirstCopy(missing.key);
            await cubit.pickDesignImage();
          },
          onKeep: () => cubit.keepPrinting(missing.key),
        ),
        null => null,
      },
      export: _exportActions(state, cubit),
      importBar: _importBar(context, state, cubit),
      isWeb: widget.isWeb,
      onDesigns: () => DesignsDialog.show(context, widget.thumbnailImage),
      onBack: cubit.closePreview,
      onForge: state.canForge ? cubit.forge : null,
    );
  }
}
