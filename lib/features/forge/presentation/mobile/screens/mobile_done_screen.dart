import '../../../../../l10n/app_strings.dart';

import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../cubit/forge_state.dart';
import '../../motion/phase_motion.dart';
import '../../motion/done_motion.dart';
import '../../theme/forge_colors.dart';
import '../../theme/forge_icons.dart';
import '../../theme/forge_text.dart';
import '../../widgets/card_tile.dart';
import '../../widgets/done_view.dart';
import '../mobile_formats.dart';
import '../mobile_keys.dart';
import '../widgets/mobile_buttons.dart';
import '../widgets/mobile_footer.dart';
import '../widgets/mobile_top_bar.dart';
import '../widgets/mobile_warnings_card.dart';

/// Terminé (FT-101, `refs/maquette` page 6, MB4) : barre au nom du deck,
/// statut, « 3 planches », une ligne par PDF, les planches (celles du
/// desktop, 110 de petit côté), avertissements repliés, ligne decklist avec
/// « Copier » ; pied « Partager le PDF » / « Nouvelle decklist ».
class MobileDoneScreen extends StatefulWidget {
  const MobileDoneScreen({
    super.key,
    required this.state,
    required this.thumbnailImage,
    required this.onSharePdf,
    required this.onDownloadPdf,
    required this.onNewDecklist,
    this.isWeb = kIsWeb,
  });

  final ForgeState state;
  final ThumbnailImage thumbnailImage;
  final VoidCallback onSharePdf;

  /// FT-086 : téléchargement des PDF, appelé à la place de [onSharePdf] sur
  /// le web.
  final VoidCallback onDownloadPdf;

  /// FT-086 : libellés « Télécharger… » et icône de téléchargement.
  final bool isWeb;
  final VoidCallback onNewDecklist;

  /// Durée de la confirmation « Decklist copiée ».
  static const copiedFor = Duration(seconds: 2);

  static const double sheetShortSide = 110;

  @override
  State<MobileDoneScreen> createState() => _MobileDoneScreenState();
}

class _MobileDoneScreenState extends State<MobileDoneScreen> {
  bool _copied = false;
  Timer? _copiedTimer;

  @override
  void dispose() {
    _copiedTimer?.cancel();
    super.dispose();
  }

  /// FT-049 : la decklist réécrite (impressions choisies) va dans le
  /// presse-papiers ; le bouton confirme.
  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.state.input.text ?? ''));
    if (!mounted) return;
    _copiedTimer?.cancel();
    setState(() => _copied = true);
    _copiedTimer = Timer(MobileDoneScreen.copiedFor, () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final outcome = widget.state.outcome;
    final sheets = outcome == null
        ? const <DoneSheetRef>[]
        : doneSheets(outcome);
    // FT-128 (MA6) : planches, puis coche, puis boutons.
    return DoneSequence(
      outcome: outcome,
      sheetCount: sheets.length,
      builder: (context, motion) => _build(context, motion, outcome, sheets),
    );
  }

  Widget _build(
    BuildContext context,
    DoneMotion motion,
    ForgeOutcome? outcome,
    List<DoneSheetRef> sheets,
  ) {
    final c = ForgeColors.of(context);
    final state = widget.state;
    final web = widget.isWeb;
    // FT-054 : un fichier, ou le recto-verso puis le recto.
    final pdfs = outcome?.pdfs ?? const <PdfOutcome>[];
    final single = pdfs.length <= 1;
    final written = pdfs.any((pdf) => pdf.pageCount > 0);
    final sheetCount = pdfs.fold(0, (n, p) => n + p.sheets);
    final warnings = mobileWarnings(state.warnings);
    final changed = AppStrings.of(context)
        .changedArtworksLabel(state.changedArtworks);
    final share = web ? widget.onDownloadPdf : widget.onSharePdf;
    return Column(
      children: [
        MobileTopBar(
          onSettings: null,
          showSettings: false,
          title: AppStrings.of(context).mobileDeckTitle(state.input),
        ),
        // FT-128 (MA13) : le corps glisse, barre et pied restent.
        Expanded(
          child: PhaseSlide(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  Row(
                    spacing: 8,
                    children: [
                      motion.check(
                        Icon(ForgeIcons.checkCircle, size: 16, color: c.ok),
                      ),
                      Text(
                        AppStrings.of(context).doneStatusLabel,
                        style: ForgeText.ui(
                          ForgeSize.body,
                          color: c.ok,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    AppStrings.of(context).sheetsLabel(sheetCount),
                    softWrap: false,
                    style: ForgeText.display(ForgeSize.screen, color: c.fg1),
                  ),
                  for (final pdf in pdfs)
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            pdf.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ForgeText.mono(
                              ForgeSize.caption,
                              color: c.fg1,
                            ),
                          ),
                        ),
                        Text(
                          AppStrings.of(context).doneFileDetail(
                            cards: pdf.plan?.cardCount ?? 0,
                            bytes: pdf.bytes,
                          ),
                          softWrap: false,
                          style: ForgeText.mono(
                            ForgeSize.caption,
                            color: c.fg3,
                          ),
                        ),
                      ],
                    ),
                  if (sheets.isNotEmpty)
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 9,
                        children: [
                          for (final (i, sheet) in sheets.indexed)
                            motion.sheet(
                              i,
                              DoneSheet(
                                key: ValueKey('done-sheet-$i'),
                                index: i,
                                sheet: sheet,
                                caption: AppStrings.of(context)
                                    .doneSheetCaption(
                                      sheet.pageNumber,
                                      sheet.kind,
                                    ),
                                layout: state.settings.print.cutLayout,
                                thumbnailImage: widget.thumbnailImage,
                                shortSide: MobileDoneScreen.sheetShortSide,
                                onOpen: share,
                              ),
                            ),
                        ],
                      ),
                    ),
                  if (!warnings.isEmpty) MobileWarningsCard(warnings: warnings),
                  Row(
                    spacing: 8,
                    children: [
                      Expanded(
                        child: changed == null
                            ? const SizedBox.shrink()
                            : Text(
                                changed,
                                style: ForgeText.ui(
                                  ForgeSize.body,
                                  color: c.fg3,
                                ),
                              ),
                      ),
                      MobileSecondaryButton(
                        key: MobileKeys.copyDecklistButton,
                        label: _copied
                            ? AppStrings.of(context).decklistCopiedLabel
                            : AppStrings.of(context).copyShortLabel,
                        icon: _copied ? ForgeIcons.check : ForgeIcons.copy,
                        onPressed: _copy,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        MobileFooter(
          child: motion.buttons(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                MobilePrimaryButton(
                  key: MobileKeys.sharePdfButton,
                  label: switch ((web, single)) {
                    (true, true) => AppStrings.of(context).downloadPdfLabel,
                    (true, false) => AppStrings.of(context).downloadPdfsLabel,
                    (false, true) => AppStrings.of(context).sharePdfLabel,
                    (false, false) => AppStrings.of(context).sharePdfsLabel,
                  },
                  icon: web
                      ? Icons.file_download_outlined
                      : Icons.ios_share_outlined,
                  onPressed: written ? share : null,
                ),
                MobileSecondaryButton(
                  key: MobileKeys.newDecklistButton,
                  label: AppStrings.of(context).newDecklistLabel,
                  height: 48,
                  onPressed: widget.onNewDecklist,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
