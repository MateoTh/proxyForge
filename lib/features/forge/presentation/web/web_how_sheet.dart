import 'package:flutter/material.dart';

import '../mobile/mobile_keys.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';
import '../widgets/forge_buttons.dart';
import 'web_formats.dart';
import 'web_steps.dart';

/// FT-089 : feuille « Comment ça marche » de l'accueil téléphone (A2b).
/// « Essayer avec un exemple » charge l'exemple et referme la feuille.
abstract final class WebHowSheet {
  static Future<void> show(
    BuildContext context, {
    required VoidCallback onTryExample,
  }) {
    final c = ForgeColors.of(context);
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: c.sf,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => _Sheet(
        onExample: () {
          Navigator.of(sheetContext).pop();
          onTryExample();
        },
      ),
    );
  }
}

class _Sheet extends StatelessWidget {
  const _Sheet({required this.onExample});

  final VoidCallback onExample;

  static const _icons = [
    ForgeIcons.file,
    ForgeIcons.scissors,
    ForgeIcons.layers,
    ForgeIcons.card,
    ForgeIcons.languages,
  ];

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final maxHeight = MediaQuery.sizeOf(context).height * .9;
    return ConstrainedBox(
      key: MobileKeys.webHowSheet,
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 8),
              Center(
                child: Container(
                  width: 36,
                  height: 5,
                  decoration: BoxDecoration(
                    color: c.bd,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 6, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        webHowItWorksLabel,
                        style: ForgeText.ui(
                          17,
                          color: c.fg1,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ),
                    SizedBox.square(
                      dimension: 44,
                      child: IconButton(
                        tooltip: 'Fermer',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Icon(ForgeIcons.x, size: 20, color: c.fg3),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 16,
                  children: [
                    for (final (i, (title, text)) in webSteps.indexed)
                      WebStepItem(
                        n: i + 1,
                        title: title,
                        text: text,
                        large: true,
                      ),
                  ],
                ),
              ),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: c.sf2,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: c.hl),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 9,
                  children: [
                    Text(
                      webDeliverablesTitle,
                      style: ForgeText.ui(
                        12,
                        color: c.fg3,
                        weight: FontWeight.w600,
                      ).copyWith(letterSpacing: 0.05 * 12),
                    ),
                    for (final (i, d) in webDeliverables.indexed)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 10,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 1),
                            child: Icon(_icons[i], size: 16, color: c.fg3),
                          ),
                          Expanded(
                            child: Text(
                              d,
                              style: ForgeText.ui(
                                13.5,
                                color: c.fg2,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: ForgeTonalButton(
                  key: MobileKeys.webHowSheetTry,
                  label: webTryExampleLabel,
                  icon: ForgeIcons.sparkles,
                  height: 48,
                  radius: 12,
                  fontSize: 15,
                  expand: true,
                  onPressed: onExample,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
