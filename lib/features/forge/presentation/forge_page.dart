import '../domain/color_correction.dart';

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
import 'widgets/printings_panel.dart';
import 'widgets/run_summary.dart';
import 'widgets/settings_panel.dart';
import 'widgets/settings_row.dart';
import 'widgets/step_list.dart';
import 'widgets/success_banner.dart';
import 'widgets/token_section.dart';
import 'widgets/card_tile.dart';
import 'widgets/card_zoom_view.dart';
import 'zoom_shortcuts.dart';
import '../domain/models/deck_entry.dart';
import 'widgets/corrected_image.dart';
import 'widgets/forge_switch.dart';
import 'widgets/engine_indicator.dart';
import 'widgets/warnings_bar.dart';
import 'widgets/undo_banner.dart';
import 'widgets/warnings_panel.dart';

/// L'écran unique. Un formulaire, pas un assistant : le contenu dépend de
/// `ForgeState.phase`, le panneau Réglages se superpose.
class ForgePage extends StatefulWidget {
  const ForgePage({super.key, this.thumbnailImage = _networkThumbnail});

  /// Vignettes de l'Aperçu (CDN Scryfall) ; injectable pour les tests.
  final ThumbnailImage thumbnailImage;

  static ImageProvider _networkThumbnail(Uri url) => cardThumbnail(url);

  @override
  State<ForgePage> createState() => _ForgePageState();
}

/// FT-084 : Espace sur la page — ouvre la vue sur la tuile ou l'impression
/// survolée, ou la ferme.
class _ZoomKeyIntent extends Intent {
  const _ZoomKeyIntent({this.repeat = false});

  /// Répétition d'Espace maintenu : absorbée, sans effet.
  final bool repeat;
}

class _ZoomKeyAction extends Action<_ZoomKeyIntent> {
  _ZoomKeyAction(this.enabled, this.run);

  final bool Function() enabled;
  final VoidCallback run;

  @override
  bool isEnabled(_ZoomKeyIntent intent) => enabled();

  @override
  Object? invoke(_ZoomKeyIntent intent) {
    if (!intent.repeat) run();
    return null;
  }
}

class _ForgePageState extends State<ForgePage> {
  final _decklistFocus = FocusNode();

  // --- Vue grande carte (FT-084) -------------------------------------------

  /// Tuile et impression survolées (Espace) ; tuile d'où la vue a été
  /// ouverte (retour du focus).
  CardKey? _hoveredTile;
  CardKey? _hoveredPrinting;
  CardKey? _zoomOrigin;
  ZoomSession? _lastZoom;
  final Map<CardKey, FocusNode> _tileNodes = {};

  @override
  void dispose() {
    _decklistFocus.dispose();
    for (final n in _tileNodes.values) {
      n.dispose();
    }
    super.dispose();
  }

  void _openZoom(ForgeCubit cubit, CardKey key) {
    _zoomOrigin = key;
    cubit.openZoom(key);
  }

  /// Aperçu où Espace peut agir : ni crop ni réglages par-dessus.
  PreviewState? _zoomablePreview(ForgeState state) {
    if (state.phase != ForgePhase.preview) return null;
    final p = state.preview;
    if (p == null || p.crop != null || state.settingsOpen) return null;
    return p;
  }

  /// Impression survolée encore dans la bande ouverte.
  CardKey? _hoveredStripPrinting(PreviewState p) {
    final key = _hoveredPrinting;
    if (key == null || p.open == null) return null;
    return p.zoomPrintings.any((v) => v.key == key) ? key : null;
  }

  /// Tuile survolée encore agrandissable.
  CardKey? _hoveredZoomTile(PreviewState p) {
    final key = _hoveredTile;
    if (key == null) return null;
    return p.zoomStops.contains(key) ? key : null;
  }

  bool _zoomKeyEnabled(ForgeState state) {
    if (!zoomShortcutAllowed()) return false;
    final p = _zoomablePreview(state);
    if (p == null) return false;
    return p.zoom != null ||
        _hoveredStripPrinting(p) != null ||
        _hoveredZoomTile(p) != null;
  }

