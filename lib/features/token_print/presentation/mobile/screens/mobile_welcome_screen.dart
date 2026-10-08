import 'package:flutter/material.dart';

import '../../../../forge/presentation/mobile/mobile_formats.dart';
import '../../../../forge/presentation/mobile/widgets/mobile_top_bar.dart';
import '../../../../forge/presentation/theme/forge_colors.dart';
import '../../../../forge/presentation/theme/forge_icons.dart';
import '../../../../forge/presentation/theme/forge_text.dart';
import '../../../domain/models/token_print_prefs.dart';
import '../token_print_formats.dart';
import '../token_print_keys.dart';
import '../widgets/mobile_home_entry.dart';

/// Accueil mobile (FT-070, maquette jetons rangée 1) : barre marque seule
/// (sans engrenage, FT-073 — chaque section a ses réglages), entrées
/// « Proxies d'un deck » et « Jetons thermiques », cette dernière suivie de
/// l'imprimante associée.
class MobileWelcomeScreen extends StatelessWidget {
  const MobileWelcomeScreen({
    super.key,
    required this.printer,
    required this.onDeck,
    required this.onTokens,
  });

  final SavedPrinter? printer;
  final VoidCallback onDeck;
  final VoidCallback onTokens;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const MobileTopBar(onSettings: null, showSettings: false),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                MobileHomeEntry(
                  key: TokenPrintKeys.deckEntry,
                  icon: ForgeIcons.fileText,
                  title: deckFlowTitle,
                  subtitle: deckFlowSubtitle,
                  onTap: onDeck,
                ),
                MobileHomeEntry(
                  rowKey: TokenPrintKeys.tokensEntry,
                  icon: ForgeIcons.printer,
                  title: tokensFlowTitle,
                  subtitle: tokensFlowSubtitle,
                  onTap: onTokens,
                  footer: _PrinterStatus(printer: printer),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Ligne d'état 40 sous l'entrée Jetons : pastille `ok` + nom mono +
/// « · dernière utilisée », ou pastille creuse + « Aucune imprimante
/// associée ».
class _PrinterStatus extends StatelessWidget {
  const _PrinterStatus({required this.printer});

  final SavedPrinter? printer;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final printer = this.printer;
    final text = ForgeText.ui(13, color: c.fg3);
    return Container(
      key: TokenPrintKeys.printerStatus,
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.hl)),
      ),
      child: Row(
        spacing: 8,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: printer == null ? null : c.ok,
              border: printer == null
                  ? Border.all(color: c.bd, width: 1.5)
                  : null,
            ),
          ),
          if (printer == null)
            Flexible(
              child: Text(
                noAssociatedPrinter,
                overflow: TextOverflow.ellipsis,
                style: text,
              ),
            )
          else ...[
            Flexible(
              child: Text(
                printer.name,
                overflow: TextOverflow.ellipsis,
                style: ForgeText.mono(
                  12.5,
                  color: c.fg2,
                  weight: FontWeight.w500,
                ),
              ),
            ),
            Text(lastUsedPrinterSuffix, style: text),
          ],
        ],
      ),
    );
  }
}
