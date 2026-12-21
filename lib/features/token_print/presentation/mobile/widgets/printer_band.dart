import '../../../../../l10n/app_strings.dart';

import 'package:flutter/material.dart';

import '../../../../forge/presentation/theme/forge_colors.dart';
import '../../../../forge/presentation/theme/forge_icons.dart';
import '../../../../forge/presentation/theme/forge_text.dart';
import '../token_print_keys.dart';

/// Bandeau imprimante (FT-104, TH1) : pleine largeur sous la barre, 52 de
/// haut, fond `sf`, filet bas `bd` ; « GB03 » gras + « connectée » quand la
/// liaison est établie (FT-072), sinon « Aucune imprimante » ; lien
/// « Changer » / « Choisir ». Tout le bandeau ouvre la feuille Imprimante.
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
          border: Border(bottom: BorderSide(color: c.bd)),
        ),
        child: InkWell(
          onTap: onChoose,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              spacing: 10,
              children: [
                Icon(
                  ForgeIcons.printer,
                  size: 18,
                  color: name == null ? c.fg3 : c.ok,
                ),
                if (name != null)
                  Text(
                    name,
                    style: ForgeText.ui(
                      ForgeSize.body,
                      color: c.fg1,
                      weight: FontWeight.w700,
                    ),
                  ),
                Expanded(
                  child: Text(
                    name == null
                        ? AppStrings.of(context).noPrinterLabel
                        : AppStrings.of(context).connectedSuffix.trim(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ForgeText.ui(ForgeSize.body, color: c.fg3),
                  ),
                ),
                SizedBox(
                  height: 44,
                  child: Center(
                    widthFactor: 1,
                    child: Text(
                      name == null
                          ? AppStrings.of(context).choosePrinterLabel
                          : AppStrings.of(context).changePrinterLabel,
                      style: ForgeText.ui(ForgeSize.body, color: c.fg1)
                          .copyWith(
                            decoration: TextDecoration.underline,
                            decorationColor: c.fg1,
                          ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
