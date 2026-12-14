import 'package:flutter/material.dart';

import '../../theme/forge_colors.dart';
import '../../theme/forge_shadow.dart';
import '../../theme/forge_text.dart';

/// Segmenté d'onglets (maquette rangée 10 : 36 px, `padding 3`, rayon 0
/// (FT-091), fond `sf2`, 14/700 ; actif : fond `sf`, `fg1`, ombre Forge).
class MobileTabs<T> extends StatelessWidget {
  const MobileTabs({
    super.key,
    required this.values,
    required this.selected,
    required this.label,
    required this.onSelect,
    this.keyFor,
  });

  final List<T> values;
  final T selected;
  final String Function(T value) label;
  final ValueChanged<T> onSelect;
  final Key Function(T value)? keyFor;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      height: 36,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: c.sf2),
      child: Row(
        children: [
          for (final v in values)
            Expanded(
              child: GestureDetector(
                key: keyFor?.call(v),
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelect(v),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: v == selected ? c.sf : Colors.transparent,
                    boxShadow: v == selected
                        ? ForgeShadow.ofColors(ForgeColors.of(context))
                        : null,
                  ),
                  child: Text(
                    label(v),
                    style: ForgeText.ui(
                      14,
                      color: v == selected ? c.fg1 : c.fg3,
                      weight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
