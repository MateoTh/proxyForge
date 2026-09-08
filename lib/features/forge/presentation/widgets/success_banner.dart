import 'package:flutter/material.dart';

import '../cubit/forge_state.dart';
import '../forge_keys.dart';
import '../formats.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';
import 'forge_buttons.dart';

/// Bannière Terminé (FT-002, FT-012) : ZIP + PDF (C1, deux lignes de fichier
/// + dossier + « Ouvrir le PDF »), ZIP seul (C2, FT-002) ou PDF seul (C3).
class SuccessBanner extends StatelessWidget {
  const SuccessBanner({
    super.key,
    required this.outcome,
    required this.outputDir,
    required this.onReveal,
    required this.onRevealZip,
    required this.onRevealPdf,
    required this.onOpenPdf,
    required this.onNewDecklist,
  });

  final ForgeOutcome outcome;
  final String outputDir;
  final VoidCallback onReveal;
  final VoidCallback onRevealZip;
  final VoidCallback onRevealPdf;
  final VoidCallback onOpenPdf;
  final VoidCallback onNewDecklist;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final zip = outcome.zip;
    final pdf = outcome.pdf;
    final Widget body;
    if (zip != null && pdf != null) {
      body = _twoFiles(context, zip, pdf);
    } else if (pdf != null) {
      body = _single(
        context,
        icon: ForgeIcons.printer,
        name: pdf.name,
        detail: pdfOutcomeDetail(pdf),
        path: pdf.path,
        primary: _openPdfButton(pdf),
      );
    } else {
      final z = zip!;
      body = _single(
        context,
        icon: ForgeIcons.pkg,
        name: z.name,
        detail: '— ${z.fileCount} fichiers, ${formatBytes(z.bytes)}',
        path: z.path,
        primary: ForgePrimaryButton(
          label: revealLabel(Theme.of(context).platform),
          icon: ForgeIcons.folder,
          horizontalPadding: 16,
          onPressed: onReveal,
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: c.okbg,
        border: Border.all(color: c.ok),
        borderRadius: BorderRadius.circular(12),
      ),
      child: body,
    );
  }

  Widget _openPdfButton(PdfOutcome pdf) => ForgePrimaryButton(
    key: ForgeKeys.openPdf,
    label: 'Ouvrir le PDF',
    icon: ForgeIcons.printer,
    horizontalPadding: 16,
    // Sans page, aucun fichier n'a été écrit.
    onPressed: pdf.pageCount == 0 ? null : onOpenPdf,
  );

  Widget _newDecklistButton() => ForgeSecondaryButton(
    label: 'Nouvelle decklist',
    height: 36,
    horizontalPadding: 14,
    onPressed: onNewDecklist,
  );

  /// C2 / C3 : icône 24, nom + détail, chemin du fichier, primaire + Nouvelle.
  Widget _single(
    BuildContext context, {
    required IconData icon,
    required String name,
    required String detail,
    required String path,
    required Widget primary,
  }) {
    final c = ForgeColors.of(context);
    return Row(
      spacing: 16,
      children: [
        Icon(icon, size: 24, color: c.ok),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 3,
            children: [
              _nameLine(context, name, detail),
              Text(
                path,
                overflow: TextOverflow.ellipsis,
                style: ForgeText.mono(12, color: c.fg3),
              ),
            ],
          ),
        ),
        Row(spacing: 8, children: [primary, _newDecklistButton()]),
      ],
    );
  }

  /// C1 : deux lignes de fichier, dossier de sortie, « Ouvrir le PDF ».
  Widget _twoFiles(BuildContext context, ZipOutcome zip, PdfOutcome pdf) {
    final c = ForgeColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        _fileLine(
          context,
          icon: ForgeIcons.pkg,
          name: zip.name,
          detail: '— ${zip.fileCount} fichiers, ${formatBytes(zip.bytes)}',
          revealKey: ForgeKeys.revealZip,
          onReveal: onRevealZip,
        ),
        Container(height: 1, color: c.hl),
        _fileLine(
          context,
          icon: ForgeIcons.printer,
          name: pdf.name,
          detail: pdfOutcomeDetail(pdf),
          revealKey: ForgeKeys.revealPdf,
          onReveal: onRevealPdf,
        ),
        Row(
          spacing: 12,
          children: [
            Expanded(
              child: Text(
                outputDir,
                overflow: TextOverflow.ellipsis,
                style: ForgeText.mono(12, color: c.fg3),
              ),
            ),
            Row(
              spacing: 8,
              children: [_openPdfButton(pdf), _newDecklistButton()],
            ),
          ],
        ),
      ],
    );
  }

  Widget _fileLine(
    BuildContext context, {
    required IconData icon,
    required String name,
    required String detail,
    required Key revealKey,
    required VoidCallback onReveal,
  }) {
    final c = ForgeColors.of(context);
    return Row(
      spacing: 14,
      children: [
        Icon(icon, size: 20, color: c.ok),
        Expanded(child: _nameLine(context, name, detail)),
        ForgeSecondaryButton(
          key: revealKey,
          label: 'Révéler',
          onPressed: onReveal,
        ),
      ],
    );
  }

  Widget _nameLine(BuildContext context, String name, String detail) {
    final c = ForgeColors.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      spacing: 10,
      children: [
        Flexible(
          child: Text(
            name,
            overflow: TextOverflow.ellipsis,
            style: ForgeText.mono(15, color: c.fg1, weight: FontWeight.w500),
          ),
        ),
        Flexible(
          child: Text(
            detail,
            overflow: TextOverflow.ellipsis,
            style: ForgeText.ui(13, color: c.fg3),
          ),
        ),
      ],
    );
  }
}
