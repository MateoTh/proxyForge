import 'package:flutter/material.dart';

import '../../domain/models/deck_entry.dart';
import '../../domain/models/printing.dart';
import '../cubit/forge_state.dart';
import '../forge_keys.dart';
import '../formats.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';
import 'card_tile.dart' show ThumbnailImage;
import 'forge_buttons.dart';
import 'horizontal_strip.dart';
import 'printing_tile.dart';
import 'skeleton.dart';

/// Panneau ancré au-dessus du pied (h 316) : en-tête nom + méta + `x`, bande
/// horizontale d'impressions, ou squelettes, ou « indisponibles ».
class PrintingsPanel extends StatelessWidget {
  const PrintingsPanel({
    super.key,
    required this.preview,
    required this.thumbnailImage,
    required this.onClose,
    required this.onSelect,
    required this.onRetry,
    this.onApplyCount,
    this.onRegroup,
  });

  static const double height = 316;

  final PreviewState preview;
  final ThumbnailImage thumbnailImage;
  final VoidCallback onClose;
  final void Function(ArtworkVariant variant) onSelect;
  final VoidCallback onRetry;

  /// FT-065 : compteur « Appliquer à [n] sur N » ; `null` : pas de compteur.
  final ValueChanged<int>? onApplyCount;

  /// FT-065 : « Tout regrouper », affiché si la carte est répartie.
  final VoidCallback? onRegroup;