  /// Espace : ferme la vue ; sinon ouvre l'impression survolée, la tuile
  /// survolée, enfin la tuile focalisée [focused] (AC-4).
  void _onZoomKey(ForgeCubit cubit, ForgeState state, {CardKey? focused}) {
    final p = _zoomablePreview(state);
    if (p == null) return;
    if (p.zoom != null) {
      cubit.closeZoom();
    } else if (_hoveredStripPrinting(p) case final v?) {
      _zoomOrigin = null;
      cubit.openZoomPrinting(v);
    } else if (_hoveredZoomTile(p) case final key?) {
      _openZoom(cubit, key);
    } else if (focused != null && p.zoomStops.contains(focused)) {
      _openZoom(cubit, focused);
    }
  }

  /// Nœuds de focus des tuiles disparues, libérés après la frame (quand plus
  /// aucun `Focus` ne les porte).
  bool _pruneScheduled = false;
  void _schedulePrune() {
    if (_pruneScheduled) return;
    _pruneScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _pruneScheduled = false;
      if (!mounted) return;
      final gone = [
        for (final MapEntry(:key, :value) in _tileNodes.entries)
          if (value.context == null && key != _zoomOrigin) key,
      ];
      for (final key in gone) {
        _tileNodes.remove(key)!.dispose();
      }
    });
  }

  /// À la fermeture de la vue, le focus revient sur la tuile d'origine.
  void _trackZoom(ForgeState state) {
    final zoom = state.preview?.zoom;
    final last = _lastZoom;
    _lastZoom = zoom;
    if (last == null || zoom != null) return;
    final origin = _zoomOrigin;
    _zoomOrigin = null;
    if (origin == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final node = _tileNodes[origin];
      if (mounted && node != null && node.context != null) node.requestFocus();
    });
  }

  TileZoomHooks _tileHooks(ForgeCubit cubit, PreviewState preview) =>
      TileZoomHooks(
        flipped: preview.flipped,
        onFlip: cubit.toggleFace,
        onZoom: (key) => _openZoom(cubit, key),
        onHover: (key, hover) {
          if (hover) {
            _hoveredTile = key;
          } else if (_hoveredTile == key) {
            _hoveredTile = null;
          }
        },
        onSpace: (key) => _onZoomKey(cubit, cubit.state, focused: key),
        focusNodeFor: (key) => _tileNodes.putIfAbsent(key, FocusNode.new),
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
        _trackZoom(state);
        _schedulePrune();
        // FT-027 : Échap ferme le panneau superposé — Réglages d'abord (ils
        // recouvrent l'écran), puis le choix du dos, puis les impressions.
        // Le raccourci est sur la page : il reçoit la touche même quand le
        // champ decklist a le focus.
        return CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.escape): () =>
                _onEscape(cubit, state),
          },
          child: Shortcuts(
            shortcuts: const {
              zoomSpace: _ZoomKeyIntent(),
              ZoomSpaceRepeat(): _ZoomKeyIntent(repeat: true),
            },
            child: Actions(
              actions: {
                _ZoomKeyIntent: _ZoomKeyAction(
                  () => _zoomKeyEnabled(cubit.state),
                  () => _onZoomKey(cubit, cubit.state),
                ),
              },
              child: Focus(
                autofocus: true,
                child: Scaffold(
                  backgroundColor: c.bg,
                  // FT-039 : barre de marque en tête, contenu et panneaux dessous.
                  body: Column(
                    children: [
                      const BrandBar(),
                      Expanded(
                        child: Stack(
                          children: [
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
                                bottom: 24 + 16 + 36 + 1,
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
                                bottom: 24 + 16 + 36 + 1,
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
                                  onHoverPrinting: (key, hover) {
                                    if (hover) {
                                      _hoveredPrinting = key;
                                    } else if (_hoveredPrinting == key) {
                                      _hoveredPrinting = null;
                                    }
                                  },
                                ),
                              ),
                            // FT-077 : message d'erreur de Mes designs.
                            if (state.phase == ForgePhase.preview &&
                                state.preview?.notice != null)
                              Positioned(
                                left: 0,
                                right: 0,
                                bottom: state.preview!.open != null
                                    ? 24 +
                                          16 +
                                          36 +
                                          1 +
                                          PrintingsPanel.height +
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
                                    ? 24 +
                                          16 +
                                          36 +
                                          1 +
                                          PrintingsPanel.height +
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
                                  onSuffix: cubit.setBackSuffix,
                                  onClearCache: cubit.clearCache,
                                  onChooseOutputDir: cubit.chooseOutputDir,
                                  onOutput: cubit.setOutput,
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

  List<Widget> _content(
    BuildContext context,
    ForgeState state,
    ForgeCubit cubit,
  ) {
    switch (state.phase) {
      case ForgePhase.idle:
        return [
          ..._form(state, cubit, compact: false),
          const Spacer(),
          _Footer(
            children: [
              ForgeSecondaryButton(
                key: ForgeKeys.previewButton,
                label: 'Aperçu des cartes',
                icon: ForgeIcons.grid,
                height: 36,
                horizontalPadding: 16,
                onPressed: state.canForge ? cubit.openPreview : null,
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
      case ForgePhase.preview:
        final preview = state.preview!;
        // FT-060 : vignettes en couleurs d'impression, sur demande.
        final print = state.settings.print;
        final colorOn =
            print.colorPreset != ColorPreset.neutral && preview.printColors;
        final ThumbnailImage thumbnails = _previewThumbnails(state);
        return [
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
          // Cartes puis section Jetons dans le même défilement (FT-022).
          Expanded(
            child: SingleChildScrollView(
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
            ),
          ),
          // FT-028 : la place de la barre est réservée, sinon le conseil de
          // remplissage qui va et vient fait sauter les tuiles sous la souris.
          if (!preview.warnings.isEmpty)
            WarningsBar(warnings: preview.warnings)
          else
            const SizedBox(height: WarningsBar.collapsedHeight),
          _Footer(
            leading: colorOn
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
                                ? ForgeText.mono(
                                    12,
                                    color: ForgeColors.of(context).fg4,
                                  )
                                : ForgeText.ui(
                                    13,
                                    color: ForgeColors.of(context).fg3,
                                  ),
                          ),
                        ),
                    ],
                  )
                : Row(
                    spacing: 12,
                    children: [
                      Text(
                        modifiedLabel(preview.modifiedCount),
                        style: ForgeText.ui(
                          13,
                          color: ForgeColors.of(context).fg3,
                        ),
                      ),
                      // FT-079 : cartes restées en anglais.
                      if (preview.fallbackCount > 0) ...[
                        Text(
                          fallbacksLabel(preview.fallbackCount),
                          style: ForgeText.ui(
                            13,
                            color: ForgeColors.of(context).fg3,
                          ),
                        ),
                        TextButton(
                          key: ForgeKeys.fallbacksButton,
                          onPressed: cubit.showFallbacks,
                          child: Text(
                            seeLabel,
                            style: ForgeText.ui(
                              13,
                              color: ForgeColors.of(context).prt,
                              weight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                      // FT-077 : images perso manquantes.
                      if (preview.missingDesignCount > 0)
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
                                        .firstWhere(
                                          (x) => x.missingDesign != null,
                                        )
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
                  ),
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
            onRevealZip: cubit.revealZip,
            onRevealPdf: cubit.revealPdf,
            onOpenPdf: cubit.openPdf,
            onOpenPdfAt: cubit.openPdfAt,
            onNewDecklist: cubit.newDecklist,
          ),
          if (!state.warnings.isEmpty)
            Flexible(
              child: SingleChildScrollView(
                child: WarningsPanel(warnings: state.warnings),
              ),
            ),
        ];
      case ForgePhase.failed:
        return [
          ..._form(state, cubit, compact: true),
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

  List<Widget> _form(
    ForgeState state,
    ForgeCubit cubit, {
    required bool compact,
  }) {
    return [
      DropZone(
        compact: compact,
        onPick: cubit.pickFile,
        onDropped: (name, text) => cubit.loadFile(name: name, text: text),
      ),
      if (!compact) const OrDivider(),
      DecklistField(
        key: ForgeKeys.decklistField,
        height: compact ? 132 : 118,
        text: state.input.text ?? '',
        focusNode: _decklistFocus,
        onChanged: cubit.pasteText,
      ),
      SettingsRow(
        settings: state.settings,
        engine: state.engine,
        settingsOpen: state.settingsOpen,
        onScale: cubit.setScale,
        onModel: cubit.setModel,
        onSettings: cubit.openSettings,
      ),
      EngineIndicator(
        status: state.engine,
        onContinueWithout: cubit.continueWithoutUpscale,
      ),
    ];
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
        border: Border(top: BorderSide(color: c.hl)),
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
