import '../../../../l10n/app_strings.dart';

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../domain/models/pdf_document.dart';
import '../../domain/models/print_plan.dart';
import '../../domain/models/print_settings.dart';
import '../cubit/forge_state.dart';
import '../forge_keys.dart';
import '../formats.dart';
import '../motion/done_motion.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_shadow.dart';
import '../theme/forge_text.dart';
import 'card_tile.dart' show ThumbnailImage;
import 'copied_toast.dart';
import 'export_menu.dart';
import 'forge_buttons.dart';
import 'sheet_view.dart';
import 'game_scope.dart';

/// Une planche de Terminé : la page recto d'une feuille d'un des PDF.
class DoneSheetRef {
  const DoneSheetRef({
    required this.pdfIndex,
    required this.pageNumber,
    required this.kind,
    required this.grid,
    required this.page,
  });

  /// Rang du PDF dans `ForgeOutcome.pdfs`.
  final int pdfIndex;

  /// Numéro de la page dans son PDF, à partir de 1.
  final int pageNumber;
  final PdfDocumentKind kind;
  final PageGrid grid;
  final PrintPage page;
}

/// Les planches de Terminé (FT-097) : une par feuille, sa page recto, le
/// premier PDF puis le second (FT-054). Sans plan, aucune.
List<DoneSheetRef> doneSheets(ForgeOutcome outcome) => [
  for (final (index, pdf) in outcome.pdfs.indexed)
    if (pdf.plan case final plan? when pdf.pageCount > 0)
      for (final (i, page) in plan.pages.indexed)
        if (page.side == PageSide.front)
          DoneSheetRef(
            pdfIndex: index,
            pageNumber: i + 1,
            kind: pdf.kind,
            grid: plan.grid,
            page: page,
          ),
];

/// L'écran Terminé desktop (FT-097, `refs/maquette`, page 2 : T1, T2, T3) :
/// en-tête (statut, planches, fichier, « Révéler » et « Nouvelle decklist »),
/// ligne decklist, planches produites, avertissements repliés en barre.
class DoneView extends StatefulWidget {
  const DoneView({
    super.key,
    required this.state,
    required this.thumbnailImage,
    required this.onReveal,
    required this.onOpenPdfAt,
    required this.onNewDecklist,
    required this.onEditDecklist,
    this.isWeb = false,
    this.export,
  });

  /// FT-121 : le menu « Exporter » à la place de « Copier la decklist ».
  final DeckExportActions? export;

  /// FT-106 (W6) : « Télécharger le PDF » ([onReveal] télécharge sur le
  /// web) et « Ouvrir dans un onglet » au lieu de « Révéler » ; rappel
  /// d'impression sous les planches ; marges 16 / 20 / 28.
  final bool isWeb;

  final ForgeState state;
  final ThumbnailImage thumbnailImage;
  final VoidCallback onReveal;
  final void Function(int index) onOpenPdfAt;
  final VoidCallback onNewDecklist;
  final VoidCallback onEditDecklist;

  static const double barHeight = 42;
  static const Duration copiedFor = Duration(seconds: 2);

  @override
  State<DoneView> createState() => _DoneViewState();
}

class _DoneViewState extends State<DoneView> {
  bool _expanded = false;
  bool _copied = false;
  Timer? _copiedTimer;

  @override
  void didUpdateWidget(DoneView old) {
    super.didUpdateWidget(old);
    if (old.state.warnings != widget.state.warnings) _expanded = false;
  }

