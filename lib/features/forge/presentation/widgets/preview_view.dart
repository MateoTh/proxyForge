import '../../../../l10n/app_strings.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../cubit/forge_state.dart';
import '../forge_keys.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';
import 'copied_toast.dart';
import 'export_menu.dart';
import 'forge_buttons.dart';
import 'printings_panel.dart';
import 'warnings_bar.dart';

/// Aperçu desktop recomposé (FT-098, maquette page 3, A1) : bandeau sans
/// cadre (fichier, résumé, Mes designs, langue préférée), la grille dans
/// [body], la barre d'avertissements, le pied avec « Copier la decklist »,
/// « Retour » et « Forger ». Le panneau des impressions et la grande carte
/// sont posés par la page au-dessus.
class PreviewView extends StatefulWidget {
  const PreviewView({
    super.key,
    required this.state,
    required this.body,
    required this.footerLeading,
    required this.onDesigns,
    required this.onBack,
    required this.onForge,
    this.printColors,
    this.missingBar,
    this.export,
    this.importBar,
    this.isWeb = false,
  });

  /// FT-121 : le menu « Exporter » à la place de « Copier la decklist ».
  final DeckExportActions? export;

  /// FT-121 (E5b) : « Deck importé : … », au-dessus du pied.
  final Widget? importBar;

  final bool isWeb;

  final ForgeState state;

  /// Le défilement commun cartes + jetons (FT-022), construit par la page.
  final Widget body;

  /// Gauche du pied : « 1 carte modifiée », cartes restées en anglais,
  /// designs manquants, ou la variante couleurs d'impression (FT-060).
  final Widget footerLeading;

  /// Interrupteur des couleurs d'impression (FT-060), quand une couleur est
  /// réglée.
  final Widget? printColors;

  /// FT-099 (M5) : barre d'image manquante, juste au-dessus du pied.
  final Widget? missingBar;

  final VoidCallback onDesigns;
  final VoidCallback onBack;
  final VoidCallback? onForge;

  /// Hauteur du pied : filet 1 + 14 + bouton 40 + 18.
  static const double footerHeight = 73;
  static const Duration copiedFor = Duration(seconds: 2);

  @override
  State<PreviewView> createState() => _PreviewViewState();
}

class _PreviewViewState extends State<PreviewView> {
  bool _copied = false;
  Timer? _copiedTimer;

  @override
  void dispose() {
    _copiedTimer?.cancel();
    super.dispose();
  }

