import 'package:flutter/material.dart';

import '../../../../forge/presentation/theme/forge_colors.dart';
import '../../../../forge/presentation/theme/forge_icons.dart';
import '../../../../forge/presentation/theme/forge_text.dart';
import '../token_print_formats.dart';
import '../token_print_keys.dart';

/// Bandeau imprimante 52 (FT-071, maquette rangées 2 et 10). FT-071 : état
/// « Aucune imprimante · Choisir » seul ; l'état connecté vient avec FT-072.
class PrinterBand extends StatelessWidget {
  const PrinterBand({super.key, required this.onChoose});

  /// `null` : affiché, sans action (FT-072).
  final VoidCallback? onChoose;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Material(
      type: MaterialType.transparency,
      child: Ink(
        key: TokenPrintKeys.printerBand,
        height: 52,
        decoration: BoxDecoration(
          color: c.sf,
          border: Border.all(color: c.hl),
          borderRadius: BorderRadius.circular(12),
        ),
        child: InkWell(
          onTap: onChoose,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.only(left: 16, right: 12),
            child: Row(
              spacing: 12,
              children: [
                Icon(ForgeIcons.printer, size: 18, color: c.fg4),
                Expanded(
                  child: Text(
                    noPrinterLabel,
                    overflow: TextOverflow.ellipsis,
                    style: ForgeText.ui(15, color: c.fg3),
                  ),
                ),
                Text(
                  choosePrinterLabel,
                  style: ForgeText.ui(
                    14,
                    color: c.prt,
                    weight: FontWeight.w500,
                  ),
                ),
                Icon(Icons.chevron_right, size: 20, color: c.fg4),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