  @override
  void dispose() {
    _copiedTimer?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.state.input.text ?? ''));
    if (!mounted) return;
    _copiedTimer?.cancel();
    setState(() => _copied = true);
    _copiedTimer = Timer(DoneView.copiedFor, () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final outcome = widget.state.outcome!;
    final sheets = doneSheets(outcome);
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
    ForgeOutcome outcome,
    List<DoneSheetRef> sheets,
  ) {
    final c = ForgeColors.of(context);
    final state = widget.state;
    final pdfs = outcome.pdfs;
    final sheetCount = pdfs.fold(0, (n, p) => n + p.sheets);
    final warnings = state.warnings;
    final changed = AppStrings.of(context)
        .changedArtworksLabel(state.changedArtworks);

    final web = widget.isWeb;
    // FT-107 : les marges du cadre web, sur desktop aussi.
    const right = EdgeInsets.only(right: 20);
    final written = pdfs.where((p) => p.pageCount > 0).length;
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Padding(
          padding: right,
          child: _Head(
            // FT-106 : trois boutons sur le web ; faute de place, ils passent
            // sous le titre.
            wrap: web,
            wrapActions: motion.buttons,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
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
                    mainAxisSize: MainAxisSize.min,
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
                        style: ForgeText.mono(ForgeSize.caption, color: c.fg3),
                      ),
                    ],
                  ),
              ],
            ),
            actions: [
              ForgePrimaryButton.screen(
                key: ForgeKeys.revealAll,
                label: web
                    ? AppStrings.of(context).webDownloadPdfLabel(written)
                    : AppStrings.of(context)
                          .revealLabel(Theme.of(context).platform),
                icon: web ? ForgeIcons.download : ForgeIcons.folder,
                // Sans page, aucun fichier n'a été écrit.
                onPressed: written > 0 ? widget.onReveal : null,
              ),
              if (web)
                ForgeSecondaryButton.screen(
                  key: ForgeKeys.webOpenInTab,
                  label: AppStrings.of(context).webOpenInTabLabel,
                  icon: ForgeIcons.openTab,
                  onPressed: written > 0 ? () => widget.onOpenPdfAt(0) : null,
                ),
              ForgeSecondaryButton.screen(
                key: ForgeKeys.newDecklist,
                label: AppStrings.of(context).newDecklistLabel,
                onPressed: widget.onNewDecklist,
              ),
            ],
          ),
        ),
        Padding(
          padding: right,
          child: Row(
            spacing: 12,
            children: [
              if (changed != null)
                Flexible(
                  child: Text(
                    changed,
                    style: ForgeText.ui(ForgeSize.body, color: c.fg3),
                  ),
                ),
              if (widget.export case final export?)
                ExportMenu(
                  actions: export,
                  isWeb: widget.isWeb,
                  copied: _copied,
                  onCopy: _copy,
                  enabled: state.hasDecklist,
                  height: 32,
                )
              else
                ForgeSecondaryButton.flat(
                  key: ForgeKeys.copyDecklist,
                  label: _copied
                      ? AppStrings.of(context).decklistCopiedLabel
                      : AppStrings.of(context).copyDecklistShortLabel,
                  icon: _copied ? ForgeIcons.check : ForgeIcons.copy,
                  onPressed: _copy,
                ),
            ],
          ),
        ),
        if (widget.export?.status case DeckExportRefused(:final names))
          Padding(
            padding: right,
            child: ExportRefusedBar(
              names: names,
              onRemove: widget.export!.onRemoveDesigns,
            ),
          ),
        Expanded(
          child: SingleChildScrollView(
            padding: right,
            child: Wrap(
              spacing: 16,
              runSpacing: 14,
              children: [
                for (final (i, sheet) in sheets.indexed)
                  motion.sheet(
                    i,
                    DoneSheet(
                      key: ValueKey('done-sheet-$i'),
                      index: i,
                      sheet: sheet,
                      caption: AppStrings.of(context)
                          .doneSheetCaption(sheet.pageNumber, sheet.kind),
                      layout: state.settings.print.cutLayout,
                      thumbnailImage: widget.thumbnailImage,
                      onOpen: () => widget.onOpenPdfAt(sheet.pdfIndex),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (web)
          Padding(
            padding: right,
            child: _PrintReminder(duplex: state.settings.print.duplex),
          ),
        if (!warnings.isEmpty)
          Padding(
            padding: right,
            child: _WarningsBar(
              warnings: warnings,
              expanded: _expanded,
              onTap: () => setState(() => _expanded = !_expanded),
            ),
          ),
      ],
    );

    return Stack(
      children: [
        Positioned.fill(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 0, 28),
            child: content,
          ),
        ),
        if (_expanded && !warnings.isEmpty)
          Positioned(
            left: 20,
            right: 20,
            bottom: 28 + DoneView.barHeight,
            child: _WarningsPanel(
              warnings: warnings,
              onEditDecklist: widget.onEditDecklist,
            ),
          ),
        if (_copied)
          Positioned(
            left: 0,
            right: 0,
            bottom: 82,
            child: const Center(child: CopiedToast()),
          ),
        if (widget.export?.status case final DeckExportDone done)
          Positioned(
            left: 20,
            right: 20,
            bottom: 82,
            child: Center(
              child: ExportDoneToast(
                done: done,
                isWeb: widget.isWeb,
                onReveal: widget.export!.onReveal,
                onDismiss: widget.export!.onDismiss,
              ),
            ),
          ),
      ],
    );
  }
}

/// En-tête de Terminé : le titre à gauche, les actions à droite ; avec
/// [wrap], les actions passent sous le titre quand la ligne est trop courte.
class _Head extends StatelessWidget {
  const _Head({
    required this.title,
    required this.actions,
    required this.wrapActions,
    this.wrap = false,
  });

  final Widget title;
  final List<Widget> actions;
  final bool wrap;

  /// FT-128 (MA6) : le groupe des actions, en fondu après la coche.
  final Widget Function(Widget actions) wrapActions;

