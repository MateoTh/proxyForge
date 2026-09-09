import 'package:flutter/material.dart';

import '../../domain/models/deck_entry.dart';
import '../../domain/models/related_part.dart';
import '../../domain/token_pairer.dart';
import '../cubit/forge_state.dart';
import '../forge_keys.dart';
import '../formats.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';
import 'card_tile.dart' show DfcBadge, ModifiedDot, ThumbnailImage;
import 'forge_segmented.dart';
import 'preview_grid.dart';
import 'skeleton.dart';

/// Section « Jetons » de l'Aperçu (FT-022, maquette `refs/jetons/`) : trait
/// `hl`, en-tête (titre, méta, segmenté Simple face · Recto-verso, liens),
/// grille d'une tuile **par carte à produire** puis une par jeton décoché.
class TokenSection extends StatelessWidget {
  const TokenSection({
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

  /// Hauteur du texte sous l'image : jusqu'à quatre lignes + le débord de la
  /// vignette verso.
  static const double captionHeight = 100;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      padding: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.hl)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [_header(context), _grid(context)],
      ),
    );
  }

  Widget _header(BuildContext context) {
    final c = ForgeColors.of(context);
    final duplex = preview.tokenDuplex;
    return SizedBox(
      height: 36,
      child: Row(
        spacing: 12,
        children: [
          Text(
            tokenSectionTitle,
            style: ForgeText.ui(
              14,
              color: c.fg1,
              weight: FontWeight.w600,
            ).copyWith(letterSpacing: -.14),
          ),
          Flexible(
            child: preview.tokensLoading
                ? Text(
                    tokenDetecting,
                    overflow: TextOverflow.ellipsis,
                    style: ForgeText.ui(13, color: c.fg3),
                  )
                : _Meta(
                    tokens: preview.tokenCount,
                    pairs: preview.tokenPairCount,
                    duplex: duplex,
                  ),
          ),
          const Spacer(),
          ForgeSegmented<TokenMode>(
            values: TokenMode.values,
            selected: duplex ? TokenMode.duplex : TokenMode.single,
            label: tokenModeLabel,
            height: 28,
            onChanged: (m) => onMode(m == TokenMode.duplex),
          ),
          _Link(
            key: ForgeKeys.tokenCheckAll,
            label: tokenCheckAllLabel,
            onTap: () => onCheckAll(true),
          ),
          Text('·', style: ForgeText.ui(13, color: c.fg4)),
          _Link(
            key: ForgeKeys.tokenUncheckAll,
            label: tokenUncheckAllLabel,
            onTap: () => onCheckAll(false),
          ),
        ],
      ),
    );
  }

  Widget _grid(BuildContext context) {
    final tiles = <Widget>[
      for (final pairing in preview.tokenPairings)
        if (preview.cardFor(pairing.front) case final front?)
          TokenTile(
            key: ValueKey(
              'token-${ForgeKeys.tokenTile(pairing.front, pairing.back)}',
            ),
            front: front,
            back: pairing.back == null ? null : preview.cardFor(pairing.back!),
            qty: pairing.qty,
            enabled: true,
            kind: preview.tokenFor(pairing.front)?.kind ?? CardKind.token,
            duplex: preview.tokenDuplex,
            thumbnailImage: thumbnailImage,
            onToggle: () => onToggleTile(pairing),
            onQty: (qty) => onPairQty(pairing, qty),
            onBackAction: () => onBackAction(pairing.front),
            onOpen: onOpen,
          ),
      for (final t in preview.tokens)
        if (!t.enabled)
          TokenTile(
            key: ValueKey('token-${ForgeKeys.tokenTile(t.key, null)}'),
            front: t.card,
            qty: t.card.qty,
            enabled: false,
            kind: t.kind,
            duplex: preview.tokenDuplex,
            thumbnailImage: thumbnailImage,
            onToggle: () => onToggleToken(t.key),
            onOpen: onOpen,
          ),
      if (preview.tokensLoading) ...[
        const SkeletonTile.grid(),
        const SkeletonTile.grid(),
      ],
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        const columnGap = PreviewGrid.columnGap;
        final columns =
            ((width + columnGap) / (PreviewGrid.minTileWidth + columnGap))
                .floor()
                .clamp(1, 12);
        final tileWidth = (width - columnGap * (columns - 1)) / columns;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: PreviewGrid.rowGap,
            crossAxisSpacing: columnGap,
            mainAxisExtent: tileWidth * 88 / 63 + captionHeight,
          ),
          itemCount: tiles.length,
          itemBuilder: (context, i) => tiles[i],
        );
      },
    );
  }
}

/// `6 jetons · 3 cartes recto-verso`, nombres en mono 12.
class _Meta extends StatelessWidget {
  const _Meta({
    required this.tokens,
    required this.pairs,
    required this.duplex,
  });

