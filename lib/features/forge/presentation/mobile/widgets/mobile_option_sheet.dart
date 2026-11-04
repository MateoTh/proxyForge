import 'package:flutter/material.dart';

import '../../theme/forge_colors.dart';
import '../../theme/forge_icons.dart';
import '../../theme/forge_text.dart';
import 'mobile_rows.dart';

/// Une option de la feuille : valeur, libellé, clé de test.
class SheetOption<T> {
  const SheetOption(this.value, this.label, {this.key, this.detail});

  final T value;
  final String label;
  final Key? key;

  /// FT-079 : code mono à droite (`FR`).
  final String? detail;
}

/// Feuille d'options (FT-047) : cadre de la feuille des impressions (`sf`,
/// radius 20, poignée 36 × 5, ombre) + titre 17/600 + groupe de lignes 52
/// avec coche `pr` sur la courante. Choisir appelle [onSelect] et ferme.
Future<void> showMobileOptionSheet<T>(
  BuildContext context, {
  required String title,
  required List<SheetOption<T>> options,
  required T selected,
  required ValueChanged<T> onSelect,
  String? note,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: ForgeColors.of(context).scrim,
    isScrollControlled: true,
    builder: (context) => _OptionSheet<T>(
      title: title,
      options: options,
      selected: selected,
      note: note,
      onSelect: (v) {
        Navigator.of(context).pop();
        onSelect(v);
      },
    ),
  );
}

class _OptionSheet<T> extends StatelessWidget {
  const _OptionSheet({
    required this.title,
    required this.options,
    required this.selected,
    required this.onSelect,
    this.note,
  });

  /// FT-079 : note sous les options.
  final String? note;
  final String title;
  final List<SheetOption<T>> options;
  final T selected;
  final ValueChanged<T> onSelect;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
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
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
              child: Text(
                title,
                style: ForgeText.ui(
                  17,
                  color: c.fg1,
                  weight: FontWeight.w600,
                ).copyWith(letterSpacing: -0.01 * 17),
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 10,
                  children: [
                    MobileRowGroup(
                      children: [
                        for (final o in options)
                          InkWell(
                            key: o.key,
                            onTap: () => onSelect(o.value),
                            child: SizedBox(
                              height: MobileNavRow.height,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                child: Row(
                                  spacing: 12,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        o.label,
                                        style: ForgeText.ui(15, color: c.fg1),
                                      ),
                                    ),
                                    if (o.detail case final detail?)
                                      Text(
                                        detail,
                                        style: ForgeText.mono(
                                          12.5,
                                          color: c.fg4,
                                        ),
                                      ),
                                    if (o.value == selected)
                                      Icon(
                                        ForgeIcons.check,
                                        size: 20,
                                        color: c.pr,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (note case final note?)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Text(
                          note,
                          style: ForgeText.ui(12.5, color: c.fg3, height: 1.4),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