  @override
  Widget build(BuildContext context) => wrap
      ? SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 16,
            runSpacing: 16,
            children: [
              title,
              wrapActions(Wrap(spacing: 16, runSpacing: 12, children: actions)),
            ],
          ),
        )
      : Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 16,
          children: [
            Expanded(child: title),
            // Même rangée qu'avant : 16 entre le titre et chaque action.
            wrapActions(
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 16,
                children: actions,
              ),
            ),
          ],
        );
}

/// Rappel d'impression du web (FT-106, W6) : fond `sf`, filet gauche 3
/// `fg3`, « Imprimez à **100 %**, … » ; le recto-verso suit les réglages.
class _PrintReminder extends StatelessWidget {
  const _PrintReminder({required this.duplex});

  final Duplex duplex;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      key: ForgeKeys.webPrintReminder,
      constraints: const BoxConstraints(minHeight: 42),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: c.sf,
        border: Border(left: BorderSide(color: c.fg3, width: 3)),
      ),
      child: Text.rich(
        TextSpan(
          style: ForgeText.ui(ForgeSize.body, color: c.fg1),
          children: [
            TextSpan(text: AppStrings.of(context).webPrintReminderLead),
            TextSpan(
              text: AppStrings.of(context).webPrintReminderStrong,
              style: ForgeText.ui(
                ForgeSize.body,
                color: c.fg1,
                weight: FontWeight.w700,
              ),
            ),
            TextSpan(text: AppStrings.of(context).webPrintReminderTail(duplex)),
          ],
        ),
      ),
    );
  }
}

/// Une planche produite : la feuille dessinée comme au Repos (FT-092), les
/// images posées dans leurs cartes, le tireté des places vides ; légende
/// dessous. Un clic ouvre son PDF.
class DoneSheet extends StatelessWidget {
  const DoneSheet({
    super.key,
    required this.index,
    required this.sheet,
    required this.caption,
    required this.layout,
    required this.thumbnailImage,
    required this.onOpen,
    this.shortSide = defaultShortSide,
  });

  final int index;
  final DoneSheetRef sheet;
  final String caption;
  final CutLayout layout;
  final ThumbnailImage thumbnailImage;
  final VoidCallback onOpen;

  /// Petit côté de la feuille ; le grand suit le papier (A4 : 328).
  static const double defaultShortSide = 232;
  static const double _longRatio = 328.6 / 232;

  /// Petit côté de la feuille (mobile, FT-101 : 110).
  final double shortSide;
  double get longSide => shortSide * _longRatio;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final grid = sheet.grid;
    final landscape = grid.pageWidth > grid.pageHeight;
    final size = sheetBoxSize(
      grid.pageWidth,
      grid.pageHeight,
      maxWidth: landscape ? longSide : shortSide,
      maxHeight: landscape ? shortSide : longSide,
    );
    final k = size.width / grid.pageWidth;
    Rect px(RectMm r) =>
        Rect.fromLTWH(r.x * k, r.y * k, r.width * k, r.height * k);
    final dpr = MediaQuery.devicePixelRatioOf(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: onOpen,
            child: SizedBox(
              key: ForgeKeys.doneSheet(index),
              width: size.width,
              height: size.height,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: SheetPainter(
                        drawing: SheetDrawing.of(grid, layout),
                        paper: c.paper,
                        ink: c.ink,
                        line: c.pln,
                      ),
                    ),
                  ),
                  for (final slot in sheet.page.slots)
                    if (slot.imagePath case final path?)
                      Positioned.fromRect(
                        rect: px(slot.tile),
                        child: ColoredBox(
                          key: ForgeKeys.doneSlotImage,
                          // FT-091 (support physique) : le fond perdu est la
                          // couleur de bordure imprimée dans le PDF.
                          color: Color(0xFF000000 | slot.bleedColor.rgb),
                          child: Padding(
                            padding: EdgeInsets.all(
                              math.max(0, (slot.card.x - slot.tile.x) * k),
                            ),
                            child: Image(
                              image: ResizeImage.resizeIfNeeded(
                                (slot.card.width * k * dpr).ceil(),
                                null,
                                thumbnailImage(Uri.file(path)),
                              ),
                              fit: BoxFit.cover,
                              gaplessPlayback: true,
                              errorBuilder: (_, _, _) =>
                                  const SizedBox.expand(),
                            ),
                          ),
                        ),
                      )
                    else
                      Positioned.fromRect(
                        rect: px(slot.tile),
                        // Le tireté est celui de la planche (`SheetPainter`).
                        child: const SizedBox.expand(
                          key: ForgeKeys.doneSlotEmpty,
                        ),
                      ),
                ],
              ),
            ),
          ),
        ),
        Text(caption, style: ForgeText.mono(ForgeSize.caption, color: c.fg3)),
      ],
    );
  }
}

