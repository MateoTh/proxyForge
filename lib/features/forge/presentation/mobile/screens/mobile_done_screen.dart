import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../domain/models/print_plan.dart';
import '../../../domain/ports/page_renderer.dart';
import '../../cubit/forge_state.dart';
import '../../theme/forge_colors.dart';
import '../../theme/forge_icons.dart';
import '../../formats.dart';
import '../../theme/forge_text.dart';
import '../mobile_formats.dart';
import '../mobile_keys.dart';
import '../widgets/mobile_buttons.dart';
import '../widgets/mobile_footer.dart';
import '../widgets/mobile_top_bar.dart';
import '../widgets/mobile_warnings_card.dart';
import '../widgets/page_thumbnail.dart';

/// Terminé (maquette rangée 5) : carte de succès, section « APERÇU » avec
/// une vignette par page du plan, avertissements repliés, puis Partager le
/// PDF / Partager la decklist / Nouvelle decklist.
class MobileDoneScreen extends StatelessWidget {
  const MobileDoneScreen({
    super.key,
    required this.state,
    required this.pageRenderer,
    required this.onSettings,
    required this.onSharePdf,
    required this.onDownloadPdf,
    required this.onNewDecklist,
    this.isWeb = kIsWeb,
  });

  final ForgeState state;
  final PageRenderer? pageRenderer;
  final VoidCallback onSettings;
  final VoidCallback onSharePdf;

  /// FT-086 : téléchargement des PDF, appelé à la place de [onSharePdf] sur
  /// le web.
  final VoidCallback onDownloadPdf;

  /// FT-086 : libellés « Télécharger… » et icône de téléchargement.
  final bool isWeb;
  final VoidCallback onNewDecklist;

  /// FT-049 : la decklist réécrite (impressions choisies) va dans le
  /// presse-papiers, avec une confirmation.
  Future<void> _copyDecklist(BuildContext context) async {
    final text = state.input.text ?? '';
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: text));
    messenger.showSnackBar(
      const SnackBar(
        content: Text(decklistCopiedLabel),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // FT-054 : un fichier, ou le recto-verso puis le recto — chacun avec sa
    // carte de succès et ses vignettes.
    final pdfs = state.outcome?.pdfs ?? const <PdfOutcome>[];
    final single = pdfs.length <= 1;
    final hasPages = pdfs.any((pdf) => pdf.pageCount > 0);
    final warnings = mobileWarnings(state.warnings);
    return Column(
      children: [
        MobileTopBar(onSettings: onSettings),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(0, 8, 0, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [
                for (final pdf in pdfs) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _SuccessCard(
                      pdf: pdf,
                      // À deux fichiers, chaque carte compte les exemplaires
                      // de **son** plan, pas ceux du run.
                      cardCount: single
                          ? state.summary?.cardCount
                          : pdf.plan?.cardCount,
                    ),
                  ),
                  if (pdf.pageCount > 0 && pdf.plan != null)
                    _PagesSection(
                      plan: pdf.plan!,
                      label: single
                          ? previewSectionLabel
                          : pdfSectionLabel(pdf.kind),
                      pageRenderer: pageRenderer,
                    ),
                ],
                if (!warnings.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: MobileWarningsCard(warnings: warnings),
                  ),
              ],
            ),
          ),
        ),
        MobileFooter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              MobilePrimaryButton(
                key: MobileKeys.sharePdfButton,
                label: switch ((isWeb, single)) {
                  (true, true) => downloadPdfLabel,
                  (true, false) => downloadPdfsLabel,
                  (false, true) => sharePdfLabel,
                  (false, false) => sharePdfsLabel,
                },
                icon: isWeb
                    ? Icons.file_download_outlined
                    : Icons.ios_share_outlined,
                onPressed: hasPages
                    ? (isWeb ? onDownloadPdf : onSharePdf)
                    : null,
              ),
              Row(
                spacing: 10,
                children: [
                  Expanded(
                    child: MobileSecondaryButton(
                      key: MobileKeys.copyDecklistButton,
                      label: copyDecklistLabel,
                      radius: 12,
                      onPressed: () => _copyDecklist(context),
                    ),
                  ),
                  Expanded(
                    child: MobileSecondaryButton(
                      key: MobileKeys.newDecklistButton,
                      label: newDecklistLabel,
                      radius: 12,
                      onPressed: onNewDecklist,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Carte `okbg` / `ok` : nom du PDF (mono 15/500) et résumé (13 `fg3`).
class _SuccessCard extends StatelessWidget {
  const _SuccessCard({required this.pdf, required this.cardCount});

  final PdfOutcome pdf;
  final int? cardCount;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: c.okbg,
        border: Border.all(color: c.ok),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        spacing: 14,
        children: [
          Icon(ForgeIcons.checkCircle, size: 20, color: c.ok),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  pdf.name,
                  overflow: TextOverflow.ellipsis,
                  style: ForgeText.mono(
                    15,
                    color: c.fg1,
                    weight: FontWeight.w500,
                  ),
                ),
                Text(
                  pdfSummary(pdf, cardCount),
                  style: ForgeText.ui(13, color: c.fg3),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// « APERÇU · 8 pages » + liste horizontale des vignettes (`padding 0 16`,
/// `gap 12`) ; « RECTO-VERSO » / « RECTO » quand le run a écrit deux fichiers
/// (FT-054).
class _PagesSection extends StatelessWidget {
  const _PagesSection({
    required this.plan,
    required this.label,
    required this.pageRenderer,
  });

  final PrintPlan plan;

  /// « APERÇU », ou le nom de la section du fichier illustré (FT-054).
  final String label;
  final PageRenderer? pageRenderer;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final height = plan.grid.orientation == PageOrientation.landscape
        ? PageThumbnail.shortSide
        : PageThumbnail.longSide;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: ForgeText.ui(
                  13,
                  color: c.fg3,
                  weight: FontWeight.w600,
                ).copyWith(letterSpacing: 0.05 * 13),
              ),
              Text(
                pageCountLabel(plan.pageCount),
                style: ForgeText.ui(13, color: c.fg4),
              ),
            ],
          ),
        ),
        SizedBox(
          // Feuille + légende (11 × 1.4) + gap 6, plus la marge de l'ombre.
          height: height + 6 + 16 + 8,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            itemCount: plan.pageCount,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, i) =>
                PageThumbnail(plan: plan, index: i, renderer: pageRenderer),
          ),
        ),
      ],
    );
  }
}