  final int tokens;
  final int pairs;
  final bool duplex;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final ui = ForgeText.ui(13, color: c.fg3);
    final mono = ForgeText.mono(12, color: c.fg3);
    final showPairs = duplex && pairs > 0;
    return Text.rich(
      TextSpan(
        style: ui,
        children: [
          TextSpan(text: '$tokens', style: mono),
          TextSpan(text: tokens == 1 ? ' jeton' : ' jetons'),
          if (showPairs) ...[
            const TextSpan(text: ' · '),
            TextSpan(text: '$pairs', style: mono),
            TextSpan(
              text: pairs == 1 ? ' carte recto-verso' : ' cartes recto-verso',
            ),
          ],
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}

class _Link extends StatelessWidget {
  const _Link({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Text(label, style: ForgeText.ui(13, color: c.prt)),
      ),
    );
  }
}

/// Tuile d'une carte de jetons : recto (et vignette verso pour une paire),
/// case à cocher, compteur de cartes, nature, codes, action sur le dos.
/// FT-025 : un clic sur la vignette **retourne** la carte (le dos passe en
/// grand) ; le clic sur la grande image ouvre les impressions de la face
/// affichée.
class TokenTile extends StatefulWidget {
  const TokenTile({
    super.key,
    required this.front,
    this.back,
    required this.qty,
    required this.enabled,
    required this.kind,
    required this.duplex,
    required this.thumbnailImage,
    required this.onToggle,
    this.onQty,
    this.onBackAction,
    required this.onOpen,
  });

  final PreviewCard front;
  final PreviewCard? back;
  final int qty;
  final bool enabled;
  final CardKind kind;
  final bool duplex;
  final ThumbnailImage thumbnailImage;
  final VoidCallback onToggle;
  final ValueChanged<int>? onQty;
  final VoidCallback? onBackAction;

  /// Impressions de la face affichée en grand.
  final void Function(CardKey key) onOpen;

  String get tileId => ForgeKeys.tokenTile(front.key, back?.key);

  @override
  State<TokenTile> createState() => _TokenTileState();
}

class _TokenTileState extends State<TokenTile> {
  bool _hover = false;
  bool _hoverBack = false;

  /// Le dos est affiché en grand (FT-025).
  bool _flipped = false;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final w = widget;
    final tile = w.tileId;
    final opacity = w.enabled ? 1.0 : .4;
    final hasBack = w.back != null;
    final actionLabel = !w.duplex || !w.enabled
        ? null
        : hasBack
        ? changeBackLabel
        : w.front.dfc
        ? null
        : addBackLabel;
    final note = w.duplex && w.enabled && !hasBack && w.front.dfc
        ? alreadyDuplexLabel
        : null;
    final chip = tokenKindLabel(w.kind);
    final modified = w.front.modified || (w.back?.modified ?? false);
    final flipped = _flipped && hasBack;
    final big = flipped ? w.back! : w.front;
    final small = flipped ? w.front : w.back;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            MouseRegion(
              onEnter: (_) => setState(() => _hover = true),
              onExit: (_) => setState(() => _hover = false),
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                key: ForgeKeys.tokenImage(tile),
                onTap: () => w.onOpen(big.key),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                        color: _hover ? c.pr : c.hl,
                        spreadRadius: _hover ? 2 : 1,
                      ),
                      if (_hover)
                        const BoxShadow(
                          color: Color(0x2E191E25),
                          blurRadius: 14,
                          offset: Offset(0, 6),
                        ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: AspectRatio(
                      aspectRatio: 63 / 88,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          ColoredBox(color: c.hl),
                          _thumb(big, opacity),
                          // FT-029 : cibles de clic élargies depuis les coins.
                          Positioned(
                            top: 0,
                            left: 0,
                            child: _Checkbox(
                              key: ForgeKeys.tokenCheckbox(tile),
                              checked: w.enabled,
                              onTap: w.onToggle,
                            ),
                          ),
                          if (w.enabled)
                            Positioned(
                              top: 0,
                              right: 0,
                              child: _Counter(
                                tile: tile,
                                qty: w.qty,
                                onQty: w.onQty,
                              ),
                            ),
                          if (w.front.dfc)
                            const Positioned(
                              bottom: 6,
                              left: 6,
                              child: DfcBadge(),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (small case final smallCard?)
              Positioned.fill(
                child: Align(
                  alignment: Alignment.bottomRight,
                  child: Transform.translate(
                    offset: const Offset(8, 8),
                    child: FractionallySizedBox(
                      widthFactor: .4,
                      // La vignette retourne la carte (FT-025) ; l'icône de
                      // retournement n'apparaît qu'au survol.
                      child: MouseRegion(
                        cursor: SystemMouseCursors.click,
                        onEnter: (_) => setState(() => _hoverBack = true),
                        onExit: (_) => setState(() => _hoverBack = false),
                        child: GestureDetector(
                          key: ForgeKeys.tokenFlip(tile),
                          onTap: () => setState(() => _flipped = !_flipped),
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: c.sf, width: 2),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x3D191E25),
                                  blurRadius: 12,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: AspectRatio(
                                aspectRatio: 63 / 88,
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    ColoredBox(color: c.hl),
                                    _thumb(smallCard, opacity),
                                    if (_hoverBack)
                                      Center(
                                        child: Container(
                                          width: 22,
                                          height: 22,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: c.sf,
                                            border: Border.all(color: c.hl),
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                          ),
                                          child: Icon(
                                            ForgeIcons.dfc,
                                            size: 13,
                                            color: c.fg1,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 3,
          children: [
            Text(
              big.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ForgeText.ui(
                13,
                color: w.enabled ? c.fg1 : c.fg3,
                weight: FontWeight.w500,
              ),
            ),
            if (small case final smallCard?)
              Row(
                spacing: 5,
                children: [
                  Icon(ForgeIcons.dfc, size: 13, color: c.fg4),
                  Flexible(
                    child: Text(
                      smallCard.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ForgeText.ui(13, color: c.fg3),
                    ),
                  ),
                ],
              ),
            if (chip != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: c.prbg,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  chip,
                  style: ForgeText.ui(
                    11,
                    color: c.prt,
                    weight: FontWeight.w500,
                  ),
                ),
              ),
            Row(
              spacing: 6,
              children: [
                Flexible(
                  child: Text(
                    tokenCodes(
                      w.front.set,
                      w.front.number,
                      w.back?.set,
                      w.back?.number,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ForgeText.mono(12, color: c.fg3),
                  ),
                ),
                if (modified) const ModifiedDot(),
              ],
            ),
            if (actionLabel != null)
              MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  key: ForgeKeys.tokenBackAction(tile),
                  onTap: w.onBackAction,
                  child: Text(
                    actionLabel,
                    style: ForgeText.ui(12, color: c.prt),
                  ),
                ),
              ),
            if (note != null) Text(note, style: ForgeText.ui(12, color: c.fg4)),
          ],
        ),
      ],
    );
  }

  Widget _thumb(PreviewCard card, double opacity) {
    final url = card.thumbnailUrl;
    if (url == null) return const SizedBox.shrink();
    return Opacity(
      opacity: opacity,
      child: Image(
        image: widget.thumbnailImage(url),
        fit: BoxFit.cover,
        frameBuilder: (context, child, frame, wasSync) =>
            frame == null && !wasSync ? const SkeletonBox(radius: 0) : child,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      ),
    );
  }
}

/// Case 18 × 18 : `pr` + coche blanche 12 cochée, `sf` / `hl` sinon. Posée
/// au coin de la tuile : le visuel reste à 6 / 6, la zone de clic couvre
/// 32 × 32 (FT-029).
class _Checkbox extends StatelessWidget {
  const _Checkbox({super.key, required this.checked, required this.onTap});

  final bool checked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 32,
        height: 32,
        child: Padding(
          padding: const EdgeInsets.only(top: 6, left: 6),
          child: Align(
            alignment: Alignment.topLeft,
            child: Container(
              width: 18,
              height: 18,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: checked ? c.pr : c.sf,
                border: checked ? null : Border.all(color: c.hl),
                borderRadius: BorderRadius.circular(4),
              ),
              child: checked
                  ? const Icon(ForgeIcons.check, size: 12, color: Colors.white)
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

/// `− 2 +`, h 22, `−` grisé à 1. Posé au coin haut-droit de la tuile : la
/// pastille reste à 6 / 6, les zones de clic du `−` et du `+` s'étendent
/// jusqu'au bord de la tuile et 8 px au-delà de la pastille (FT-029).
class _Counter extends StatelessWidget {
  const _Counter({required this.tile, required this.qty, required this.onQty});

  final String tile;
  final int qty;
  final ValueChanged<int>? onQty;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final canMinus = qty > 1 && onQty != null;
    Widget glyph(String text, bool active) => SizedBox(
      width: 20,
      height: 22,
      child: Center(
        child: Text(
          text,
          style: ForgeText.mono(13, color: active ? c.fg1 : c.fg4),
        ),
      ),
    );
    final pill = Container(
      height: 22,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.sf,
        border: Border.all(color: c.hl),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          glyph('−', canMinus),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 14),
            child: Text(
              '$qty',
              textAlign: TextAlign.center,
              style: ForgeText.mono(12, color: c.fg1, weight: FontWeight.w500),
            ),
          ),
          glyph('+', onQty != null),
        ],
      ),
    );
    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 6, right: 6, left: 8, bottom: 8),
          child: IgnorePointer(child: pill),
        ),
        Positioned.fill(
          child: Row(
            children: [
              Expanded(
                child: GestureDetector(
                  key: ForgeKeys.tokenMinus(tile),
                  behavior: HitTestBehavior.opaque,
                  onTap: canMinus ? () => onQty!(qty - 1) : null,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GestureDetector(
                  key: ForgeKeys.tokenPlus(tile),
                  behavior: HitTestBehavior.opaque,
                  onTap: onQty == null ? null : () => onQty!(qty + 1),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