  /// Une carte du deck (pas un jeton) : elle a un compteur (FT-065).
  bool get _splittable {
    final card = preview.openCard;
    return card != null &&
        onApplyCount != null &&
        !preview.tokens.any((t) => t.key == card.key);
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final card = preview.openCard;
    final variants = preview.openVariants;
    final groups = card == null
        ? const <PreviewCard>[]
        : preview.groupOf(card.groupId);
    final split = groups.length > 1;
    final total = groups.fold(0, (sum, g) => sum + g.qty);
    final meta = switch (preview.printings) {
      PrintingsLoad.loading => 'Chargement des impressions…',
      PrintingsLoad.ready => printingsMeta(variants?.length ?? 0),
      PrintingsLoad.failed || PrintingsLoad.idle => '',
    };
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: c.sf,
        border: Border(top: BorderSide(color: c.hl)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x24191E25),
            blurRadius: 24,
            offset: Offset(0, -8),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            height: 52,
            padding: const EdgeInsets.only(left: 28, right: 16),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.hl)),
            ),
            child: Row(
              spacing: 12,
              children: [
                // Nom, groupe et compteur rétrécissent (ellipse) avant les
                // actions de droite.
                Expanded(
                  child: Row(
                    spacing: 12,
                    children: [
                      Flexible(
                        child: Text(
                          card?.name ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ForgeText.ui(
                            16,
                            color: c.fg1,
                            weight: FontWeight.w600,
                          ).copyWith(letterSpacing: -.16),
                        ),
                      ),
                      if (_splittable && split)
                        Flexible(
                          child: Text(
                            groupHeader(card!.code),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ForgeText.ui(13, color: c.fg3),
                          ),
                        ),
                      if (_splittable) ...[
                        Container(width: 1, height: 20, color: c.hl),
                        if (card!.qty == 1)
                          Flexible(
                            child: Text(
                              singleCopyLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ForgeText.ui(13, color: c.fg3),
                            ),
                          )
                        else
                          _ApplyCounter(
                            value: preview.applyTo,
                            total: card.qty,
                            enabled: preview.printings != PrintingsLoad.failed,
                            onChanged: onApplyCount!,
                          ),
                      ],
                    ],
                  ),
                ),
                if (_splittable && split)
                  Tooltip(
                    message: regroupTooltip(total, card!.code),
                    decoration: BoxDecoration(
                      color: c.tip,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    textStyle: ForgeText.ui(12, color: c.tipFg),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    child: ForgeSecondaryButton(
                      key: ForgeKeys.regroupButton,
                      label: regroupLabel,
                      icon: ForgeIcons.merge,
                      onPressed: onRegroup,
                    ),
                  ),
                Text(meta, style: ForgeText.ui(13, color: c.fg3)),
                SizedBox.square(
                  dimension: 32,
                  child: IconButton(
                    key: ForgeKeys.printingsClose,
                    padding: EdgeInsets.zero,
                    style: IconButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    icon: Icon(ForgeIcons.x, size: 18, color: c.fg3),
                    onPressed: onClose,
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: _body(context, variants)),
        ],
      ),
    );
  }

  Widget _body(BuildContext context, List<ArtworkVariant>? variants) {
    final c = ForgeColors.of(context);
    switch (preview.printings) {
      case PrintingsLoad.loading:
      case PrintingsLoad.idle:
        return HorizontalStrip(
          itemCount: 4,
          itemBuilder: (_, _) => const SkeletonTile.printing(),
        );
      case PrintingsLoad.failed:
        return Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              Icon(ForgeIcons.alert, size: 16, color: c.fg4),
              Text(
                'Impressions indisponibles',
                style: ForgeText.ui(13, color: c.fg3),
              ),
              Text('·', style: ForgeText.ui(13, color: c.fg4)),
              MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  onTap: onRetry,
                  child: Text(
                    'Réessayer',
                    style: ForgeText.ui(13, color: c.prt).copyWith(
                      decoration: TextDecoration.underline,
                      decorationColor: c.prt,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      case PrintingsLoad.ready:
        final card = preview.openCard;
        final groups = card == null
            ? const <PreviewCard>[]
            : preview.groupOf(card.groupId);
        // Pas de `×n` ni de séparateur pour un exemplaire unique (1G).
        final carried = <CardKey, int>{
          if (_splittable && groups.fold(0, (n, g) => n + g.qty) > 1)
            for (final g in groups) g.key: g.qty,
        };
        // FT-065 : impressions portées d'abord (le groupe ouvert en tête),
        // un séparateur, puis les autres.
        final all = variants ?? const <ArtworkVariant>[];
        final own = [
          ...all.where((v) => v.key == card?.key),
          ...all.where((v) => v.key != card?.key && carried.containsKey(v.key)),
        ];
        final others = [
          for (final v in all)
            if (!carried.containsKey(v.key) && v.key != card?.key) v,
        ];
        final ordered = <ArtworkVariant?>[
          ...own,
          if (carried.isNotEmpty) null,
          ...others,
        ];
        final tip = _splittable && card != null && card.qty > 1
            ? applyTooltip(preview.applyTo, total: card.qty)
            : null;
        return HorizontalStrip(
          itemCount: ordered.length,
          itemBuilder: (context, i) {
            final v = ordered[i];
            if (v == null) {
              return Center(
                key: ForgeKeys.printingsSeparator,
                child: Container(
                  width: 1,
                  height: 190,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  color: c.bd,
                ),
              );
            }
            return Align(
              alignment: Alignment.topLeft,
              child: PrintingTile(
                key: ValueKey('printing-${v.key.value}'),
                variant: v,
                thumbnailImage: thumbnailImage,
                carried: carried[v.key],
                tooltip: v.key == card?.key ? null : tip,
                onTap: () => onSelect(v),
              ),
            );
          },
        );
    }
  }
}

/// Compteur « Appliquer à [− n +] sur N » (FT-065, maquette I) : h 32,
/// cases 30, radius 8, bordure `bd` ; − grisé à 1, + grisé à N ; grisé
/// entier hors connexion.
class _ApplyCounter extends StatelessWidget {
  const _ApplyCounter({
    required this.value,
    required this.total,
    required this.enabled,
    required this.onChanged,
  });

  final int value;
  final int total;
  final bool enabled;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    Widget step(Key key, IconData icon, int to, bool active) => SizedBox(
      width: 30,
      height: 30,
      child: IconButton(
        key: key,
        padding: EdgeInsets.zero,
        iconSize: 16,
        style: IconButton.styleFrom(shape: const RoundedRectangleBorder()),
        color: c.fg2,
        disabledColor: c.fg2.withValues(alpha: .45),
        icon: Icon(icon),
        onPressed: active ? () => onChanged(to) : null,
      ),
    );
    final counter = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        Text(applyToLabel, style: ForgeText.ui(13, color: c.fg3)),
        Container(
          height: 32,
          decoration: BoxDecoration(
            color: c.sf,
            border: Border.all(color: c.bd),
            borderRadius: BorderRadius.circular(8),
          ),
          clipBehavior: Clip.antiAlias,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              step(
                ForgeKeys.applyMinus,
                ForgeIcons.minus,
                value - 1,
                value > 1,
              ),
              Container(
                constraints: const BoxConstraints(minWidth: 30),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border.symmetric(vertical: BorderSide(color: c.hl)),
                ),
                child: Text(
                  '$value',
                  style: ForgeText.mono(
                    13,
                    color: c.fg1,
                    weight: FontWeight.w500,
                  ),
                ),
              ),
              step(
                ForgeKeys.applyPlus,
                ForgeIcons.plus,
                value + 1,
                value < total,
              ),
            ],
          ),
        ),
        Text(applyOfLabel(total), style: ForgeText.ui(13, color: c.fg3)),
      ],
    );
    return enabled
        ? counter
        : Opacity(opacity: .45, child: IgnorePointer(child: counter));
  }
}
