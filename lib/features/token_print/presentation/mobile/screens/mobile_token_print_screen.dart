import '../../../../../l10n/app_strings.dart';

import 'package:flutter/material.dart';

import '../../../../forge/presentation/mobile/widgets/mobile_buttons.dart';
import '../../../../forge/presentation/mobile/widgets/mobile_footer.dart';
import '../../../../forge/presentation/mobile/widgets/mobile_top_bar.dart';
import '../../../../forge/presentation/theme/forge_colors.dart';
import '../../../../forge/presentation/theme/forge_radius.dart';
import '../../../../forge/presentation/theme/forge_text.dart';
import '../../../../forge/presentation/widgets/card_tile.dart'
    show ThumbnailImage;
import '../../../../forge/presentation/widgets/skeleton.dart';
import '../../../domain/models/token_art.dart';
import '../../cubit/token_print_state.dart';
import '../token_print_keys.dart';
import '../widgets/printer_band.dart';
import '../widgets/series_row.dart';
import '../widgets/token_result_tile.dart';
import '../widgets/token_search_field.dart';
import '../widgets/token_search_message.dart';

/// Écran « Jetons thermiques » (FT-104, TH1) : bandeau imprimante pleine
/// largeur, champ de recherche, série en lignes, pied (compte, « Voir la
/// bande », « Imprimer »). Une recherche affichée remplace série et pied par
/// les résultats (FT-071, non dessinés sur cette page).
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
          title: AppStrings.of(context).tokensFlowTitle,
        ),
        // FT-071 : les résultats d'une recherche remplacent le bandeau.
        if (!state.isSearching)
          PrinterBand(onChoose: onChoosePrinter, connectedName: connectedName),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: TokenSearchField(
            query: state.query,
            onSubmit: onSearch,
            onClear: onClearSearch,
          ),
        ),
        Expanded(
          child: state.isSearching ? _results(context) : _series(context),
        ),
        if (!state.isSearching)
          PrintSeriesFooter(
            tokens: state.tokenCount,
            tickets: state.ticketCount,
            onPrint: onPrintSeries,
            onStrip: onOpenStrip,
          ),
      ],
    );
  }

  Widget _results(BuildContext context) {
    final c = ForgeColors.of(context);
    switch (state.searchStatus) {
      case TokenSearchStatus.failed:
        return TokenSearchMessage(
          icon: Icons.wifi_off,
          title: AppStrings.of(context).scryfallDownTitle,
          body: AppStrings.of(context).scryfallDownBody,
          onRetry: onRetrySearch,
        );
      case TokenSearchStatus.done when state.results.isEmpty:
        return TokenSearchMessage(
          icon: Icons.search_off,
          title: AppStrings.of(context).noTokenNamedLabel(state.query),
          body: AppStrings.of(context).noTokenHelp,
        );
      case TokenSearchStatus.loading:
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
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
                    AppStrings.of(context).searchLoadingLabel,
                    style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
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
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Text(
                AppStrings.of(context)
                    .illustrationCountLabel(state.results.length),
                style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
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
    if (state.series.isEmpty) return const _EmptySeries();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      children: [
        for (final (i, item) in state.series.indexed)
          SeriesRow(
            index: i,
            item: item,
            onQuantity: (n) => onSeriesQuantity(item.art.key, n),
            onRemove: () => onRemove(item.art.key),
          ),
      ],
    );
  }
}

/// Pied (FT-104, TH1) : filet haut, fond `bg` ; « 5 jetons · 12 tickets »
/// gras + « ≈ 84 cm de papier » mono, puis « Voir la bande » et « Imprimer »
/// à parts égales. Série vide : pas de ligne de compte, boutons inertes.
/// Sur l'écran Bande ([onStrip] et [tokens] à `null`) : « Imprimer » seul.
class PrintSeriesFooter extends StatelessWidget {
  const PrintSeriesFooter({
    super.key,
    required this.tickets,
    required this.onPrint,
    this.tokens,
    this.onStrip,
  });

  final int? tokens;
  final int tickets;
  final VoidCallback? onPrint;
  final VoidCallback? onStrip;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final empty = tickets == 0;
    return MobileFooter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          if (!empty)
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: Text(
                    tokens == null
                        ? ''
                        : AppStrings.of(context)
                              .seriesCountLabel(tokens!, tickets),
                    key: TokenPrintKeys.seriesCount,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ForgeText.ui(
                      ForgeSize.body,
                      color: c.fg1,
                      weight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  AppStrings.of(context).paperEstimateLabel(tickets),
                  key: TokenPrintKeys.paperLine,
                  style: ForgeText.mono(ForgeSize.caption, color: c.fg3),
                ),
              ],
            ),
          Row(
            spacing: 10,
            children: [
              if (onStrip case final strip?)
                Expanded(
                  child: MobileSecondaryButton(
                    key: TokenPrintKeys.stripButton,
                    label: AppStrings.of(context).showStripLabel,
                    height: 48,
                    onPressed: empty ? null : strip,
                  ),
                ),
              Expanded(
                child: MobilePrimaryButton(
                  key: TokenPrintKeys.printSeries,
                  label: AppStrings.of(context).printLabel,
                  onPressed: empty ? null : onPrint,
                ),
              ),
            ],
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
                AppStrings.of(context).emptySeriesLabel,
                textAlign: TextAlign.center,
                style: ForgeText.ui(ForgeSize.body, color: c.fg3),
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
