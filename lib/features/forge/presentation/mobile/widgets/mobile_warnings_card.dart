import 'package:flutter/material.dart';

import '../../cubit/forge_state.dart';
import '../../formats.dart';
import '../../theme/forge_colors.dart';
import '../../theme/forge_icons.dart';
import '../../theme/forge_text.dart';
import '../mobile_formats.dart';
import '../mobile_keys.dart';

/// « Avertissements (n) » replié (maquette Terminé, ligne 48) ; au toucher,
/// les sections se déplient dans la même carte : lignes non reconnues,
/// introuvables, dernière feuille incomplète. L'upscale ignoré n'y est pas
/// (`mobileWarnings`).
class MobileWarningsCard extends StatefulWidget {
  const MobileWarningsCard({super.key, required this.warnings});

  /// Déjà filtrés par `mobileWarnings`.
  final ForgeWarnings warnings;

  @override
  State<MobileWarningsCard> createState() => _MobileWarningsCardState();
}

class _MobileWarningsCardState extends State<MobileWarningsCard> {
  bool _expanded = false;

  @override
  void didUpdateWidget(MobileWarningsCard old) {
    super.didUpdateWidget(old);
    if (old.warnings != widget.warnings) _expanded = false;
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final w = widget.warnings;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.sf,
        border: Border.all(color: c.hl),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            key: MobileKeys.warningsRow,
            onTap: () => setState(() => _expanded = !_expanded),
            child: SizedBox(
              height: 48,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  spacing: 10,
                  children: [
                    Icon(ForgeIcons.alert, size: 20, color: c.wa),
                    Text(
                      warningsLabel,
                      style: ForgeText.ui(
                        15,
                        color: c.fg1,
                        weight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      '(${w.count})',
                      style: ForgeText.mono(12, color: c.fg4),
                    ),
                    const Spacer(),
                    Icon(
                      _expanded ? ForgeIcons.chevUp : ForgeIcons.chevDown,
                      size: 20,
                      color: c.fg4,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [
                  if (w.unrecognized.isNotEmpty)
                    _Section(
                      title: unrecognizedSectionTitle,
                      count: w.unrecognized.length,
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final l in w.unrecognized) _Chip(l.raw),
                        ],
                      ),
                    ),
                  if (w.notFound.isNotEmpty)
                    _Section(
                      title: notFoundSectionTitle,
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
                                  ignoredCardLabel(card.name),
                                  style: ForgeText.ui(12.5, color: c.fg3),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  if (w.sheetFill case final fill?)
                    _Section(
                      title: sheetFillSectionTitle,
                      child: Text(
                        sheetFillText(fill),
                        style: ForgeText.ui(13, color: c.fg3, height: 1.5),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child, this.count});

  final String title;
  final int? count;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Row(
          spacing: 6,
          children: [
            Flexible(
              child: Text(
                title,
                overflow: TextOverflow.ellipsis,
                style: ForgeText.ui(
                  12,
                  color: c.fg3,
                  weight: FontWeight.w600,
                ).copyWith(letterSpacing: 0.05 * 12),
              ),
            ),
            if (count != null)
              Text('($count)', style: ForgeText.mono(12, color: c.fg4)),
          ],
        ),
        child,
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: c.sf2,
        border: Border.all(color: c.hl),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(label, style: ForgeText.mono(12, color: c.fg1)),
    );
  }
}
