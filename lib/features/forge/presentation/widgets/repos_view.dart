import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../domain/models/engine_status.dart';
import '../../domain/models/forge_settings.dart';
import '../../domain/models/print_settings.dart';
import '../cubit/forge_state.dart';
import '../forge_keys.dart';
import '../formats.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';
import 'drop_zone.dart';
import 'error_card.dart';
import 'forge_buttons.dart';
import 'inline_notice.dart';
import 'sheet_view.dart';

/// L'écran Repos desktop (FT-092, `refs/maquette`, page 2 : R1, R2, X1) :
/// la decklist en héros à gauche (452), la planche vide à droite. Sert aussi
/// la phase Erreur, que la maquette ne redessine pas dans ce lot : la carte
/// d'erreur prend la place de la ligne de message.
class ReposView extends StatelessWidget {
  const ReposView({
    super.key,
    required this.state,
    required this.focusNode,
    required this.onText,
    required this.onFile,
    required this.onPickFile,
    required this.onScale,
    required this.onSettings,
    required this.onContinueWithoutUpscale,
    required this.onPreview,
    required this.onForge,
    required this.onRetry,
  });

  final ForgeState state;
  final FocusNode focusNode;
  final ValueChanged<String> onText;
  final void Function(String name, String text) onFile;
  final VoidCallback onPickFile;
  final ValueChanged<Scale> onScale;
  final VoidCallback onSettings;
  final VoidCallback onContinueWithoutUpscale;
  final VoidCallback onPreview;
  final VoidCallback onForge;
  final VoidCallback onRetry;

  static const double leftWidth = 452;
  static const double columnGap = 36;

  /// Sous cette largeur, la colonne droite n'a plus de place pour la planche.
  static const double minSheetWidth = 200;

  /// Hauteur plancher du champ : en dessous, la colonne gauche défile.
  static const double minFieldHeight = 120;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final draft = decklistDraft(state.input.text ?? '');
    final failed = state.phase == ForgePhase.failed;
    final canGo = state.canForge && draft.hasCards;

