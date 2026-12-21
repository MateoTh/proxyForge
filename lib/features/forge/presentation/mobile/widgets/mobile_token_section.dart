import '../../../../../l10n/app_strings.dart';

import 'package:flutter/widgets.dart';

import '../../../domain/models/deck_entry.dart';
import '../../../domain/models/related_part.dart';
import '../../../domain/token_pairer.dart';
import '../../cubit/forge_state.dart';
import '../../theme/forge_colors.dart';
import '../../theme/forge_text.dart';
import '../../widgets/card_tile.dart' show ThumbnailImage;
import '../../widgets/skeleton.dart';
import '../../theme/forge_icons.dart' show SpinningLoader;
import '../../widgets/preview_grid.dart' show PreviewGrid;
import '../../widgets/token_section.dart' show TokenFan, TokenTile;
import '../mobile_formats.dart';
import '../mobile_keys.dart';
import 'mobile_tabs.dart';
import '../../widgets/card_format_scope.dart';

/// Section « Jetons » en fin de grille de l'Aperçu mobile (FT-103, MB11) :
/// en-tête 48 au filet bas, segmenté Simple face · Recto-verso (décision de
/// Matéo), tuiles desktop en variante tactile sur deux colonnes, aide.
class MobileTokenSection extends StatelessWidget {
  const MobileTokenSection({
    super.key,
    required this.preview,
    required this.thumbnailImage,
    required this.onMode,
    required this.onCheckAll,
    required this.onToggleTile,
    required this.onToggleToken,
    required this.onPairQty,
    required this.onBackAction,
    required this.onOpen,
    this.onOpenCopy,
    this.onToggleGroup,
    this.onStepGroup,
  });

  /// FT-126 : en simple face, un éventail par jeton (règles de FT-125).
  final void Function(String groupId, int index)? onOpenCopy;
  final void Function(String groupId, bool enabled)? onToggleGroup;
  final void Function(String groupId, int delta)? onStepGroup;

  final PreviewState preview;
  final ThumbnailImage thumbnailImage;
  final ValueChanged<bool> onMode;
  final ValueChanged<bool> onCheckAll;
  final void Function(TokenPairing pairing) onToggleTile;
  final void Function(CardKey key) onToggleToken;
  final void Function(TokenPairing pairing, int qty) onPairQty;
  final void Function(CardKey front) onBackAction;
  final void Function(CardKey key) onOpen;

