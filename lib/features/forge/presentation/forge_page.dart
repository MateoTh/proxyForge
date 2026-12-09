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
import 'widgets/design_dialogs.dart';
import 'widgets/fallbacks_list.dart';
import 'widgets/drop_zone.dart';
import 'widgets/error_card.dart';
import 'widgets/back_picker_panel.dart';
import 'widgets/brand.dart';
import 'widgets/forge_buttons.dart';
import 'widgets/preview_grid.dart';
import 'widgets/preview_view.dart';
import 'widgets/printings_panel.dart';
import 'widgets/repos_view.dart';
import 'widgets/run_summary.dart';
import 'widgets/settings_panel.dart';
import 'widgets/step_list.dart';
import 'widgets/success_banner.dart';
import 'widgets/token_section.dart';
import 'widgets/card_tile.dart';
import 'widgets/card_zoom_view.dart';
import 'widgets/corrected_image.dart';
import 'widgets/forge_switch.dart';
import 'widgets/done_view.dart';
import 'widgets/running_view.dart';
import 'widgets/warnings_bar.dart';
import 'widgets/undo_banner.dart';
import 'widgets/warnings_panel.dart';
import 'web/web_app_bar.dart';
import 'web/web_strokes.dart';
import 'web/web_home_view.dart';

/// L'écran unique. Un formulaire, pas un assistant : le contenu dépend de
/// `ForgeState.phase`, le panneau Réglages se superpose.
class ForgePage extends StatefulWidget {
  const ForgePage({
    super.key,
    this.thumbnailImage = _networkThumbnail,
    this.isWeb = kIsWeb,
  });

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

  /// FT-089 : l'accueil web occupe toute la page sous la barre.
  /// FT-092 : Repos et Erreur sur desktop, dans la composition à deux
  /// colonnes de la maquette.
  bool _repos(ForgeState state) =>
      !widget.isWeb &&
      (state.phase == ForgePhase.idle || state.phase == ForgePhase.failed);

  /// FT-096 : En cours sur desktop, compteur à gauche et grille à droite.
  bool _runningDesktop(ForgeState state) =>
      !widget.isWeb && state.phase == ForgePhase.running;

  /// FT-097 : Terminé sur desktop, les planches produites en héros.
  bool _doneDesktop(ForgeState state) =>
      !widget.isWeb && state.phase == ForgePhase.done;

  /// FT-098 : Aperçu desktop recomposé.
  bool _previewDesktop(ForgeState state) =>
      !widget.isWeb && state.phase == ForgePhase.preview;

  /// Haut du pied de l'Aperçu : le panneau des impressions s'y pose.
  double get _previewFooter =>
      widget.isWeb ? 24 + 16 + 36 + 1 : PreviewView.footerHeight;

