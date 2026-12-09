import 'package:flutter/material.dart';

import '../../../../forge/presentation/mobile/widgets/mobile_buttons.dart';
import '../../../../forge/presentation/mobile/widgets/mobile_footer.dart';
import '../../../../forge/presentation/mobile/widgets/mobile_top_bar.dart';
import '../../../../forge/presentation/theme/forge_colors.dart';
import '../../../../forge/presentation/theme/forge_icons.dart';
import '../../../../forge/presentation/theme/forge_radius.dart';
import '../../../../forge/presentation/theme/forge_text.dart';
import '../../../../forge/presentation/widgets/card_tile.dart'
    show ThumbnailImage;
import '../../../../forge/presentation/widgets/skeleton.dart';
import '../../../domain/models/token_art.dart';
import '../../cubit/token_print_state.dart';
import '../token_print_formats.dart';
import '../token_print_keys.dart';
import '../widgets/printer_band.dart';
import '../widgets/series_row.dart';
import '../widgets/token_result_tile.dart';
import '../widgets/token_search_field.dart';
import '../widgets/token_search_message.dart';

/// Écran « Jetons thermiques » (FT-071, maquette rangées 2, 3 et 5) :
/// recherche en tête ; une recherche affichée remplace bandeau, série et
/// pied par les résultats.
class MobileTokenPrintScreen extends StatelessWidget {
  const MobileTokenPrintScreen({
    super.key,
    required this.state,
    required this.thumbnailImage,
    required this.onHome,
    required this.onSearch,
    required this.onClearSearch,
    required this.onRetrySearch,
    required this.onOpen,
    required this.onSeriesQuantity,
    required this.onRemove,
    required this.onOpenStrip,
    this.onPrintSeries,
    this.onChoosePrinter,
    this.onSettings,
    this.connectedName,
  });

  final TokenPrintState state;
  final ThumbnailImage thumbnailImage;
  final VoidCallback onHome;
  final ValueChanged<String> onSearch;
  final VoidCallback onClearSearch;
  final VoidCallback onRetrySearch;
  final ValueChanged<TokenArt> onOpen;
  final void Function(String key, int quantity) onSeriesQuantity;
  final ValueChanged<String> onRemove;
  final VoidCallback onOpenStrip;

  /// FT-072 : impression, choix de l'imprimante, réglages ; `null` : inerte.
  final VoidCallback? onPrintSeries;
  final VoidCallback? onChoosePrinter;
  final VoidCallback? onSettings;

