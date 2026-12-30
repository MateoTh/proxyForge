import 'package:flutter/material.dart';

import '../../../../l10n/app_strings.dart';
import '../../domain/deck_addition.dart';
import '../../domain/models/card_suggestion.dart';
import '../../domain/name_prefix.dart';
import '../cubit/forge_state.dart';
import '../forge_keys.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_radius.dart';
import '../theme/forge_shadow.dart';
import '../theme/forge_text.dart';
import 'card_tile.dart' show ThumbnailImage;
import 'forge_buttons.dart';
import 'game_scope.dart';
import 'key_cap.dart';
import 'skeleton.dart';

/// La liste sous le champ de recherche (FT-140, RC2, RC3, RC6, RC7) : cinq
/// cartes au plus, « Recherche… », rien, ou la panne ; en pied, les touches
/// et la source. Elle se réduit à [maxHeight] et défile.
class CardSearchList extends StatefulWidget {
  const CardSearchList({
    super.key,
    required this.search,
    required this.deck,
    required this.thumbnailImage,
    required this.maxHeight,
    required this.current,
    required this.onCurrent,
    required this.onAdd,
    required this.onRetry,
    required this.phone,
  });

  final CardSearchState search;
  final String deck;
  final ThumbnailImage thumbnailImage;
  final double maxHeight;
  final int current;
  final ValueChanged<int> onCurrent;
  final ValueChanged<CardSuggestion> onAdd;
  final VoidCallback onRetry;
  final bool phone;

  /// Une ligne et le pied restent toujours visibles.
  static const double minHeight = 96;

  /// Cinq lignes de 44, le pied et le filet.
  static const double fullHeight = 5 * 44 + 32 + 2;

  @override
  State<CardSearchList> createState() => _CardSearchListState();
}

class _CardSearchListState extends State<CardSearchList> {
  final _scroll = ScrollController();

  double get _rowHeight => widget.phone ? 52 : 44;

