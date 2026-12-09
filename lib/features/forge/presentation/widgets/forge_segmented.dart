import 'package:flutter/material.dart';

import '../forge_keys.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';

/// Contrôle segmenté de la maquette (FT-012, artboard D) : h 32, rayon 0
/// (FT-091), séparateurs `bd` ; l'option choisie en inverse `fg1` / `bg` +
/// coche 14, les autres en `fg3`. [expand] occupe
/// toute la largeur (Sortie) : le segment sélectionné garde sa largeur
/// naturelle, les autres se partagent le reste, comme la maquette ; sinon
/// largeur au contenu.
class ForgeSegmented<T> extends StatelessWidget {
  const ForgeSegmented({
    super.key,
    required this.values,
    required this.selected,
    required this.label,
    required this.onChanged,
    this.expand = false,
    this.equal = false,
    this.horizontalPadding = 10,
    this.height = 32,
    this.tooltip,
    this.marked,
    this.markKey,
  });

  final List<T> values;
  final T selected;
  final String Function(T value) label;
  final ValueChanged<T> onChanged;
  final bool expand;

  /// Avec [expand] : tous les segments à parts égales (Réglages v2, FT-032),
  /// sélectionné compris.
  final bool equal;
  final double horizontalPadding;

  /// 32 dans les Réglages, 28 dans l'en-tête de la section Jetons.
  final double height;

  /// FT-058 : message au survol d'un segment, s'il est fourni.
  final String Function(T value)? tooltip;

  /// FT-060 : segment qui porte un point `pr` de 6 px après son libellé
  /// (onglet `Rendu` quand une valeur diffère du défaut) ; [markKey] l'identifie.
  final T? marked;
  final Key? markKey;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.sf,
        border: Border.all(color: c.bd),
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        children: [
          for (final (i, value) in values.indexed)
            _wrap(
              value == selected,
              _tip(
                value,
                InkWell(
                  key: ForgeKeys.segment(value as Object),
                  onTap: () => onChanged(value),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                    ),
                    decoration: BoxDecoration(
                      color: value == selected ? c.fg1 : null,
                      border: i == 0
                          ? null
                          : Border(left: BorderSide(color: c.bd)),
                    ),
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 5,
                      children: [
                        if (value == selected)
                          Icon(ForgeIcons.check, size: 14, color: c.bg),
                        Flexible(
                          child: Text(
                            label(value),
                            overflow: TextOverflow.ellipsis,
                            style: ForgeText.ui(
                              13,
                              color: value == selected ? c.bg : c.fg3,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (marked != null && value == marked)
                          Container(
                            key: markKey,
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: value == selected ? c.bg : c.fg1,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _tip(T value, Widget child) {
    final message = tooltip?.call(value);
    if (message == null) return child;
    return Tooltip(message: message, child: child);
  }

  Widget _wrap(bool isSelected, Widget child) =>
      expand && (equal || !isSelected) ? Expanded(child: child) : child;
}