  /// La decklist réécrite au fil des choix (FT-009), celle que Forger lira.
  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.state.input.text ?? ''));
    if (!mounted) return;
    _copiedTimer?.cancel();
    setState(() => _copied = true);
    _copiedTimer = Timer(PreviewView.copiedFor, () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final state = widget.state;
    final preview = state.preview!;
    final summary = preview.summary;
    final progress = preview.languageProgress;
    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            28,
            18,
            28,
            PreviewView.footerHeight,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              Row(
                key: ForgeKeys.previewBar,
                spacing: 10,
                children: [
                  Icon(ForgeIcons.fileText, size: 16, color: c.fg3),
                  Flexible(
                    child: Text(
                      AppStrings.of(context).inputDisplayName(state.input),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ForgeText.mono(ForgeSize.caption, color: c.fg1),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      '— ${AppStrings.of(context).parseDetail(summary.lineCount, summary.cardCount)}'
                      '${AppStrings.of(context).tokenCountSuffix(preview.tokenCount)}'
                      '${progress == null ? '' : ' · ${AppStrings.of(context).languageProgressLabel(progress.language, progress.done, progress.total)}'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ForgeText.ui(ForgeSize.body, color: c.fg3),
                    ),
                  ),
                  ?widget.printColors,
                  ForgeSecondaryButton.bar(
                    key: ForgeKeys.designsButton,
                    label: AppStrings.of(context).designsLabel,
                    icon: ForgeIcons.images,
                    onPressed: widget.onDesigns,
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: Text(
                      AppStrings.of(context).previewPreferredLanguage,
                      style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
                    ),
                  ),
                  Container(
                    key: ForgeKeys.previewLanguage,
                    height: 18,
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    alignment: Alignment.center,
                    color: c.sf2,
                    child: Text(
                      preview.preferredLanguage.tag,
                      style: ForgeText.mono(
                        ForgeSize.caption,
                        color: c.fg1,
                      ).copyWith(height: 1),
                    ),
                  ),
                ],
              ),
              Expanded(child: widget.body),
              // FT-028 : la place de la barre est réservée.
              if (!preview.shownWarnings.isEmpty)
                WarningsBar(warnings: preview.shownWarnings)
              else
                const SizedBox(height: WarningsBar.collapsedHeight),
              ?widget.missingBar,
              if (widget.export?.status case DeckExportRefused(:final names))
                ExportRefusedBar(
                  names: names,
                  onRemove: widget.export!.onRemoveDesigns,
                ),
              ?widget.importBar,
            ],
          ),
        ),
        Positioned(
          left: 28,
          right: 28,
          bottom: 0,
          height: PreviewView.footerHeight,
          child: Container(
            padding: const EdgeInsets.only(top: 14, bottom: 18),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: c.bd)),
            ),
            child: Row(
              spacing: 10,
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: widget.footerLeading,
                  ),
                ),
                if (widget.export case final export?)
                  ExportMenu(
                    actions: export,
                    isWeb: widget.isWeb,
                    copied: _copied,
                    onCopy: _copy,
                    enabled: state.hasDecklist,
                  )
                else
                  ForgeSecondaryButton.screen(
                    key: ForgeKeys.copyDecklist,
                    label: _copied
                        ? AppStrings.of(context).decklistCopiedLabel
                        : AppStrings.of(context).copyDecklistShortLabel,
                    icon: _copied ? ForgeIcons.check : ForgeIcons.copy,
                    onPressed: _copy,
                  ),
                ForgeSecondaryButton.screen(
                  key: ForgeKeys.previewBack,
                  label: AppStrings.of(context).previewBackLabel,
                  onPressed: widget.onBack,
                ),
                ForgePrimaryButton.screen(
                  key: ForgeKeys.forgeButton,
                  label: AppStrings.of(context).forgeLabel,
                  icon: ForgeIcons.hammer,
                  onPressed: widget.onForge,
                ),
              ],
            ),
          ),
        ),
        if (_copied)
          Positioned(
            left: 0,
            right: 0,
            bottom: preview.open == null
                ? PreviewView.footerHeight + 19
                : PreviewView.footerHeight +
                      PrintingsPanel.heightOf(
                        preview,
                        MediaQuery.sizeOf(context),
                      ) +
                      16,
            child: const Center(child: CopiedToast()),
          ),
        if (widget.export?.status case final DeckExportDone done)
          Positioned(
            left: 28,
            right: 28,
            bottom: PreviewView.footerHeight + 19,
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

/// FT-099 (M5) : « « Bolt alter » n'est plus dans Mes designs. », avec
/// « Importer l'image… » et « Garder 2ED 162 ». Fond `sf`, filet gauche 3
/// `wa`.
class MissingDesignBar extends StatelessWidget {
  const MissingDesignBar({
    super.key,
    required this.name,
    required this.code,
    required this.onImport,
    required this.onKeep,
  });

  final String name;
  final String code;
  final VoidCallback onImport;
  final VoidCallback onKeep;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      key: ForgeKeys.missingDesignBar,
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: c.sf,
        border: Border(left: BorderSide(color: c.wa, width: 3)),
      ),
      child: Row(
        spacing: 10,
        children: [
          Icon(ForgeIcons.alert, size: 16, color: c.wa),
          Expanded(
            child: Text(
              AppStrings.of(context).missingDesignBarText(name),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ForgeText.ui(ForgeSize.body, color: c.fg1),
            ),
          ),
          ForgeSecondaryButton.flat(
            key: ForgeKeys.missingDesignImport,
            label: AppStrings.of(context).missingDesignImportLabel,
            icon: ForgeIcons.upload,
            onPressed: onImport,
          ),
          ForgeSecondaryButton.flat(
            key: ForgeKeys.missingDesignKeep,
            label: AppStrings.of(context).keepPrintingLabel(code),
            onPressed: onKeep,
          ),
        ],
      ),
    );
  }
}
