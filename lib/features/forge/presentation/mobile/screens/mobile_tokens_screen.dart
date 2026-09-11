import 'package:flutter/material.dart';

import '../../../domain/models/deck_entry.dart';
import '../../cubit/forge_state.dart';
import '../../formats.dart';
import '../../theme/forge_colors.dart';
import '../../theme/forge_icons.dart';
import '../../theme/forge_text.dart';
import '../mobile_formats.dart';
import '../mobile_keys.dart';
import '../widgets/mobile_buttons.dart';
import '../widgets/mobile_footer.dart';
import '../widgets/mobile_rows.dart';
import '../widgets/mobile_token_row.dart';

/// Écran Jetons (maquette rangée 9, FT-048) : sous-écran de l'Aperçu —
/// aperçu estompé des cartes, jetons détectés (case, créateurs, compteur),
/// « Tout décocher / cocher », pied « Forger N cartes + M jetons ».
class MobileTokensScreen extends StatelessWidget {
  const MobileTokensScreen({
    super.key,
    required this.state,
    required this.onBack,
    required this.onToggle,
    required this.onQty,
    required this.onCheckAll,
    required this.onForge,
  });

  final ForgeState state;
  final VoidCallback onBack;
  final void Function(CardKey key) onToggle;
  final void Function(CardKey key, int qty) onQty;
  final ValueChanged<bool> onCheckAll;
  final VoidCallback onForge;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final preview = state.preview!;
    final anyEnabled = preview.tokens.any((t) => t.enabled);
    final count = preview.tokensLoading
        ? tokenDetecting
        : detectedCountLabel(preview.tokens.length);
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
                    key: MobileKeys.tokensBack,
                    onPressed: onBack,
                    padding: EdgeInsets.zero,
                    style: IconButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: Icon(Icons.chevron_left, size: 26, color: c.prt),
                  ),
                ),
                Text(
                  tokensTitle,
                  style: ForgeText.ui(
                    17,
                    color: c.fg1,
                    weight: FontWeight.w600,
                  ).copyWith(letterSpacing: -0.02 * 17),
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Text(count, style: ForgeText.ui(13, color: c.fg3)),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [
                _CardsPeek(preview: preview),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _SectionTitle(tokensSectionLabel),
                        GestureDetector(
                          key: MobileKeys.tokensCheckAll,
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onCheckAll(!anyEnabled),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Text(
                              anyEnabled
                                  ? tokenUncheckAllLabel
                                  : tokenCheckAllLabel,
                              style: ForgeText.ui(
                                13,
                                color: c.prt,
                                weight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (preview.tokens.isNotEmpty)
                      MobileRowGroup(
                        children: [
                          for (final t in preview.tokens)
                            MobileTokenRow(
                              token: t,
                              subtitle: creatorsLabel(preview, t),
                              onToggle: () => onToggle(t.key),
                              onQty: (qty) => onQty(t.key, qty),
                            ),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        MobileFooter(
          child: MobilePrimaryButton(
            key: MobileKeys.tokensForgeButton,
            label: forgeTokensLabel(
              preview.summary.cardCount,
              preview.tokenCount,
            ),
            icon: ForgeIcons.hammer,
            onPressed: state.canForge ? onForge : null,
          ),
        ),
      ],
    );
  }
}

/// « CARTES · 71 » et les quatre premières cartes en tuiles texte, rognées à
/// 96 px et estompées vers le bas (maquette : `mask-image`).
class _CardsPeek extends StatelessWidget {
  const _CardsPeek({required this.preview});

  final PreviewState preview;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final cards = preview.cards.take(4).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _SectionTitle(cardsSectionLabel),
            Text(
              '${preview.summary.cardCount}',
              style: ForgeText.ui(13, color: c.fg4),
            ),
          ],
        ),
        SizedBox(
          height: 96,
          child: ShaderMask(
            shaderCallback: (rect) => const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.black, Colors.black, Colors.transparent],
              stops: [0, .4, 1],
            ).createShader(rect),
            blendMode: BlendMode.dstIn,
            child: ClipRect(
              child: GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 63 / 88,
                physics: const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                children: [
                  for (final card in cards)
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: c.sf2,
                        border: Border.all(color: c.hl),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            card.name,
                            style: ForgeText.ui(
                              12.5,
                              color: c.fg2,
                              weight: FontWeight.w500,
                              height: 1.3,
                            ),
                          ),
                          Text(
                            card.code,
                            style: ForgeText.mono(11, color: c.fg4),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Text(
      title,
      style: ForgeText.ui(
        13,
        color: c.fg3,
        weight: FontWeight.w600,
      ).copyWith(letterSpacing: 0.05 * 13),
    );
  }
}
