import '../../../../../l10n/app_strings.dart';

import 'package:flutter/material.dart';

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
                  title: AppStrings.of(context).deckFlowTitle,
                  subtitle: AppStrings.of(context).deckFlowSubtitle,
                  onTap: onDeck,
                ),
                MobileHomeEntry(
                  rowKey: TokenPrintKeys.tokensEntry,
                  icon: ForgeIcons.printer,
                  title: AppStrings.of(context).tokensFlowTitle,
                  subtitle: AppStrings.of(context).tokensFlowSubtitle,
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

/// Ligne d'imprimante dans l'entrée Jetons (MB1) : mono `caption` `fg3`
/// « GB03 · dernière utilisée », ou « Aucune imprimante associée ».
class _PrinterStatus extends StatelessWidget {
  const _PrinterStatus({required this.printer});

  final SavedPrinter? printer;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final printer = this.printer;
    return Text(
      printer == null
          ? AppStrings.of(context).noAssociatedPrinter
          : '${printer.name} $lastUsedPrinterSuffix',
      key: TokenPrintKeys.printerStatus,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: ForgeText.mono(ForgeSize.caption, color: c.fg3),
    );
  }
}
