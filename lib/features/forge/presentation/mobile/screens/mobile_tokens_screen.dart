import 'package:flutter/material.dart';

import '../../../domain/models/deck_entry.dart';
import '../../../domain/models/printing.dart';
import '../../cubit/forge_state.dart';
import '../../formats.dart';
import '../../theme/forge_colors.dart';
import '../../theme/forge_icons.dart';
import '../../theme/forge_text.dart';
import '../../widgets/card_tile.dart' show ThumbnailImage;
import '../mobile_formats.dart';
import '../mobile_keys.dart';
import '../widgets/back_picker_sheet.dart';
import '../widgets/mobile_buttons.dart';
import '../widgets/mobile_footer.dart';
import '../widgets/mobile_rows.dart';
import '../widgets/mobile_tabs.dart';
import '../widgets/mobile_token_row.dart';
import '../widgets/printings_sheet.dart';

/// Écran Jetons autonome (FT-048 refondu par FT-049) : retour → Repos,
/// segmenté Simple face / Recto-verso, une ligne par jeton (vignette →
/// feuille des impressions, lien Dos → feuille du dos, compteur, case),
/// pied « Forger N cartes + M jetons ».
class MobileTokensScreen extends StatelessWidget {
  const MobileTokensScreen({
    super.key,
    required this.state,
    required this.thumbnailImage,
    required this.onBack,
    required this.onToggle,
    required this.onQty,
    required this.onCheckAll,
    required this.onForge,
    required this.onStyle,
    required this.onPickBack,
    required this.onMode,
    required this.onCloseCard,
    required this.onSelect,
    required this.onRetry,
    required this.onCloseBackPicker,
    required this.onSetBack,
  });

  final ForgeState state;
  final ThumbnailImage thumbnailImage;
  final VoidCallback onBack;
  final void Function(CardKey key) onToggle;
  final void Function(CardKey key, int qty) onQty;
  final ValueChanged<bool> onCheckAll;
  final VoidCallback onForge;

  /// Vignette / nom : feuille des impressions du jeton.
  final void Function(CardKey key) onStyle;

  /// Lien « Dos » : feuille de choix du dos.
  final void Function(CardKey key) onPickBack;

  /// Segmenté : `true` = recto-verso.
  final ValueChanged<bool> onMode;
  final VoidCallback onCloseCard;
  final void Function(ArtworkVariant variant) onSelect;
  final VoidCallback onRetry;
  final VoidCallback onCloseBackPicker;
  final void Function(CardKey front, CardKey? back) onSetBack;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final preview = state.preview!;
    final anyEnabled = preview.tokens.any((t) => t.enabled);
    final count = preview.tokensLoading
        ? tokenDetecting
        : detectedCountLabel(preview.tokens.length);
    final backPicker = preview.backPicker;
    return Stack(
      children: [
        Column(
          children: [
            _Header(onBack: onBack, count: count),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: MobileTabs<TokenMode>(
                values: TokenMode.values,
                selected: preview.tokenDuplex
                    ? TokenMode.duplex
                    : TokenMode.single,
                label: tokenModeLabel,
                keyFor: MobileKeys.tokenModeTab,
                onSelect: (m) => onMode(m == TokenMode.duplex),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          tokensSectionLabel,
                          style: ForgeText.ui(
                            13,
                            color: c.fg3,
                            weight: FontWeight.w600,
                          ).copyWith(letterSpacing: 0.05 * 13),
                        ),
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
                              thumbnailImage: thumbnailImage,
                              onToggle: () => onToggle(t.key),
                              onQty: (qty) => onQty(t.key, qty),
                              onStyle: () => onStyle(t.key),
                              backLabel: preview.tokenDuplex && t.enabled
                                  ? tokenBackLabel(preview, t)
                                  : null,
                              onBack: t.card.dfc
                                  ? null
                                  : () => onPickBack(t.key),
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
        ),
        if (backPicker != null) ...[
          Positioned.fill(
            child: GestureDetector(
              key: MobileKeys.backSheetScrim,
              behavior: HitTestBehavior.opaque,
              onTap: onCloseBackPicker,
              child: ColoredBox(color: c.scrim),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: BackPickerSheet(
              preview: preview,
              front: backPicker,
              onClose: onCloseBackPicker,
              onSelect: (back) {
                onSetBack(backPicker, back);
                onCloseBackPicker();
              },
            ),
          ),
        ] else if (preview.open != null) ...[
          Positioned.fill(
            child: GestureDetector(
              key: MobileKeys.sheetScrim,
              behavior: HitTestBehavior.opaque,
              onTap: onCloseCard,
              child: ColoredBox(color: c.scrim),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: PrintingsSheet(
              preview: preview,
              thumbnailImage: thumbnailImage,
              onClose: onCloseCard,
              onSelect: onSelect,
              onRetry: onRetry,
            ),
          ),
        ],
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onBack, required this.count});

  final VoidCallback onBack;
  final String count;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return SizedBox(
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
    );
  }
}
