import 'package:flutter/material.dart';

import '../../../domain/models/deck_entry.dart';
import '../../../domain/models/design.dart';
import '../../../domain/models/printing.dart';
import '../../cubit/forge_state.dart';
import '../../formats.dart';
import '../../theme/forge_colors.dart';
import '../../theme/forge_icons.dart';
import '../../theme/forge_text.dart';
import '../../widgets/card_tile.dart' show ThumbnailImage;
import '../../widgets/design_tiles.dart';
import '../../widgets/skeleton.dart';
import '../mobile_formats.dart';
import '../mobile_keys.dart';
import 'mobile_buttons.dart';
import 'mobile_card_tile.dart' show CheckBadge;

/// Feuille des impressions (maquette rangée 3) : poignée, en-tête nom + méta
/// + croix, carrousel de variantes 124 × 173, bouton « Conserver / Utiliser
/// <code> » qui ferme. Le choix est immédiat (`selectVariant`, FT-009).
class PrintingsSheet extends StatelessWidget {
  const PrintingsSheet({
    super.key,
    required this.preview,
    required this.thumbnailImage,
    required this.onClose,
    required this.onSelect,
    required this.onRetry,
    this.onApplyCount,
    this.onRegroup,
    this.onImportDesign,
    this.onSelectDesign,
    this.onRevert,
  });

  /// FT-077 : tuile « Importer », designs proposés, « Revenir à Scryfall ».
  final VoidCallback? onImportDesign;
  final ValueChanged<Design>? onSelectDesign;
  final VoidCallback? onRevert;

  bool get _designable =>
      _splittable &&
      onImportDesign != null &&
      preview.openCard!.oracleId != null;

  final PreviewState preview;
  final ThumbnailImage thumbnailImage;
  final VoidCallback onClose;
  final void Function(ArtworkVariant variant) onSelect;
  final VoidCallback onRetry;

  /// FT-065 : compteur « Appliquer à [n] sur N » et « Tout regrouper ».
  final ValueChanged<int>? onApplyCount;
  final VoidCallback? onRegroup;

  bool get _splittable {
    final card = preview.openCard;
    return card != null &&
        onApplyCount != null &&
        !preview.tokens.any((t) => t.key == card.key);
  }

