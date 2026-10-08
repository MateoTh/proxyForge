import 'package:flutter/material.dart';

import '../../../../forge/presentation/theme/forge_colors.dart';
import '../../../../forge/presentation/theme/forge_icons.dart';
import '../../../../forge/presentation/theme/forge_text.dart';
import '../token_print_formats.dart';
import '../token_print_keys.dart';

/// Bandeau imprimante 52 (maquette rangées 2 et 10) : « GB03 connectée » +
/// pastille `ok` quand la liaison est établie (FT-072), sinon « Aucune
/// imprimante · Choisir » (FT-071). Tap → feuille Imprimante.
class PrinterBand extends StatelessWidget {
  const PrinterBand({super.key, required this.onChoose, this.connectedName});

  final VoidCallback? onChoose;

  /// Nom de l'imprimante connectée ; `null` : aucune liaison.
  final String? connectedName;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final name = connectedName;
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
                Icon(
                  ForgeIcons.printer,
                  size: 18,
                  color: name == null ? c.fg4 : c.fg3,
                ),
                if (name == null) ...[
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
                ] else ...[
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Flexible(
                          child: Text(
                            name,
                            overflow: TextOverflow.ellipsis,
                            style: ForgeText.mono(
                              14,
                              color: c.fg1,
                              weight: FontWeight.w500,
                            ),
                          ),
                        ),
                        Text(
                          connectedSuffix,
                          style: ForgeText.ui(15, color: c.fg1),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: c.ok,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
                Icon(Icons.chevron_right, size: 20, color: c.fg4),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