  /// Imprimante connectée (bandeau « GB03 connectée »), `null` sinon.
  final String? connectedName;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        MobileTopBar(
          onSettings: onSettings,
          onBack: onHome,
          title: tokensFlowTitle,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: TokenSearchField(
            query: state.query,
            onSubmit: onSearch,
            onClear: onClearSearch,
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: state.isSearching ? _results(context) : _series(context),
        ),
        if (!state.isSearching)
          PrintSeriesFooter(tickets: state.ticketCount, onPrint: onPrintSeries),
      ],
    );
  }

  Widget _results(BuildContext context) {
    final c = ForgeColors.of(context);
    switch (state.searchStatus) {
      case TokenSearchStatus.failed:
        return TokenSearchMessage(
          icon: Icons.wifi_off,
          title: scryfallDownTitle,
          body: scryfallDownBody,
          onRetry: onRetrySearch,
        );
      case TokenSearchStatus.done when state.results.isEmpty:
        return TokenSearchMessage(
          icon: Icons.search_off,
          title: noTokenNamedLabel(state.query),
          body: noTokenHelp,
        );
      case TokenSearchStatus.loading:
        return ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Row(
                spacing: 8,
                children: [
                  SizedBox.square(
                    dimension: 14,
                    child: const CircularProgressIndicator(strokeWidth: 2),
                  ),
                  Text(
                    searchLoadingLabel,
                    style: ForgeText.ui(13, color: c.fg3),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _Grid(
              key: TokenPrintKeys.skeletons,
              children: [for (var i = 0; i < 6; i++) const _SkeletonTile()],
            ),
          ],
        );
      case TokenSearchStatus.done:
      case TokenSearchStatus.idle:
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Text(
                illustrationCountLabel(state.results.length),
                style: ForgeText.ui(13, color: c.fg3),
              ),
            ),
            const SizedBox(height: 12),
            _Grid(
              children: [
                for (final (i, art) in state.results.indexed)
                  TokenResultTile(
                    index: i,
                    art: art,
                    thumbnailImage: thumbnailImage,
                    onTap: () => onOpen(art),
                  ),
              ],
            ),
          ],
        );
    }
  }

  Widget _series(BuildContext context) {
    final band = PrinterBand(
      onChoose: onChoosePrinter,
      connectedName: connectedName,
    );
    if (state.series.isEmpty) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            band,
            const Expanded(child: _EmptySeries()),
          ],
        ),
      );
    }
    final c = ForgeColors.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      children: [
        band,
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 4, 2, 0),
          child: Row(
            spacing: 12,
            children: [
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  spacing: 8,
                  children: [
                    Text(
                      seriesTitle,
                      style: ForgeText.ui(
                        13,
                        color: c.fg3,
                        weight: FontWeight.w700,
                      ).copyWith(letterSpacing: 0.05 * 13),
                    ),
                    Flexible(
                      child: Text(
                        seriesCountLabel(state.tokenCount, state.ticketCount),
                        overflow: TextOverflow.ellipsis,
                        style: ForgeText.ui(13, color: c.fg4),
                      ),
                    ),
                  ],
                ),
              ),
              MobileChipButton(
                key: TokenPrintKeys.stripButton,
                label: showStripLabel,
                onPressed: onOpenStrip,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: c.sf,
            border: Border.all(color: c.bd),
          ),
          child: Column(
            children: [
              for (final (i, item) in state.series.indexed) ...[
                if (i > 0) Divider(height: 1, thickness: 1, color: c.bd),
                SeriesRow(
                  index: i,
                  item: item,
                  onQuantity: (n) => onSeriesQuantity(item.art.key, n),
                  onRemove: () => onRemove(item.art.key),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Pied « Imprimer la série — N jetons » + « ≈ N cm de papier » (FT-071).
class PrintSeriesFooter extends StatelessWidget {
  const PrintSeriesFooter({
    super.key,
    required this.tickets,
    required this.onPrint,
  });

  final int tickets;
  final VoidCallback? onPrint;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return MobileFooter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          MobilePrimaryButton(
            key: TokenPrintKeys.printSeries,
            label: printSeriesLabel(tickets),
            icon: ForgeIcons.printer,
            onPressed: tickets > 0 ? onPrint : null,
          ),
          if (tickets > 0)
            Text(
              paperEstimateLabel(tickets),
              key: TokenPrintKeys.paperLine,
              textAlign: TextAlign.center,
              style: ForgeText.ui(12.5, color: c.fg3),
            ),
        ],
      ),
    );
  }
}

class _EmptySeries extends StatelessWidget {
  const _EmptySeries();

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 48),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 14,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(color: c.sf2),
              child: Icon(
                Icons.confirmation_number_outlined,
                size: 28,
                color: c.fg3,
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 240),
              child: Text(
                emptySeriesLabel,
                textAlign: TextAlign.center,
                style: ForgeText.ui(15, color: c.fg3),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Grille de 2 colonnes, `gap 16 12`.
class _Grid extends StatelessWidget {
  const _Grid({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: 16,
      children: [
        for (var i = 0; i < children.length; i += 2)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Expanded(child: children[i]),
              Expanded(
                child: i + 1 < children.length
                    ? children[i + 1]
                    : const SizedBox(),
              ),
            ],
          ),
      ],
    );
  }
}

class _SkeletonTile extends StatelessWidget {
  const _SkeletonTile();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          const AspectRatio(
            aspectRatio: 626 / 457,
            child: SkeletonBox(radius: ForgeRadius.none),
          ),
          SkeletonBox(
            width: box.maxWidth * .7,
            height: 12,
            radius: ForgeRadius.none,
          ),
          SkeletonBox(
            width: box.maxWidth * .9,
            height: 10,
            radius: ForgeRadius.none,
          ),
          SkeletonBox(
            width: box.maxWidth * .5,
            height: 10,
            radius: ForgeRadius.none,
          ),
        ],
      ),
    );
  }
}
