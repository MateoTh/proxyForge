import '../../../../l10n/app_strings.dart';

import 'package:flutter/material.dart';

import '../cubit/forge_state.dart';
import '../formats.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';
import 'game_scope.dart';

/// « Avertissements (n) », repliable, trois sections.
class WarningsPanel extends StatefulWidget {
  const WarningsPanel({super.key, required this.warnings, this.onHeaderTap});

  final ForgeWarnings warnings;

  /// Si fourni, l'en-tête délègue (Aperçu : repli vers la barre) au lieu de
  /// basculer ses sections.
  final VoidCallback? onHeaderTap;

  @override
  State<WarningsPanel> createState() => _WarningsPanelState();
}

class _WarningsPanelState extends State<WarningsPanel> {
  bool _expanded = true;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final w = widget.warnings;
    final sections = <Widget>[
      if (w.unrecognized.isNotEmpty)
        _Section(
          title: 'Lignes non reconnues',
          count: w.unrecognized.length,
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [for (final l in w.unrecognized) _Chip(l.raw)],
          ),
        ),
      if (w.notFound.isNotEmpty)
        _Section(
          title: GameScope.copyOf(context).notFoundTitle,
          count: w.notFound.length,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: [
              for (final card in w.notFound)
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _Chip(notFoundChip(card)),
                    Text(
                      AppStrings.of(context).ignoredCardLabel(card.name),
                      style: ForgeText.ui(12.5, color: c.fg3),
                    ),
                  ],
                ),
            ],
          ),
        ),
      if (w.mpcUnavailable > 0)
        _Section(
          title: AppStrings.of(context).mpcTitle,
          gap: 4,
          child: Text(
            AppStrings.of(context).mpcUnavailableHere(w.mpcUnavailable),
            style: ForgeText.ui(13, color: c.fg3),
          ),
        ),
      if (w.sheetFill case final fill?)
        _Section(
          title: AppStrings.of(context).sheetFillSectionTitle,
          gap: 4,
          child: Text(
            AppStrings.of(context).sheetFillText(fill),
            style: ForgeText.ui(13, color: c.fg3),
          ),
        ),
      if (w.upscaleSkipped case final reason?)
        _Section(
          title: AppStrings.of(context).upscaleSkippedTitle,
          gap: 4,
          child: Text.rich(
            TextSpan(
              text: AppStrings.of(context).upscaleSkippedLead(reason),
              children: [
                TextSpan(
                  text: '745×1040',
                  style: ForgeText.mono(12, color: c.fg3),
                ),
                const TextSpan(text: '.'),
              ],
            ),
            style: ForgeText.ui(13, color: c.fg3),
          ),
        ),
    ];

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.sf,
        border: Border.all(color: c.bd),
      ),
      child: Column(
        children: [
          InkWell(
            onTap:
                widget.onHeaderTap ??
                () => setState(() => _expanded = !_expanded),
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              decoration: BoxDecoration(
                border: _expanded
                    ? Border(bottom: BorderSide(color: c.bd))
                    : null,
              ),
              child: Row(
                spacing: 10,
                children: [
                  Icon(ForgeIcons.alert, size: 16, color: c.wa),
                  Text(
                    AppStrings.of(context).warningsLabel,
                    style: ForgeText.ui(
                      14,
                      color: c.fg1,
                      weight: FontWeight.w700,
                    ),
                  ),
                  Text('(${w.count})', style: ForgeText.mono(12, color: c.fg4)),
                  const Spacer(),
                  Icon(
                    _expanded ? ForgeIcons.chevUp : ForgeIcons.chevDown,
                    size: 16,
                    color: c.fg4,
                  ),
                ],
              ),
            ),
          ),
          if (_expanded)
            for (final (i, section) in sections.indexed)
              Container(
                decoration: BoxDecoration(
                  border: i == sections.length - 1
                      ? null
                      : Border(bottom: BorderSide(color: c.bd)),
                ),
                child: section,
              ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.child,
    this.count,
    this.gap = 8,
  });

  final String title;
  final int? count;
  final Widget child;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: gap,
        children: [
          Row(
            spacing: 4,
            children: [
              Text(
                title,
                style: ForgeText.ui(13, color: c.fg1, weight: FontWeight.w700),
              ),
              if (count != null)
                Text('($count)', style: ForgeText.mono(13, color: c.fg4)),
            ],
          ),
          child,
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: c.sf2,
        border: Border.all(color: c.bd),
      ),
      child: Text(text, style: ForgeText.mono(12.5, color: c.fg2)),
    );
  }
}