  @override
  void didUpdateWidget(CardSearchList old) {
    super.didUpdateWidget(old);
    if (widget.current != old.current) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showCurrent());
    }
  }

  /// Les flèches gardent la ligne en cours dans la liste.
  void _showCurrent() {
    if (!mounted || !_scroll.hasClients) return;
    final position = _scroll.position;
    final top = widget.current * _rowHeight;
    final lowest = top + _rowHeight - position.viewportDimension;
    if (position.pixels > top) {
      _scroll.jumpTo(top);
    } else if (position.pixels < lowest) {
      _scroll.jumpTo(lowest);
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final search = widget.search;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: widget.maxHeight),
      child: DecoratedBox(
        decoration: BoxDecoration(boxShadow: ForgeShadow.ofColors(c)),
        child: Material(
          key: ForgeKeys.cardSearchList,
          color: c.sf,
          shape: RoundedRectangleBorder(side: BorderSide(color: c.fg1)),
          child: Padding(
            padding: const EdgeInsets.all(1),
            child: Stack(
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Flexible(
                      child: SingleChildScrollView(
                        controller: _scroll,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: _body(context),
                        ),
                      ),
                    ),
                    _Footer(phone: widget.phone),
                  ],
                ),
                Positioned(
                  left: 0,
                  top: 0,
                  width: 1,
                  height: 1,
                  child: Semantics(
                    container: true,
                    liveRegion: true,
                    label: _announcement(context, search),
                    child: const SizedBox.expand(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _announcement(BuildContext context, CardSearchState search) {
    final strings = AppStrings.of(context);
    return switch (search.status) {
      CardSearchStatus.idle || CardSearchStatus.loading => '',
      CardSearchStatus.failed => strings.cardSearchFailedTitle,
      CardSearchStatus.ready =>
        search.cards.isEmpty
            ? strings.cardSearchEmptyTitle
            : strings.cardSearchAnnouncement(
                search.cards.length,
                search.cards[widget.current.clamp(0, search.cards.length - 1)]
                    .labelFor(search.query),
              ),
    };
  }

  List<Widget> _body(BuildContext context) {
    final strings = AppStrings.of(context);
    final search = widget.search;
    switch (search.status) {
      case CardSearchStatus.idle || CardSearchStatus.loading:
        return [
          const _Searching(),
          for (final width in const [150.0, 190.0, 130.0])
            _SkeletonRow(height: _rowHeight, width: width),
        ];
      case CardSearchStatus.failed:
        return [
          _Message(
            icon: ForgeIcons.alert,
            warning: true,
            title: strings.cardSearchFailedTitle,
            detail: strings.cardSearchFailedDetail,
            action: ForgeSecondaryButton(
              key: ForgeKeys.cardSearchRetry,
              label: strings.retryLabel,
              icon: ForgeIcons.refresh,
              height: 28,
              onPressed: widget.onRetry,
            ),
          ),
        ];
      case CardSearchStatus.ready when search.cards.isEmpty:
        return [
          _Message(
            icon: ForgeIcons.search,
            title: strings.cardSearchEmptyTitle,
            detail: strings.cardSearchEmptyDetail(
              GameScope.copyOf(context).name,
              search.query.trim(),
            ),
          ),
        ];
      case CardSearchStatus.ready:
        final parser = GameScope.parserOf(context);
        return [
          for (final (i, card) in search.cards.indexed)
            _CardRow(
              key: ForgeKeys.cardSearchRow(i),
              card: card,
              query: search.query,
              copies: copiesInDeck(widget.deck, card, parser: parser),
              height: _rowHeight,
              current: i == widget.current,
              thumbnailImage: widget.thumbnailImage,
              onHover: () => widget.onCurrent(i),
              onTap: () => widget.onAdd(card),
            ),
        ];
    }
  }
}

/// Une carte : vignette, nom au début saisi en gras, « dans le deck · 4 » ;
/// inversée quand c'est la ligne en cours.
class _CardRow extends StatelessWidget {
  const _CardRow({
    super.key,
    required this.card,
    required this.query,
    required this.copies,
    required this.height,
    required this.current,
    required this.thumbnailImage,
    required this.onHover,
    required this.onTap,
  });

  final CardSuggestion card;
  final String query;
  final int copies;
  final double height;
  final bool current;
  final ThumbnailImage thumbnailImage;
  final VoidCallback onHover;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final fg = current ? c.bg : c.fg1;
    final label = card.labelFor(query);
    final bold = prefixLength(label, query) ?? 0;
    return Semantics(
      button: true,
      selected: current,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onHover: current ? null : (_) => onHover(),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: ColoredBox(
            color: current ? c.fg1 : c.sf,
            child: SizedBox(
              height: height,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  spacing: 10,
                  children: [
                    _Thumbnail(url: card.thumbnailUrl, image: thumbnailImage),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: label.substring(0, bold),
                              style: ForgeText.ui(
                                ForgeSize.body,
                                color: fg,
                                weight: FontWeight.w700,
                              ),
                            ),
                            TextSpan(text: label.substring(bold)),
                            // Q3 : le nom écrit, quand un autre est montré.
                            if (label != card.name)
                              TextSpan(
                                text: '  ${card.name}',
                                style: TextStyle(
                                  color: current
                                      ? c.bg.withValues(alpha: .75)
                                      : c.fg3,
                                ),
                              ),
                          ],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ForgeText.ui(ForgeSize.body, color: fg),
                      ),
                    ),
                    if (copies > 0)
                      Text(
                        AppStrings.of(context).cardInDeckLabel(copies),
                        style: ForgeText.mono(
                          ForgeSize.caption,
                          color: fg.withValues(alpha: .75),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 26 × 36 ; la carte neutre sans image, avant qu'elle arrive ou
/// quand elle ne vient pas.
class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.url, required this.image});

  final Uri? url;
  final ThumbnailImage image;

  @override
  Widget build(BuildContext context) {
    final url = this.url;
    return ClipRRect(
      borderRadius: BorderRadius.circular(ForgeRadius.card),
      child: SizedBox(
        width: 26,
        height: 36,
        child: url == null
            ? const _NeutralCard()
            : Image(
                image: image(url),
                fit: BoxFit.cover,
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) => const _NeutralCard(),
                frameBuilder: (_, child, frame, sync) =>
                    sync || frame != null ? child : const _NeutralCard(),
              ),
      ),
    );
  }
}

/// La carte neutre de la maquette. FT-091, liste B : les tons d'une carte
/// imprimée, un support physique — les mêmes en clair et en sombre.
class _NeutralCard extends StatelessWidget {
  const _NeutralCard();

  static const Color _frame = Color(0xFF26231F);
  static const Color _paper = Color(0xFFE4DDD0);
  static const Color _art = Color(0xFF8C8577);

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: _frame,
    child: Padding(
      padding: const EdgeInsets.all(2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 2,
        children: [
          Container(height: 2.5, color: _paper),
          Container(height: 14, color: _art),
          FractionallySizedBox(
            widthFactor: .8,
            child: Container(height: 2, color: _paper),
          ),
          Expanded(child: Container(color: _paper)),
        ],
      ),
    ),
  );
}

class _Searching extends StatelessWidget {
  const _Searching();

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return SizedBox(
      height: 36,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Row(
          spacing: 8,
          children: [
            Icon(ForgeIcons.search, size: 14, color: c.fg3),
            Text(
              AppStrings.of(context).cardSearchLoading,
              style: ForgeText.ui(ForgeSize.body, color: c.fg3),
            ),
          ],
        ),
      ),
    );
  }
}