  /// Hauteur du carrousel : `padding 6 + 16` + image 173 + code + artiste +
  /// étiquette (≈ 241, polices de repli comprises).
  static const double carouselHeight = 266;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final card = preview.openCard;
    final variants = preview.openVariants;
    final modified = card?.modified ?? false;
    final code = card?.code ?? '';
    return Container(
      key: MobileKeys.sheet,
      decoration: BoxDecoration(
        color: c.sf,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x2E191E25),
            blurRadius: 24,
            offset: Offset(0, -8),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Center(
                child: Container(
                  width: 36,
                  height: 5,
                  decoration: BoxDecoration(
                    color: c.bd,
                    borderRadius: BorderRadius.circular(9999),
                  ),
                ),
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 8, 6),
                child: Row(
                  spacing: 12,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 1,
                        children: [
                          Text(
                            card?.name ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ForgeText.ui(
                              17,
                              color: c.fg1,
                              weight: FontWeight.w600,
                            ).copyWith(letterSpacing: -0.01 * 17),
                          ),
                          Text(
                            sheetMeta(
                              preview.printings,
                              variants?.length ?? 0,
                              modified: modified,
                              code: code,
                            ),
                            style: ForgeText.ui(12.5, color: c.fg3),
                          ),
                        ],
                      ),
                    ),
                    SizedBox.square(
                      dimension: 44,
                      child: IconButton(
                        key: MobileKeys.sheetClose,
                        padding: EdgeInsets.zero,
                        style: IconButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: Icon(ForgeIcons.x, size: 22, color: c.fg3),
                        onPressed: onClose,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_splittable) _splitControls(context, card!),
            if (card?.design != null && onRevert != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: OutlinedButton.icon(
                  key: MobileKeys.revertToScryfall,
                  onPressed: onRevert,
                  icon: const Icon(ForgeIcons.undo, size: 16),
                  label: Text('$revertLabel · ${card!.code}'),
                ),
              ),
            _body(context, variants),
            if (_splittable && card!.qty > 1 && preview.applyTo < card.qty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Text(
                  sheetApplyNote(
                    preview.applyTo,
                    total: card.qty,
                    code: card.code,
                  ),
                  style: ForgeText.ui(12.5, color: c.fg3, height: 1.4),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: MobilePrimaryButton(
                key: MobileKeys.sheetButton,
                label: sheetButtonLabel(modified: modified, code: code),
                onPressed: onClose,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Rangée « Appliquer à [− n +] sur N » (boutons 44, maquette H1), ou
  /// « 1 exemplaire » ; « Tout regrouper » dessous si la carte est répartie.
  Widget _splitControls(BuildContext context, PreviewCard card) {
    final c = ForgeColors.of(context);
    final split = preview.isSplit(card.groupId);
    final total = preview
        .groupOf(card.groupId)
        .fold(0, (sum, g) => sum + g.qty);
    final n = preview.applyTo;
    Widget step(Key key, IconData icon, int to, bool active) => SizedBox(
      width: 44,
      height: 44,
      child: IconButton(
        key: key,
        padding: EdgeInsets.zero,
        iconSize: 20,
        style: IconButton.styleFrom(shape: const RoundedRectangleBorder()),
        color: c.fg2,
        disabledColor: c.fg2.withValues(alpha: .45),
        icon: Icon(icon),
        onPressed: active ? () => onApplyCount!(to) : null,
      ),
    );
    final counter = card.qty == 1
        ? Text(singleCopyLabel, style: ForgeText.ui(14, color: c.fg3))
        : Row(
            spacing: 10,
            children: [
              Flexible(
                child: Text(
                  applyToLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ForgeText.ui(14, color: c.fg3),
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: c.sf,
                  border: Border.all(color: c.bd),
                  borderRadius: BorderRadius.circular(10),
                ),
                clipBehavior: Clip.antiAlias,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    step(MobileKeys.applyMinus, ForgeIcons.minus, n - 1, n > 1),
                    Container(
                      constraints: const BoxConstraints(minWidth: 44),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        border: Border.symmetric(
                          vertical: BorderSide(color: c.hl),
                        ),
                      ),
                      child: Text(
                        '$n',
                        style: ForgeText.mono(
                          15,
                          color: c.fg1,
                          weight: FontWeight.w500,
                        ),
                      ),
                    ),
                    step(
                      MobileKeys.applyPlus,
                      ForgeIcons.plus,
                      n + 1,
                      n < card.qty,
                    ),
                  ],
                ),
              ),
              Flexible(
                child: Text(
                  applyOfLabel(card.qty),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ForgeText.ui(14, color: c.fg3),
                ),
              ),
            ],
          );
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 2, 20, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          if (preview.printings == PrintingsLoad.failed)
            Opacity(opacity: .45, child: IgnorePointer(child: counter))
          else
            counter,
          if (split)
            MobileSecondaryButton(
              key: MobileKeys.regroupButton,
              label: regroupLabel,
              icon: ForgeIcons.merge,
              onPressed: onRegroup,
            ),
          if (split)
            Text(
              regroupTooltip(total, card.code),
              style: ForgeText.ui(12, color: c.fg4),
            ),
        ],
      ),
    );
  }

  Widget _body(BuildContext context, List<ArtworkVariant>? variants) {
    final c = ForgeColors.of(context);
    const padding = EdgeInsets.fromLTRB(20, 6, 20, 16);
    switch (preview.printings) {
      case PrintingsLoad.loading:
      case PrintingsLoad.idle:
        return SizedBox(
          height: carouselHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: padding,
            itemCount: 3,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (_, _) =>
                const SkeletonTile.printing(width: 124, height: 173),
          ),
        );
      case PrintingsLoad.failed:
        return SizedBox(
          height: 120,
          child: Center(
            // `Wrap` : le message et le lien passent à la ligne plutôt que de
            // déborder sur un écran étroit.
            child: Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              children: [
                Icon(ForgeIcons.alert, size: 16, color: c.fg4),
                Text(
                  printingsFailedMeta,
                  style: ForgeText.ui(13, color: c.fg3),
                ),
                Text('·', style: ForgeText.ui(13, color: c.fg4)),
                GestureDetector(
                  key: MobileKeys.sheetRetry,
                  onTap: onRetry,
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      retryLabel,
                      style: ForgeText.ui(13, color: c.prt).copyWith(
                        decoration: TextDecoration.underline,
                        decorationColor: c.prt,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      case PrintingsLoad.ready:
        final card = preview.openCard;
        final groups = card == null
            ? const <PreviewCard>[]
            : preview.groupOf(card.groupId);
        final carried = <CardKey, int>{
          if (_splittable && groups.fold(0, (n, g) => n + g.qty) > 1)
            for (final g in groups) g.key: g.qty,
        };
        // FT-065 : impressions portées d'abord, le groupe ouvert en tête.
        final all = variants ?? const <ArtworkVariant>[];
        final ordered = [
          ...all.where((v) => v.key == card?.key),
          ...all.where((v) => v.key != card?.key && carried.containsKey(v.key)),
          ...all.where(
            (v) => v.key != card?.key && !carried.containsKey(v.key),
          ),
        ];
        // FT-077 : « Importer », les designs de la carte, puis Scryfall.
        final designs = _designable
            ? preview.designsFor(card!.oracleId)
            : const <Design>[];
        final lead = <Widget>[
          if (_designable)
            Align(
              alignment: Alignment.topLeft,
              child: ImportDesignTile(
                key: MobileKeys.importDesign,
                label: importMobileLabel,
                hint: importMobileHint,
                width: 124,
                height: 173,
                onTap: onImportDesign!,
              ),
            ),
          for (final d in designs)
            Align(
              alignment: Alignment.topLeft,
              child: DesignTile(
                key: MobileKeys.designTile(d.id),
                design: d,
                thumbnailImage: thumbnailImage,
                selected: card?.design?.id == d.id,
                carried: carried[CardKey('perso-${d.id}')],
                width: 124,
                height: 173,
                onTap: () => onSelectDesign?.call(d),
              ),
            ),
          if (designs.isNotEmpty)
            Center(
              key: MobileKeys.designsSeparator,
              child: Container(width: 1, height: 173, color: c.bd),
            ),
        ];
        return SizedBox(
          height: carouselHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: padding,
            itemCount: lead.length + ordered.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, i) {
              if (i < lead.length) return lead[i];
              final v = ordered[i - lead.length];
              return MobileVariantTile(
                key: MobileKeys.variantTile(v.key),
                variant: v,
                thumbnailImage: thumbnailImage,
                carried: carried[v.key],
                onTap: () => onSelect(v),
              );
            },
          ),
        );
    }
  }
}

/// Variante d'impression (124 × 173) : anneau `pr` + coche si courante ; code
/// mono 12.5 + année mono 12 `fg4` ; artiste 12.5 `fg3` ; étiquette de cadre.
class MobileVariantTile extends StatelessWidget {
  const MobileVariantTile({
    super.key,
    required this.variant,
    required this.thumbnailImage,
    required this.onTap,
    this.carried,
  });

  final ArtworkVariant variant;
  final ThumbnailImage thumbnailImage;
  final VoidCallback onTap;

  /// Exemplaires portés par un groupe sur cette impression (FT-065).
  final int? carried;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final v = variant;
    final p = v.primary;
    final label = frameLabel(p);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 124,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            Container(
              height: 173,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                boxShadow: v.isCurrent
                    ? [
                        BoxShadow(color: c.pr, spreadRadius: 4),
                        BoxShadow(color: c.sf, spreadRadius: 2),
                      ]
                    : [BoxShadow(color: c.hl, spreadRadius: 1)],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ColoredBox(color: c.hl),
                    if (p.thumbnailUrl case final url?)
                      Image(
                        image: thumbnailImage(url),
                        fit: BoxFit.cover,
                        frameBuilder: (context, child, frame, wasSync) =>
                            frame == null && !wasSync
                            ? const SkeletonBox(radius: 0)
                            : child,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                    if (v.isCurrent)
                      const Positioned(top: 8, left: 8, child: CheckBadge()),
                    if (carried case final n?)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: c.sf,
                            border: Border.all(color: c.hl),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '×$n',
                            style: ForgeText.mono(
                              12,
                              color: c.fg1,
                              weight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              spacing: 6,
              children: [
                Expanded(
                  child: Text(
                    cardCode(v.set, v.number),
                    overflow: TextOverflow.ellipsis,
                    style: ForgeText.mono(12.5, color: c.fg1),
                  ),
                ),
                Text(
                  '${p.releasedAt.year}',
                  style: ForgeText.mono(12, color: c.fg4),
                ),
              ],
            ),
            Transform.translate(
              offset: const Offset(0, -2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 3,
                children: [
                  Text(
                    p.artist ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ForgeText.ui(12.5, color: c.fg3),
                  ),
                  if (label != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: c.prbg,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ForgeText.ui(
                          11,
                          color: c.prt,
                          weight: FontWeight.w500,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
