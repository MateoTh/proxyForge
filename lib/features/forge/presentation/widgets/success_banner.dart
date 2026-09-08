import 'package:flutter/material.dart';

import '../cubit/forge_state.dart';
import '../formats.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';
import 'forge_buttons.dart';

/// « deck-test.zip — 71 fichiers, 412 Mo » + chemin + Révéler / Nouvelle.
class SuccessBanner extends StatelessWidget {
  const SuccessBanner({
    super.key,
    required this.outcome,
    required this.onReveal,
    required this.onNewDecklist,
  });

  final ForgeOutcome outcome;
  final VoidCallback onReveal;
  final VoidCallback onNewDecklist;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final platform = Theme.of(context).platform;
    // FT-011 : le ZIP d'abord ; sans ZIP (PDF seul), le PDF — rendu
    // provisoire jusqu'à l'écran Terminé à deux fichiers de FT-012.
    final zip = outcome.zip;
    final pdf = outcome.pdf;
    final name = zip?.name ?? pdf?.name ?? '';
    final path = outcome.revealPath ?? '';
    final detail = zip != null
        ? '— ${zip.fileCount} fichiers, ${formatBytes(zip.bytes)}'
        : pdf != null
        ? '— ${pdf.pageCount} pages, ${formatBytes(pdf.bytes)}'
        : '';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: c.okbg,
        border: Border.all(color: c.ok),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        spacing: 16,
        children: [
          Icon(ForgeIcons.pkg, size: 24, color: c.ok),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 3,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  spacing: 10,
                  children: [
                    Flexible(
                      child: Text(
                        name,
                        overflow: TextOverflow.ellipsis,
                        style: ForgeText.mono(
                          15,
                          color: c.fg1,
                          weight: FontWeight.w500,
                        ),
                      ),
                    ),
                    Flexible(
                      child: Text(
                        detail,
                        overflow: TextOverflow.ellipsis,
                        style: ForgeText.ui(13, color: c.fg3),
                      ),
                    ),
                  ],
                ),
                Text(
                  path,
                  overflow: TextOverflow.ellipsis,
                  style: ForgeText.mono(12, color: c.fg3),
                ),
              ],
            ),
          ),
          Row(
            spacing: 8,
            children: [
              ForgePrimaryButton(
                label: revealLabel(platform),
                icon: ForgeIcons.folder,
                horizontalPadding: 16,
                onPressed: onReveal,
              ),
              ForgeSecondaryButton(
                label: 'Nouvelle decklist',
                height: 36,
                horizontalPadding: 14,
                onPressed: onNewDecklist,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