  static const double columnGap = 12;
  static const double rowGap = 14;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Column(
      key: MobileKeys.tokenSection,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _header(context),
        if (!preview.tokensLoading)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: MobileTabs<TokenMode>(
              values: TokenMode.values,
              selected: preview.tokenDuplex
                  ? TokenMode.duplex
                  : TokenMode.single,
              label: AppStrings.of(context).tokenModeLabel,
              keyFor: MobileKeys.tokenModeTab,
              onSelect: (m) => onMode(m == TokenMode.duplex),
            ),
          ),
        const SizedBox(height: rowGap),
        _grid(),
        if (!preview.tokensLoading)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text.rich(
              key: MobileKeys.tokenHint,
              TextSpan(
                style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
                children: [
                  TextSpan(text: AppStrings.of(context).mobileTokenHintLead),
                  TextSpan(
                    text: AppStrings.of(context).tokenHintSection,
                    style: ForgeText.mono(ForgeSize.caption, color: c.fg3),
                  ),
                  const TextSpan(text: mobileTokenHintTail),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _header(BuildContext context) {
    final c = ForgeColors.of(context);
    final metaStyle = ForgeText.ui(ForgeSize.body, color: c.fg3);
    final anyEnabled = preview.tokens.any((t) => t.enabled);
    final meta = preview.tokenDuplex
        ? AppStrings.of(context).tokenSectionMeta(
            tokens: preview.tokenCount,
            pairs: preview.tokenPairCount,
            duplex: true,
          )
        : AppStrings.of(context).tokenDetectedMeta(
            preview.tokens.length,
            preview.tokens.where((t) => t.enabled).length,
          );
    return Container(
      key: MobileKeys.tokenHeader,
      height: 48,
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.bd)),
      ),
      child: Row(
        spacing: 10,
        children: [
          Text(
            AppStrings.of(context).tokenSectionTitle,
            style: ForgeText.ui(
              ForgeSize.body,
              color: c.fg1,
              weight: FontWeight.w700,
            ),
          ),
          Expanded(
            child: preview.tokensLoading
                ? Row(
                    spacing: 8,
                    children: [
                      SpinningLoader(size: 14, color: c.fg3),
                      Flexible(
                        child: Text(
                          AppStrings.of(context).tokenDetecting,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: metaStyle,
                        ),
                      ),
                    ],
                  )
                : Text(
                    meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: metaStyle,
                  ),
          ),
          if (!preview.tokensLoading)
            GestureDetector(
              key: MobileKeys.tokensCheckAll,
              behavior: HitTestBehavior.opaque,
              onTap: () => onCheckAll(!anyEnabled),
              child: SizedBox(
                height: 44,
                child: Center(
                  widthFactor: 1,
                  child: Text(
                    anyEnabled
                        ? AppStrings.of(context).tokenUncheckAllLabel
                        : AppStrings.of(context).tokenCheckAllLabel,
                    style: ForgeText.ui(ForgeSize.body, color: c.fg1).copyWith(
                      decoration: TextDecoration.underline,
                      decorationColor: c.fg1,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// FT-126 : simple face — un éventail par jeton dès 2 exemplaires, sur
  /// sa rangée et étalé sur toute la largeur, avec une case et un compteur ;
  /// une tuile pour un exemplaire ; les jetons décochés après.
  Widget _fans() {
    final ids = <String>[];
    for (final t in preview.tokens) {
      if (!ids.contains(t.card.groupId)) ids.add(t.card.groupId);
    }
    bool on(String id) =>
        preview.tokens.any((t) => t.card.groupId == id && t.enabled);
    final ordered = [...ids.where(on), ...ids.where((id) => !on(id))];
    final open = preview.open;
    final ref = preview.openCopyRef;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final tileWidth = (width - columnGap) / 2;
        final tileHeight = tileWidth / CardFormatScope.of(context).aspectRatio;
        final items = <Widget>[];
        for (final id in ordered) {
          final enabled = on(id);
          final slots = preview.slotsOf(id);
          if (slots.isEmpty) {
            final t = preview.tokens.firstWhere((t) => t.card.groupId == id);
            final pairing = TokenPairing(front: t.key, back: null, qty: 1);
            items.add(
              SizedBox(
                width: tileWidth,
                child: TokenTile(
                  key: ValueKey(
                    t.enabled
                        ? 'mobile-token-${t.key.value}-null'
                        : 'mobile-token-${t.key.value}-off',
                  ),
                  front: t.card,
                  qty: t.card.qty,
                  enabled: t.enabled,
                  open: open == t.key,
                  kind: t.kind,
                  duplex: false,
                  thumbnailImage: thumbnailImage,
                  onToggle: t.enabled
                      ? () => onToggleTile(pairing)
                      : () => onToggleToken(t.key),
                  onQty: t.enabled
                      ? (qty) => onPairQty(
                          TokenPairing(
                            front: t.key,
                            back: null,
                            qty: t.card.qty,
                          ),
                          qty,
                        )
                      : null,
                  onOpen: onOpen,
                  touch: true,
                ),
              ),
            );
            continue;
          }
          final copies = [for (final a in slots) preview.groupForArt(id, a)!];
          final n = copies.length;
          final step = ((width - tileWidth) / (n - 1)).clamp(
            2.0,
            tileWidth + columnGap,
          );
          final undo = preview.undo;
          items.add(
            SizedBox(
              width: width,
              child: TokenFan(
                touch: true,
                groupId: id,
                name: copies.first.name,
                copies: copies,
                width: tileWidth + step * (n - 1),
                tileWidth: tileWidth,
                tileHeight: tileHeight,
                step: step,
                legend: PreviewGrid.legendOf(preview, id),
                enabled: enabled,
                openIndex: ref?.groupId == id ? ref!.index : null,
                modified: preview.cardModified(id),
                flashToken:
                    undo != null &&
                        undo.kind == PreviewUndoKind.appliedToAll &&
                        ref?.groupId == id
                    ? undo
                    : null,
                thumbnailImage: thumbnailImage,
                onOpen: onOpenCopy == null ? null : (i) => onOpenCopy!(id, i),
                onToggle: () => onToggleGroup?.call(id, !enabled),
                onStep: enabled && onStepGroup != null
                    ? (delta) => onStepGroup!(id, delta)
                    : null,
                onDrop: null,
              ),
            ),
          );
        }
        if (preview.tokensLoading) {
          final skeleton = SizedBox(
            width: tileWidth,
            height: tileHeight + TokenTile.touchCaptionHeight(withLink: false),
            child: const SkeletonTile.grid(),
          );
          items.addAll([skeleton, skeleton]);
        }
        return Wrap(spacing: columnGap, runSpacing: rowGap, children: items);
      },
    );
  }

  Widget _grid() {
    if (!preview.tokenDuplex && onOpenCopy != null) return _fans();
    final open = preview.open;
    final tiles = <Widget>[
      for (final pairing in preview.tokenPairings)
        if (preview.cardFor(pairing.front) case final front?)
          TokenTile(
            key: ValueKey(
              'mobile-token-${pairing.front.value}-${pairing.back?.value}',
            ),
            front: front,
            back: pairing.back == null ? null : preview.cardFor(pairing.back!),
            qty: pairing.qty,
            enabled: true,
            open:
                open != null && (open == pairing.front || open == pairing.back),
            kind: preview.tokenFor(pairing.front)?.kind ?? CardKind.token,
            duplex: preview.tokenDuplex,
            thumbnailImage: thumbnailImage,
            onToggle: () => onToggleTile(pairing),
            onQty: (qty) => onPairQty(pairing, qty),
            onBackAction: () => onBackAction(pairing.front),
            onOpen: onOpen,
            touch: true,
          ),
      for (final t in preview.tokens)
        if (!t.enabled)
          TokenTile(
            key: ValueKey('mobile-token-${t.key.value}-off'),
            front: t.card,
            qty: t.card.qty,
            enabled: false,
            open: open == t.key,
            kind: t.kind,
            duplex: preview.tokenDuplex,
            thumbnailImage: thumbnailImage,
            onToggle: () => onToggleToken(t.key),
            onOpen: onOpen,
            touch: true,
          ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final tileWidth = (constraints.maxWidth - columnGap) / 2;
        // Détection : deux squelettes à la taille d'une tuile.
        final skeleton = SizedBox(
          height:
              tileWidth / CardFormatScope.of(context).aspectRatio +
              TokenTile.touchCaptionHeight(withLink: false),
          child: const SkeletonTile.grid(),
        );
        final all = [
          ...tiles,
          if (preview.tokensLoading) ...[skeleton, skeleton],
        ];
        return Wrap(
          spacing: columnGap,
          runSpacing: rowGap,
          children: [
            for (final tile in all) SizedBox(width: tileWidth, child: tile),
          ],
        );
      },
    );
  }
}
