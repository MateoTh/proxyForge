import 'package:flutter/material.dart';

import '../forge_keys.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';
import 'web_formats.dart';

/// Pastille numérotée des étapes (28 `prbg`, chiffre mono `prt`).
class WebStepNumber extends StatelessWidget {
  const WebStepNumber(this.n, {super.key, this.size = 28, this.muted = false});

  final int n;
  final double size;

  /// Étape à venir du fil (pastille `hl`, chiffre `fg2`).
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: muted ? c.hl : c.prbg,
      ),
      child: Text(
        '$n',
        style: ForgeText.mono(
          size >= 28 ? 13 : 11,
          color: muted ? c.fg2 : c.prt,
          weight: FontWeight.w600,
          height: 1,
        ),
      ),
    );
  }
}

/// Une étape : pastille, titre, texte.
class WebStepItem extends StatelessWidget {
  const WebStepItem({
    super.key,
    required this.n,
    required this.title,
    required this.text,
    this.large = false,
  });

  final int n;
  final String title;
  final String text;

  /// Feuille mobile : titre 15, texte 14 (sinon 14 / 13).
  final bool large;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        WebStepNumber(n),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              Text(
                title,
                style: ForgeText.ui(
                  large ? 15 : 14,
                  color: c.fg1,
                  weight: FontWeight.w600,
                ),
              ),
              Text(
                text,
                style: ForgeText.ui(
                  large ? 14 : 13,
                  color: c.fg3,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// FT-089 : les trois étapes en cartes (A1). [width] est la largeur utile,
/// calculée au-dessus du défilement : *n* = min(3, ⌊(largeur + 16) / 236⌋)
/// cartes par rangée, qui se partagent la rangée (`flex: 1 1 220px`).
class WebSteps extends StatelessWidget {
  const WebSteps({super.key, required this.width});

  final double width;

  static const double gap = 16;
  static const double minCard = 220;

  static int perRow(double width) =>
      ((width + gap) / (minCard + gap)).floor().clamp(1, 3);

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final n = perRow(width);
    final cards = [
      for (final (i, (title, text)) in webSteps.indexed)
        Container(
          key: ForgeKeys.webStepCard,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: c.sf,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: c.hl),
          ),
          child: WebStepItem(n: i + 1, title: title, text: text),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gap,
      children: [
        for (var start = 0; start < cards.length; start += n)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: gap,
              children: [
                for (final card in cards.skip(start).take(n))
                  Expanded(child: card),
              ],
            ),
          ),
      ],
    );
  }
}

/// FT-089 : fil d'étapes compact de l'état « prêt » (A3).
class WebStepTrail extends StatelessWidget {
  const WebStepTrail({super.key});

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    Widget dash() => Container(width: 24, height: 1, color: c.bd);
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            Icon(ForgeIcons.checkCircle, size: 16, color: c.ok),
            Text(webTrailPasted, style: ForgeText.ui(13, color: c.fg2)),
          ],
        ),
        dash(),
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            const WebStepNumber(2, size: 20),
            Text.rich(
              TextSpan(
                text: '$webTrailChoose ',
                style: ForgeText.ui(13, color: c.fg1, weight: FontWeight.w500),
                children: [
                  TextSpan(
                    text: webTrailOptional,
                    style: ForgeText.ui(13, color: c.fg3),
                  ),
                ],
              ),
            ),
          ],
        ),
        dash(),
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            const WebStepNumber(3, size: 20, muted: true),
            Text(webTrailForge, style: ForgeText.ui(13, color: c.fg3)),
          ],
        ),
      ],
    );
  }
}