  bool _webHome(ForgeState state) =>
      widget.isWeb && state.phase == ForgePhase.idle;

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

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return BlocBuilder<ForgeCubit, ForgeState>(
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
                  if (_webHome(state))
                    const Positioned(
                      left: 660,
                      top: 0,
                      right: 0,
                      bottom: 0,
                      child: WebStrokes(bars: WebStrokes.wide),
                    ),
                  Positioned.fill(
                    child: Column(
                      children: [
                        if (widget.isWeb)
                          WebAppBar(
                            padX: WebAppBar.padFor(
                              MediaQuery.sizeOf(context).width,
                            ),
                            onSettings: _webSettings(state, cubit),
                          )
                        else
                          const BrandBar(),
                        Expanded(
                          child: Stack(
                            children: [
                              if (_webHome(state))
                                Positioned.fill(
                                  child: WebHomeView(
                                    state: state,
                                    thumbnailImage: widget.thumbnailImage,
                                    focusNode: _decklistFocus,
                                    onText: cubit.pasteText,
                                    onFile: (name, text) =>
                                        cubit.loadFile(name: name, text: text),
                                    onPickFile: cubit.pickFile,
                                    onPreview: cubit.openPreview,
                                    onForge: cubit.forge,
                                  ),
                                )
                              else if (_repos(state))
                                Positioned.fill(
                                  child: ReposView(
                                    state: state,
                                    focusNode: _decklistFocus,
                                    onText: cubit.pasteText,
                                    onFile: (name, text) =>
                                        cubit.loadFile(name: name, text: text),
                                    onPickFile: cubit.pickFile,
                                    onScale: cubit.setScale,
                                    onSettings: cubit.openSettings,
                                    onContinueWithoutUpscale:
                                        cubit.continueWithoutUpscale,
                                    onPreview: cubit.openPreview,
                                    onForge: cubit.forge,
                                    onRetry: cubit.retry,
                                  ),
                                )
                              else if (_doneDesktop(state))
                                Positioned.fill(
                                  child: DoneView(
                                    state: state,
                                    thumbnailImage: widget.thumbnailImage,
                                    onReveal: cubit.reveal,
                                    onOpenPdfAt: cubit.openPdfAt,
                                    onNewDecklist: cubit.newDecklist,
                                    onEditDecklist: () {
                                      cubit.editDecklist();
                                      WidgetsBinding.instance
                                          .addPostFrameCallback(
                                            (_) =>
                                                _decklistFocus.requestFocus(),
                                          );
                                    },
                                  ),
                                )
                              else if (_previewDesktop(state))
                                Positioned.fill(
                                  child: _previewView(context, state, cubit),
                                )
                              else if (_runningDesktop(state))
                                Positioned.fill(
                                  child: RunningView(
                                    state: state,
                                    thumbnailImage: widget.thumbnailImage,
                                    onCancel: cubit.cancel,
                                  ),
                                )
                              else
                                Positioned.fill(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 28,
                                      vertical: 24,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      spacing: 16,
                                      children: _content(context, state, cubit),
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
                                    thumbnailImage: widget.thumbnailImage,
                                    onClose: cubit.closeBackPicker,
                                    onSelect: (back) => cubit.setTokenBack(
                                      state.preview!.backPicker!,
                                      back,
                                    ),
                                  ),
                                )
                              else if (state.phase == ForgePhase.preview &&
                                  state.preview?.open != null)
                                Positioned(
                                  left: 0,
                                  right: 0,
                                  bottom: _previewFooter,
                                  child: PrintingsPanel(
                                    preview: state.preview!,
                                    thumbnailImage: widget.thumbnailImage,
                                    onClose: cubit.closeCard,
                                    onSelect: cubit.selectVariant,
                                    onRetry: cubit.retryPrintings,
                                    onApplyCount: cubit.setApplyCount,
                                    onRegroup: cubit.regroupOpen,
                                    onImportDesign: cubit.pickDesignImage,
                                    onSelectDesign: cubit.selectDesign,
                                    onRevert: cubit.revertToScryfall,
                                    onDropImage: cubit.importDesign,
                                    onLanguage: cubit.setGroupLanguage,
                                    onRetryLanguages: cubit.retryLanguages,
                                    onZoomPrinting: cubit.openZoomPrinting,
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
                              if (state.phase == ForgePhase.preview &&
                                  state.preview?.undo != null)
                                Positioned(
                                  left: 0,
                                  right: 0,
                                  bottom: state.preview!.open != null
                                      ? _previewFooter +
                                            PrintingsPanel.heightOf(
                                              state.preview!,
                                            ) +
                                            16
                                      : 96,
                                  child: Center(
                                    child: UndoBanner(
                                      undo: state.preview!.undo!,
                                      undoKey: ForgeKeys.undoButton,
                                      secondaryKey: ForgeKeys.undoSecondary,
                                      onSecondary:
                                          state.preview!.undo!.kind ==
                                                  PreviewUndoKind
                                                      .languageApplied &&
                                              state.preview!.undo!.fallbacks > 0
                                          ? cubit.showFallbacks
                                          : null,
                                      onUndo: cubit.undoPreview,
                                      onDismiss: cubit.dismissUndo,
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
                                      thumbnailImage: widget.thumbnailImage,
                                      upscale:
                                          !state.settings.skipUpscale &&
                                          state.engine is EngineReady,
                                      onChanged: (f, {back = false}) =>
                                          cubit.updateCrop(f, back: back),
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
                                    thumbnailImage: _previewThumbnails(state),
                                    onClose: cubit.closeZoom,
                                    onStep: cubit.zoomStep,
                                    onFace: cubit.zoomFace,
                                    onChange: cubit.changeZoomedPrinting,
                                    onUse: cubit.useZoomedPrinting,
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
                                    state: state,
                                    onClose: cubit.closeSettings,
                                    onClearCache: cubit.clearCache,
                                    onChooseOutputDir: cubit.chooseOutputDir,
                                    onPaper: cubit.setPaper,
                                    onPreferredLanguage:
                                        cubit.setPreferredLanguage,
                                    onBleed: cubit.setBleed,
                                    onDuplex: cubit.setDuplex,
                                    onCutMarks: cubit.setCutMarks,
                                    onCutLayout: cubit.setCutLayout,
                                    onCardMarks: cubit.setCardMarks,
                                    onCalibrate: cubit.buildCalibrationSheet,
                                    onChooseBackImage: cubit.chooseBackImage,
                                    onChooseBackPreset: cubit.chooseBackPreset,
                                    onClearBackImage: cubit.clearBackImage,
                                    onSkipUpscale: cubit.setSkipUpscale,
                                    onRenderTab: cubit.loadRenderSample,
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

  void _onEscape(ForgeCubit cubit, ForgeState state) {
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
            onDropImage: cubit.dropDesignOn,
            zoom: _tileHooks(cubit, preview),
          ),
          // FT-079 : cartes restées en anglais (« Voir »).
          if (preview.fallbacksOpen && preview.fallbackCount > 0)
            FallbacksList(preview: preview, onOpen: cubit.openCard),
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
              onOpen: cubit.openCard,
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
    return colorOn
        ? Row(
            spacing: 16,
            children: [
              for (final (text, mono) in [
                (modifiedLabel(preview.modifiedCount), false),
                (previewPrintColorsFooter, false),
                (previewPrintColorsDetail(print), true),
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
                  // FT-099 (M5) : « 2 cartes modifiées · 1 image manquante »
                  // sur desktop ; la barre au-dessus du pied dit le reste.
                  widget.isWeb
                      ? modifiedLabel(preview.modifiedCount)
                      : [
                          modifiedLabel(preview.modifiedCount),
                          if (preview.missingDesignCount > 0)
                            missingDesignsCount(preview.missingDesignCount),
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
                    fallbacksLabel(preview.fallbackCount),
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
                    seeLabel,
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
                          missingDesignsLabel(
                            preview.missingDesignCount,
                            code: preview.cards
                                .firstWhere((x) => x.missingDesign != null)
                                .code,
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
      body: _previewBody(state, cubit),
      footerLeading: _previewLeading(context, state, cubit),
      printColors: print.colorPreset == ColorPreset.neutral
          ? null
          : ForgeSwitch(
              key: ForgeKeys.previewPrintColors,
              label: previewPrintColorsLabel,
              value: preview.printColors,
              onChanged: (_) => cubit.togglePreviewPrintColors(),
            ),
      missingBar: switch (preview.cards
          .where((x) => x.missingDesign != null)
          .firstOrNull) {
        final missing? => MissingDesignBar(
          name: missing.missingDesign!,
          code: missing.code,
          onImport: () async {
            await cubit.openCard(missing.key);
            await cubit.pickDesignImage();
          },
          onKeep: () => cubit.keepPrinting(missing.key),
        ),
        null => null,
      },
      onDesigns: () => DesignsDialog.show(context, widget.thumbnailImage),
      onBack: cubit.closePreview,
      onForge: state.canForge ? cubit.forge : null,
    );
  }

  List<Widget> _content(
    BuildContext context,
    ForgeState state,
    ForgeCubit cubit,
  ) {
    switch (state.phase) {
      case ForgePhase.idle:
        // Repos : `ReposView` sur desktop (FT-092), `WebHomeView` sur le web.
        return const [];
      case ForgePhase.preview:
        final preview = state.preview!;
        final print = state.settings.print;
        return [
          // Web (FT-098 : le desktop passe par `PreviewView`).
          // FT-077 : « Mes designs » à droite de la barre, qui garde sa mise
          // en page (FT-060).
          Row(
            spacing: 10,
            children: [
              Expanded(
                child: RunSummaryBar(
                  state: state,
                  summary: preview.summary,
                  showChevron: false,
                  tokenCount: preview.tokenCount,
                  progress: preview.languageProgress,
                  trailing: print.colorPreset == ColorPreset.neutral
                      ? null
                      : ForgeSwitch(
                          key: ForgeKeys.previewPrintColors,
                          label: previewPrintColorsLabel,
                          value: preview.printColors,
                          onChanged: (_) => cubit.togglePreviewPrintColors(),
                        ),
                ),
              ),
              DesignsButton(
                height: 44,
                count: preview.designs.designs.length,
                onPressed: () =>
                    DesignsDialog.show(context, widget.thumbnailImage),
              ),
            ],
          ),
          Expanded(child: _previewBody(state, cubit)),
          // FT-028 : la place de la barre est réservée, sinon le conseil de
          // remplissage qui va et vient fait sauter les tuiles sous la souris.
          if (!preview.warnings.isEmpty)
            WarningsBar(warnings: preview.warnings)
          else
            const SizedBox(height: WarningsBar.collapsedHeight),
          _Footer(
            leading: _previewLeading(context, state, cubit),
            children: [
              ForgeSecondaryButton(
                label: 'Retour',
                height: 36,
                horizontalPadding: 16,
                onPressed: cubit.closePreview,
              ),
              ForgePrimaryButton(
                key: ForgeKeys.forgeButton,
                label: 'Forger',
                icon: ForgeIcons.hammer,
                onPressed: state.canForge ? cubit.forge : null,
              ),
            ],
          ),
        ];
      case ForgePhase.running:
        return [
          RunSummaryBar(state: state),
          StepList(steps: state.steps),
          const Spacer(),
          _Footer(
            children: [
              ForgeSecondaryButton(
                key: ForgeKeys.cancelButton,
                label: 'Annuler',
                height: 36,
                horizontalPadding: 16,
                onPressed: cubit.cancel,
              ),
            ],
          ),
        ];
      case ForgePhase.done:
        final outcome = state.outcome!;
        return [
          RunSummaryBar(state: state),
          SuccessBanner(
            outcome: outcome,
            outputDir: state.settings.outputDir,
            decklist: state.input.text ?? '',
            onReveal: cubit.reveal,
            onDownloadAll: cubit.downloadPdfs,
            onOpenPdf: cubit.openPdf,
            onOpenPdfAt: cubit.openPdfAt,
            onNewDecklist: cubit.newDecklist,
          ),
          if (!_warnings(state).isEmpty)
            Flexible(
              child: SingleChildScrollView(
                child: WarningsPanel(warnings: _warnings(state)),
              ),
            ),
        ];
      case ForgePhase.failed:
        // Web seulement : sur desktop, `ReposView` porte la phase Erreur.
        return [
          DropZone(
            compact: true,
            onPick: cubit.pickFile,
            onDropped: (name, text) => cubit.loadFile(name: name, text: text),
          ),
          DecklistField(
            key: ForgeKeys.decklistField,
            height: 132,
            text: state.input.text ?? '',
            focusNode: _decklistFocus,
            onChanged: cubit.pasteText,
          ),
          ErrorCard(
            failure: state.failure!,
            onRetry: cubit.retry,
            onEdit: _decklistFocus.requestFocus,
          ),
          const Spacer(),
          _Footer(
            children: [
              ForgePrimaryButton(
                key: ForgeKeys.forgeButton,
                label: 'Forger',
                icon: ForgeIcons.hammer,
                onPressed: state.canForge ? cubit.forge : null,
              ),
            ],
          ),
        ];
    }
  }
}

/// Pied collé en bas : trait `hl`, texte optionnel à gauche, boutons à
/// droite (`gap 12`).
class _Footer extends StatelessWidget {
  const _Footer({required this.children, this.leading});

  final List<Widget> children;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      padding: const EdgeInsets.only(top: 16),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.bd)),
      ),
      child: Row(
        spacing: 12,
        children: [
          if (leading case final leading?)
            Expanded(
              child: Align(alignment: Alignment.centerLeft, child: leading),
            )
          else
            const Spacer(),
          ...children,
        ],
      ),
    );
  }
}