    final left = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        DropZone(
          key: ForgeKeys.dropZone,
          compact: false,
          onPick: onPickFile,
          onDropped: onFile,
        ),
        const OrDivider(),
        Expanded(
          child: _FixedIntrinsicHeight(
            height: minFieldHeight,
            child: DecklistField.forge(
              key: ForgeKeys.decklistField,
              text: state.input.text ?? '',
              focusNode: focusNode,
              error: draft.noCardRecognized,
              onChanged: onText,
            ),
          ),
        ),
        if (failed)
          ErrorCard(
            failure: state.failure!,
            stacked: true,
            onRetry: onRetry,
            onEdit: focusNode.requestFocus,
          )
        else
          ?_notice(c, draft),
        SizedBox(
          height: 32,
          child: Row(
            spacing: 10,
            children: [
              // Jamais coupé (charte, règle 7) : faute de place, le groupe
              // rétrécit.
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 10,
                      children: [
                        Text(
                          'Échelle',
                          style: ForgeText.ui(ForgeSize.body, color: c.fg3),
                        ),
                        _ScaleSegmented(
                          key: ForgeKeys.scaleSegmented,
                          selected: state.settings.scale,
                          onChanged: onScale,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              ForgeSecondaryButton.flat(
                key: ForgeKeys.settingsButton,
                label: 'Réglages…',
                icon: ForgeIcons.gear,
                active: state.settingsOpen,
                onPressed: onSettings,
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.only(top: 14),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: c.bd)),
          ),
          child: Row(
            spacing: 10,
            children: [
              if (!failed)
                Expanded(
                  child: ForgeSecondaryButton.screen(
                    key: ForgeKeys.previewButton,
                    label: changeArtworksLabel,
                    icon: ForgeIcons.image,
                    onPressed: canGo ? onPreview : null,
                  ),
                ),
              Expanded(
                child: ForgePrimaryButton.screen(
                  key: ForgeKeys.forgeButton,
                  label: 'Forger',
                  icon: ForgeIcons.hammer,
                  onPressed: canGo ? onForge : null,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    // La colonne remplit la hauteur ; trop basse, elle défile et le champ
    // garde son plancher.
    final leftColumn = KeyedSubtree(
      key: ForgeKeys.reposLeft,
      child: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: IntrinsicHeight(child: left),
          ),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 22, 28, 20),
      child: LayoutBuilder(
        builder: (context, box) {
          final showSheet =
              box.maxWidth - leftWidth - columnGap >= minSheetWidth;
          if (!showSheet) return leftColumn;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(width: leftWidth, child: leftColumn),
              const SizedBox(width: columnGap),
              Expanded(
                child: _SheetColumn(
                  print: state.settings.print,
                  lit: !draft.hasText,
                  label: draft.hasCards
                      ? recognizedCardsLabel(draft.cardCount)
                      : null,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Un seul message à la fois : aucune carte reconnue, puis lignes non
  /// reconnues, puis moteur indisponible.
  Widget? _notice(ForgeColors c, DecklistDraft draft) {
    if (draft.noCardRecognized) {
      return InlineNotice.block(
        key: ForgeKeys.decklistNotice,
        color: c.er,
        body: TextSpan(
          children: [
            TextSpan(
              text: noCardRecognizedLead,
              style: ForgeText.ui(
                ForgeSize.body,
                color: c.fg1,
                weight: FontWeight.w700,
                height: ForgeSize.lineHeight,
              ),
            ),
            const TextSpan(text: noCardRecognizedHelp),
            TextSpan(
              text: noCardRecognizedExample,
              style: ForgeText.mono(ForgeSize.caption, color: c.fg1),
            ),
            const TextSpan(text: '.'),
          ],
        ),
      );
    }
    final lines = unrecognizedNotice(draft.unrecognized);
    if (lines != null) {
      return InlineNotice(
        key: ForgeKeys.decklistNotice,
        color: c.wa,
        lead: lines.lead,
        detail: lines.detail,
      );
    }
    if (state.engine is EngineUnavailable && !state.settings.skipUpscale) {
      return InlineNotice(
        key: ForgeKeys.engineNotice,
        color: c.wa,
        lead: engineUnavailableLabel,
        action: continueWithoutUpscaleLabel,
        onAction: onContinueWithoutUpscale,
      );
    }
    return null;
  }
}

/// La planche et sa légende, centrées dans la colonne droite.
class _SheetColumn extends StatelessWidget {
  const _SheetColumn({
    required this.print,
    required this.lit,
    required this.label,
  });

  final PrintSettings print;
  final bool lit;
  final String? label;

  static const double _gap = 10;

  /// Place gardée pour la légende (mono 12, deux lignes au plus).
  static const double _legendRoom = 36;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return LayoutBuilder(
      builder: (context, box) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: _gap,
          children: [
            SheetView(
              print: print,
              lit: lit,
              label: label,
              maxWidth: box.maxWidth.clamp(0, 416),
              maxHeight: (box.maxHeight - _gap - _legendRoom).clamp(0, 450),
            ),
            Text(
              sheetLegend(print),
              key: ForgeKeys.sheetLegend,
              textAlign: TextAlign.center,
              style: ForgeText.mono(
                ForgeSize.caption,
                color: c.fg3,
                height: ForgeSize.lineHeight,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Segmenté de la charte (K) : 32 de haut, filet `bd`, cases à marges 12 ;
/// la case choisie s'inverse à l'encre, sans coche.
class _ScaleSegmented extends StatelessWidget {
  const _ScaleSegmented({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final Scale selected;
  final ValueChanged<Scale> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      height: 32,
      decoration: BoxDecoration(border: Border.all(color: c.bd)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final scale in Scale.values)
            InkWell(
              onTap: () => onChanged(scale),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: scale == selected ? c.fg1 : null,
                  border: scale == Scale.values.first
                      ? null
                      : Border(left: BorderSide(color: c.bd)),
                ),
                child: Text(
                  scale.label,
                  style: ForgeText.ui(
                    ForgeSize.body,
                    color: scale == selected ? c.bg : c.fg3,
                    weight: scale == selected
                        ? FontWeight.w700
                        : FontWeight.w400,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Annonce une hauteur intrinsèque fixe : dans la colonne qui défile, le
/// champ decklist compte pour son plancher, pas pour la longueur de son
/// texte, et prend ensuite toute la hauteur qu'on lui laisse.
class _FixedIntrinsicHeight extends SingleChildRenderObjectWidget {
  const _FixedIntrinsicHeight({required this.height, required super.child});

  final double height;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderFixedIntrinsicHeight(height);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderFixedIntrinsicHeight renderObject,
  ) => renderObject.height = height;
}

class _RenderFixedIntrinsicHeight extends RenderProxyBox {
  _RenderFixedIntrinsicHeight(this._height);

  double _height;
  set height(double value) {
    if (value == _height) return;
    _height = value;
    markNeedsLayout();
  }

  @override
  double computeMinIntrinsicHeight(double width) => _height;

  @override
  double computeMaxIntrinsicHeight(double width) => _height;
}
