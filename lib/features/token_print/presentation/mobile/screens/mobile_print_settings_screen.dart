import '../../../../../l10n/app_strings.dart';

import 'package:flutter/material.dart';

import '../../../../forge/presentation/theme/forge_colors.dart';
import '../../../../forge/presentation/theme/forge_text.dart';
import '../../../domain/models/thermal_settings.dart';
import '../../../domain/models/token_print_prefs.dart';
import '../token_print_keys.dart';

/// Réglages d'impression (FT-072, maquette rangée 8) : noirceur,
/// imprimante associée, papier.
class MobilePrintSettingsScreen extends StatelessWidget {
  const MobilePrintSettingsScreen({
    super.key,
    required this.prefs,
    required this.connected,
    required this.onBack,
    required this.onDensity,
    required this.onForget,
    required this.onChoose,
  });

  final TokenPrintPrefs prefs;

  /// La liaison avec l'imprimante associée est établie.
  final bool connected;
  final VoidCallback onBack;
  final ValueChanged<ThermalDensity> onDensity;
  final VoidCallback onForget;
  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final printer = prefs.printer;
    Widget section(String title, List<Widget> children) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Text(
            title,
            style: ForgeText.ui(
              13,
              color: c.fg3,
              weight: FontWeight.w700,
            ).copyWith(letterSpacing: 0.05 * 13),
          ),
        ),
        ...children,
      ],
    );
    BoxDecoration group() => BoxDecoration(
      color: c.sf,
      border: Border.all(color: c.bd),
    );
    return Column(
      children: [
        SizedBox(
          height: 52,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              spacing: 4,
              children: [
                SizedBox.square(
                  dimension: 44,
                  child: IconButton(
                    key: TokenPrintKeys.settingsBack,
                    onPressed: onBack,
                    padding: EdgeInsets.zero,
                    icon: Icon(Icons.chevron_left, size: 26, color: c.fg1),
                  ),
                ),
                Expanded(
                  child: Text(
                    AppStrings.of(context).printSettingsTitle,
                    overflow: TextOverflow.ellipsis,
                    style: ForgeText.ui(
                      17,
                      color: c.fg1,
                      weight: FontWeight.w700,
                    ).copyWith(letterSpacing: -0.02 * 17),
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            children: [
              section(AppStrings.of(context).densitySection, [
                Container(
                  height: 40,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: c.sf,
                    border: Border.all(color: c.bd),
                  ),
                  child: Row(
                    children: [
                      for (final (i, d) in ThermalDensity.values.indexed)
                        Expanded(
                          child: _DensityOption(
                            index: i,
                            selected: prefs.density == d,
                            onTap: () => onDensity(d),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Text(
                    AppStrings.of(context).densityHelp,
                    style: ForgeText.ui(12.5, color: c.fg4, height: 1.5),
                  ),
                ),
              ]),
              const SizedBox(height: 20),
              section(AppStrings.of(context).associatedPrinterSection, [
                Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: group(),
                  child: printer == null
                      ? InkWell(
                          key: TokenPrintKeys.choosePrinterRow,
                          onTap: onChoose,
                          child: SizedBox(
                            height: 52,
                            child: Padding(
                              padding: const EdgeInsets.only(
                                left: 16,
                                right: 12,
                              ),
                              child: Row(
                                spacing: 12,
                                children: [
                                  Icon(Icons.bluetooth, size: 18, color: c.fg4),
                                  Expanded(
                                    child: Text(
                                      AppStrings.of(context)
                                          .noAssociatedPrinter,
                                      overflow: TextOverflow.ellipsis,
                                      style: ForgeText.ui(15, color: c.fg3),
                                    ),
                                  ),
                                  Text(
                                    AppStrings.of(context).choosePrinterLabel,
                                    style: ForgeText.ui(
                                      14,
                                      color: c.fg1,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                  Icon(
                                    Icons.chevron_right,
                                    size: 20,
                                    color: c.fg4,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      : Column(
                          children: [
                            ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 60),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 10,
                                ),
                                child: Row(
                                  spacing: 12,
                                  children: [
                                    Icon(
                                      Icons.bluetooth,
                                      size: 18,
                                      color: c.fg3,
                                    ),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        spacing: 2,
                                        children: [
                                          Text(
                                            printer.name,
                                            style: ForgeText.mono(
                                              15,
                                              color: c.fg1,
                                              weight: FontWeight.w500,
                                            ),
                                          ),
                                          Text(
                                            AppStrings.of(context)
                                                .lastUsedLabel,
                                            style: ForgeText.ui(
                                              12.5,
                                              color: c.fg3,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (connected)
                                      Row(
                                        spacing: 6,
                                        children: [
                                          Container(
                                            width: 8,
                                            height: 8,
                                            decoration: BoxDecoration(
                                              color: c.ok,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          Text(
                                            AppStrings.of(context)
                                                .connectedLabel,
                                            style: ForgeText.ui(
                                              13,
                                              color: c.fg3,
                                            ),
                                          ),
                                        ],
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            Divider(height: 1, thickness: 1, color: c.bd),
                            InkWell(
                              key: TokenPrintKeys.forgetPrinter,
                              onTap: onForget,
                              child: SizedBox(
                                height: 52,
                                width: double.infinity,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      AppStrings.of(context).forgetPrinterLabel,
                                      style: ForgeText.ui(15, color: c.er),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              ]),
              const SizedBox(height: 20),
              section(AppStrings.of(context).paperSection, [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: group(),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 12,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Icon(Icons.info_outline, size: 16, color: c.fg4),
                      ),
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            style: ForgeText.ui(
                              13.5,
                              color: c.fg3,
                              height: 1.5,
                            ),
                            children: [
                              TextSpan(
                                text: AppStrings.of(context).paperNoteBefore,
                              ),
                              TextSpan(
                                text: AppStrings.of(context).paperNoteSize,
                                style: ForgeText.mono(12.5, color: c.fg3),
                              ),
                              TextSpan(
                                text: AppStrings.of(context).paperNoteAfter,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ]),
            ],
          ),
        ),
      ],
    );
  }
}

class _DensityOption extends StatelessWidget {
  const _DensityOption({
    required this.index,
    required this.selected,
    required this.onTap,
  });

  final int index;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return InkWell(
      key: TokenPrintKeys.densityOption(index),
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: selected ? c.fg1 : null,
          border: index == 0 ? null : Border(left: BorderSide(color: c.bd)),
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            if (selected) Icon(Icons.check, size: 16, color: c.bg),
            Text(
              AppStrings.of(context).densityLabel(index),
              style: ForgeText.ui(
                14,
                color: selected ? c.bg : c.fg3,
                weight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
