import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
    required this.decklist,
    required this.onReveal,
    required this.onRevealZip,
    required this.onRevealPdf,
    required this.onOpenPdf,
    required this.onNewDecklist,
  });

  final ForgeOutcome outcome;
  final String outputDir;

  /// Decklist saisie, réécrite avec les impressions choisies à l'Aperçu
  /// (FT-009) : c'est elle que « Copier la decklist actualisée » copie.
  final String decklist;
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
      // FT-052 : la copie de la decklist est une action à part, sur sa
      // propre ligne — les rangées maquettées (C1 / C2 / C3) sont intactes et
      // la bannière ne déborde jamais, même au format le plus étroit.
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          body,
          Row(children: [const Spacer(), _copyDecklistButton(context)]),
        ],
      ),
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

  /// FT-052 : la decklist réécrite (impressions choisies) va dans le
  /// presse-papiers, avec une confirmation — comme sur mobile (FT-049).
  Widget _copyDecklistButton(BuildContext context) => ForgeSecondaryButton(
    key: ForgeKeys.copyDecklist,
    label: copyDecklistLabel,
    height: 36,
    horizontalPadding: 14,
    onPressed: () => _copyDecklist(context),
  );

  Future<void> _copyDecklist(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: decklist));
    messenger.showSnackBar(
      const SnackBar(
        content: Text(decklistCopiedLabel),
        duration: Duration(seconds: 2),
      ),
    );
  }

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