class _SkeletonRow extends StatelessWidget {
  const _SkeletonRow({required this.height, required this.width});

  final double height;
  final double width;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        key: ForgeKeys.cardSearchSkeleton,
        spacing: 10,
        children: [
          const SkeletonBox(width: 26, height: 36, radius: ForgeRadius.card),
          SkeletonBox(width: width, height: 12),
        ],
      ),
    ),
  );
}

/// Rien trouvé, ou la source ne répond pas.
class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    required this.detail,
    this.warning = false,
    this.action,
  });

  final IconData icon;
  final String title;
  final String detail;
  final bool warning;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          Row(
            spacing: 8,
            children: [
              Icon(icon, size: 16, color: warning ? c.wa : c.fg3),
              Flexible(
                child: Text(
                  title,
                  style: ForgeText.ui(
                    ForgeSize.body,
                    color: c.fg1,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          Text(
            detail,
            style: ForgeText.ui(
              ForgeSize.body,
              color: c.fg3,
              height: ForgeSize.lineHeight,
            ),
          ),
          if (action case final action?)
            Padding(padding: const EdgeInsets.only(top: 4), child: action),
        ],
      ),
    );
  }
}

/// Les touches (pas au téléphone) et la source des cartes.
class _Footer extends StatelessWidget {
  const _Footer({required this.phone});

  final bool phone;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final strings = AppStrings.of(context);
    final style = ForgeText.ui(ForgeSize.caption, color: c.fg3);
    Widget hint(List<String> keys, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        for (final key in keys) KeyCap(key),
        Text(label, style: style),
      ],
    );
    return Container(
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.bd)),
      ),
      child: Row(
        spacing: 14,
        children: [
          if (!phone) ...[
            hint(const ['↑', '↓'], strings.cardSearchBrowse),
            hint([strings.enterKeyLabel], strings.cardSearchAdd),
            hint([strings.escapeKeyLabel], strings.cardSearchClose),
          ],
          Expanded(
            child: Text(
              GameScope.copyOf(context).source,
              textAlign: TextAlign.end,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style,
            ),
          ),
        ],
      ),
    );
  }
}
