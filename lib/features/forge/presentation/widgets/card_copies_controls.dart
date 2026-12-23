import 'package:flutter/material.dart';

import '../../../../l10n/app_strings.dart';
import '../forge_keys.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';
import 'copies_stepper.dart';

/// FT-134 : « Retirer du deck » — le lien souligné de l'app (14/700 `fg1`,
/// comme « Tout retirer »), précédé de la corbeille 16. [height] : 28 dans
/// le panneau, 44 dans la feuille (maquette QB1, QB6). [onTap] `null` : la
/// seule carte du deck (Q3), grisé avec son infobulle. [iconOnly] : la
/// corbeille seule, le texte en infobulle (fenêtre étroite, Q7).
class RemoveFromDeckLink extends StatelessWidget {
  const RemoveFromDeckLink({
    super.key,
    required this.onTap,
    this.height = 28,
    this.iconOnly = false,
  });

  final VoidCallback? onTap;
  final double height;
  final bool iconOnly;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final s = AppStrings.of(context);
    final active = onTap != null;
    final color = active ? c.fg1 : c.fg4;
    final label = Text(
      s.removeFromDeckLabel,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: ForgeText.ui(
        ForgeSize.body,
        weight: FontWeight.w700,
        color: color,
      ).copyWith(decoration: TextDecoration.underline, decorationColor: color),
    );
    final link = Semantics(
      button: true,
      enabled: active,
      label: iconOnly ? s.removeFromDeckLabel : null,
      child: MouseRegion(
        cursor: active ? SystemMouseCursors.click : MouseCursor.defer,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox(
            height: height,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  Icon(ForgeIcons.trash, size: 16, color: color),
                  if (!iconOnly) Flexible(child: label),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    final tip = !active
        ? s.removeFromDeckOnlyCard
        : iconOnly
        ? s.removeFromDeckLabel
        : null;
    return tip == null ? link : Tooltip(message: tip, child: link);
  }
}

/// FT-134 (QB1 à QB4) : au bout de la ligne des filtres du panneau, après
/// le nombre d'impressions — filet 1 × 20, « Exemplaires », le compteur des
/// jetons, « Retirer du deck ». Fenêtre étroite (Q7) : sous
/// [labelMinWidth] de ligne, « Exemplaires » disparaît (le compteur garde son
/// nom pour les lecteurs d'écran) ; sous [linkMinWidth], le lien ne garde que
/// sa corbeille.
class CardCopiesControls extends StatelessWidget {
  const CardCopiesControls({
    super.key,
    required this.qty,
    required this.onStep,
    required this.onRemove,
    required this.rowWidth,
    this.labelFrom = labelMinWidth,
    this.linkFrom = linkMinWidth,
  });

  static const double labelMinWidth = 900;
  static const double linkMinWidth = 760;

  final int qty;
  final ValueChanged<int> onStep;

  /// `null` : la seule carte du deck.
  final VoidCallback? onRemove;

  /// Largeur de la ligne des filtres.
  final double rowWidth;

  /// Largeurs à partir desquelles « Exemplaires » et « Retirer du deck »
  /// s'écrivent (FT-139 : plus tôt cédées quand la ligne est chargée).
  final double labelFrom;
  final double linkFrom;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final s = AppStrings.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        Container(
          key: ForgeKeys.copiesDivider,
          width: 1,
          height: 20,
          color: c.bd,
        ),
        if (rowWidth >= labelFrom)
          Text(
            s.copiesStepperLabel,
            maxLines: 1,
            style: ForgeText.ui(ForgeSize.body, color: c.fg3),
          ),
        CopiesStepper(
          key: ForgeKeys.copiesStepper,
          minusKey: ForgeKeys.copiesMinus,
          plusKey: ForgeKeys.copiesPlus,
          qty: qty,
          onQty: (next) => onStep(next - qty),
          semanticsLabel: s.copiesStepperSemantics(qty),
          minusLabel: s.removeCopyLabel,
          plusLabel: s.addCopyLabel,
        ),
        RemoveFromDeckLink(
          key: ForgeKeys.removeFromDeck,
          onTap: onRemove,
          iconOnly: rowWidth < linkFrom,
        ),
      ],
    );
  }
}
