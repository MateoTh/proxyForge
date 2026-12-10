import 'package:flutter/widgets.dart';

import '../../../domain/models/deck_entry.dart';
import '../../../domain/models/related_part.dart';
import '../../../domain/token_pairer.dart';
import '../../cubit/forge_state.dart';
import '../../formats.dart';
import '../../theme/forge_colors.dart';
import '../../theme/forge_text.dart';
import '../../widgets/card_tile.dart' show ThumbnailImage;
import '../../widgets/skeleton.dart';
import '../../theme/forge_icons.dart' show SpinningLoader;
import '../../widgets/token_section.dart' show TokenTile;
import '../mobile_formats.dart';
import '../mobile_keys.dart';
import 'mobile_tabs.dart';
import '../../widgets/card_format_scope.dart';

/// Section « Jetons » en fin de grille de l'Aperçu mobile (FT-103, MB11) :
/// en-tête 48 au filet bas, segmenté Simple face · Recto-verso (décision de
/// Matéo), tuiles desktop en variante tactile sur deux colonnes, aide.
class MobileTokenSection extends StatelessWidget {
  const MobileTokenSection({
    super.key,
    required this.preview,
    required this.thumbnailImage,
    required this.onMode,
    required this.onCheckAll,
    required this.onToggleTile,
    required this.onToggleToken,
    required this.onPairQty,
    required this.onBackAction,
    required this.onOpen,
  });

  final PreviewState preview;
  final ThumbnailImage thumbnailImage;
  final ValueChanged<bool> onMode;
  final ValueChanged<bool> onCheckAll;
  final void Function(TokenPairing pairing) onToggleTile;
  final void Function(CardKey key) onToggleToken;
  final void Function(TokenPairing pairing, int qty) onPairQty;
  final void Function(CardKey front) onBackAction;
  final void Function(CardKey key) onOpen;

  static const double columnGap = 12;
  static const double rowGap = 14;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Column(
      key: MobileKeys.tokenSection,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _header(context),
        if (!preview.tokensLoading)
          Padding(
            padding: const EdgeInsets.only(top: 12),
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
        const SizedBox(height: rowGap),
        _grid(),
        if (!preview.tokensLoading)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text.rich(
              key: MobileKeys.tokenHint,
              TextSpan(
                style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
                children: [
                  const TextSpan(text: mobileTokenHintLead),
                  TextSpan(
                    text: tokenHintSection,
                    style: ForgeText.mono(ForgeSize.caption, color: c.fg3),
                  ),
                  const TextSpan(text: mobileTokenHintTail),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _header(BuildContext context) {
    final c = ForgeColors.of(context);
    final metaStyle = ForgeText.ui(ForgeSize.body, color: c.fg3);
    final anyEnabled = preview.tokens.any((t) => t.enabled);
    final meta = preview.tokenDuplex
        ? tokenSectionMeta(
            tokens: preview.tokenCount,
            pairs: preview.tokenPairCount,
            duplex: true,
          )
        : tokenDetectedMeta(
            preview.tokens.length,
            preview.tokens.where((t) => t.enabled).length,
          );
    return Container(
      key: MobileKeys.tokenHeader,
      height: 48,
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.bd)),
      ),
      child: Row(
        spacing: 10,
        children: [
          Text(
            tokenSectionTitle,
            style: ForgeText.ui(
              ForgeSize.body,
              color: c.fg1,
              weight: FontWeight.w700,
            ),
          ),
          Expanded(
            child: preview.tokensLoading
                ? Row(
                    spacing: 8,
                    children: [
                      SpinningLoader(size: 14, color: c.fg3),
                      Flexible(
                        child: Text(
                          tokenDetecting,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: metaStyle,
                        ),
                      ),
                    ],
                  )
                : Text(
                    meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: metaStyle,
                  ),
          ),
          if (!preview.tokensLoading)
            GestureDetector(
              key: MobileKeys.tokensCheckAll,
              behavior: HitTestBehavior.opaque,
              onTap: () => onCheckAll(!anyEnabled),
              child: SizedBox(
                height: 44,
                child: Center(
                  widthFactor: 1,
                  child: Text(
                    anyEnabled ? tokenUncheckAllLabel : tokenCheckAllLabel,
                    style: ForgeText.ui(ForgeSize.body, color: c.fg1).copyWith(
                      decoration: TextDecoration.underline,
                      decorationColor: c.fg1,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _grid() {
    final open = preview.open;
    final tiles = <Widget>[
      for (final pairing in preview.tokenPairings)
        if (preview.cardFor(pairing.front) case final front?)
          TokenTile(
            key: ValueKey(
              'mobile-token-${pairing.front.value}-${pairing.back?.value}',
            ),
            front: front,
            back: pairing.back == null ? null : preview.cardFor(pairing.back!),
            qty: pairing.qty,
            enabled: true,
            open:
                open != null && (open == pairing.front || open == pairing.back),
            kind: preview.tokenFor(pairing.front)?.kind ?? CardKind.token,
            duplex: preview.tokenDuplex,
            thumbnailImage: thumbnailImage,
            onToggle: () => onToggleTile(pairing),
            onQty: (qty) => onPairQty(pairing, qty),
            onBackAction: () => onBackAction(pairing.front),
            onOpen: onOpen,
            touch: true,
          ),
      for (final t in preview.tokens)
        if (!t.enabled)
          TokenTile(
            key: ValueKey('mobile-token-${t.key.value}-off'),
            front: t.card,
            qty: t.card.qty,
            enabled: false,
            open: open == t.key,
            kind: t.kind,
            duplex: preview.tokenDuplex,
            thumbnailImage: thumbnailImage,
            onToggle: () => onToggleToken(t.key),
            onOpen: onOpen,
            touch: true,
          ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final tileWidth = (constraints.maxWidth - columnGap) / 2;
        // Détection : deux squelettes à la taille d'une tuile.
        final skeleton = SizedBox(
          height:
              tileWidth / CardFormatScope.of(context).aspectRatio +
              TokenTile.touchCaptionHeight(withLink: false),
          child: const SkeletonTile.grid(),
        );
        final all = [
          ...tiles,
          if (preview.tokensLoading) ...[skeleton, skeleton],
        ];
        return Wrap(
          spacing: columnGap,
          runSpacing: rowGap,
          children: [
            for (final tile in all) SizedBox(width: tileWidth, child: tile),
          ],
        );
      },
    );
  }
}