/// Barre repliée : « Avertissements (n) — résumé » et chevron.
class _WarningsBar extends StatelessWidget {
  const _WarningsBar({
    required this.warnings,
    required this.expanded,
    required this.onTap,
  });

  final ForgeWarnings warnings;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final w = warnings;
    return InkWell(
      key: ForgeKeys.doneWarningsBar,
      onTap: onTap,
      child: Container(
        height: DoneView.barHeight,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: c.sf,
          border: Border(left: BorderSide(color: c.wa, width: 3)),
        ),
        child: Row(
          spacing: 10,
          children: [
            Icon(ForgeIcons.alert, size: 16, color: c.wa),
            Text(
              AppStrings.of(context).warningsLabel,
              style: ForgeText.ui(
                ForgeSize.body,
                color: c.fg1,
                weight: FontWeight.w700,
              ),
            ),
            Text(
              '(${w.count})',
              style: ForgeText.mono(ForgeSize.caption, color: c.fg3),
            ),
            Expanded(
              child: Text(
                '— ${AppStrings.of(context).warningsSummary(unrecognized: w.unrecognized.length, notFound: w.notFound.length, freeSlots: w.sheetFill?.free ?? 0)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ForgeText.ui(ForgeSize.body, color: c.fg3),
              ),
            ),
            Icon(
              expanded ? ForgeIcons.chevUp : ForgeIcons.chevDown,
              size: 16,
              color: c.fg3,
            ),
          ],
        ),
      ),
    );
  }
}

/// Avertissements dépliés (T2) : une rangée par avertissement, puis
/// « Modifier la decklist ».
class _WarningsPanel extends StatelessWidget {
  const _WarningsPanel({required this.warnings, required this.onEditDecklist});

  final ForgeWarnings warnings;
  final VoidCallback onEditDecklist;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final w = warnings;
    final rows = <Widget>[
      for (final line in w.unrecognized)
        _Row(
          title: 'Ligne non reconnue',
          middle: line.raw,
          note: AppStrings.of(context).unrecognizedNote(line.lineNumber),
        ),
      for (final card in w.notFound)
        _Row(
          title: GameScope.copyOf(context).notFoundTitleOne,
          middle: notFoundLine(card),
          note: AppStrings.of(context).notFoundNote,
        ),
      if (w.sheetFill case final fill?)
        _Row(
          title: AppStrings.of(context).sheetFillSectionTitle,
          text: AppStrings.of(context).sheetFillText(fill),
        ),
      if (w.upscaleSkipped case final reason?)
        _Row(
          title: AppStrings.of(context).upscaleSkippedTitle,
          text: '${AppStrings.of(context).upscaleSkippedLead(reason)}745×1040.',
        ),
    ];
    final line = BorderSide(color: c.bd);
    return Container(
      key: ForgeKeys.doneWarningsPanel,
      constraints: const BoxConstraints(maxHeight: 360),
      decoration: BoxDecoration(
        color: c.sf,
        border: Border(left: BorderSide(color: c.wa, width: 3)),
        boxShadow: ForgeShadow.ofColors(ForgeColors.of(context)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: rows,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(border: Border(top: line)),
            child: Align(
              alignment: Alignment.centerRight,
              child: ForgeSecondaryButton.flat(
                label: AppStrings.of(context).doneEditDecklistLabel,
                onPressed: onEditDecklist,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Une rangée `190 | reste | auto` : titre, ligne de la decklist, note ; ou
/// titre et texte courant.
class _Row extends StatelessWidget {
  const _Row({required this.title, this.middle, this.note, this.text});

  final String title;
  final String? middle;
  final String? note;
  final String? text;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      constraints: const BoxConstraints(minHeight: 44),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.bd)),
      ),
      child: Row(
        spacing: 12,
        children: [
          SizedBox(
            width: 190,
            child: Text(
              title,
              style: ForgeText.ui(
                ForgeSize.body,
                color: c.fg1,
                weight: FontWeight.w700,
              ),
            ),
          ),
          Expanded(
            child: text != null
                ? Text(text!, style: ForgeText.ui(ForgeSize.body, color: c.fg3))
                : Text(
                    middle ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ForgeText.mono(ForgeSize.caption, color: c.fg1),
                  ),
          ),
          if (note case final note?)
            Text(
              note,
              softWrap: false,
              style: ForgeText.ui(ForgeSize.body, color: c.fg3),
            ),
        ],
      ),
    );
  }
}

/// T3 : « Decklist copiée — collez-la dans Moxfield, Archidekt… ».
