import '../../../../l10n/app_strings.dart';

import 'package:flutter/material.dart';

import '../cubit/deck_transfer_state.dart';
import '../forge_keys.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_shadow.dart';
import '../theme/forge_text.dart';

/// FT-121 : les gestes d'export d'un deck, passés par la page à l'Aperçu et
/// à Terminé. Sans eux (mobile, tests), « Copier la decklist » reste un
/// bouton.
class DeckExportActions {
  const DeckExportActions({
    required this.status,
    required this.designs,
    required this.onSaveText,
    required this.onExportZip,
    required this.onReveal,
    required this.onDismiss,
    required this.onRemoveDesigns,
  });

  /// L'export en cours, fait ou refusé.
  final DeckExportStatus? status;

  /// Designs perso cités par la decklist (explication de l'entrée ZIP).
  final int designs;

  final VoidCallback onSaveText;
  final VoidCallback onExportZip;
  final VoidCallback onReveal;
  final VoidCallback onDismiss;
  final VoidCallback onRemoveDesigns;

  bool get running => status is DeckExportRunning;
}

/// FT-121 (E1, E2, E8) : « Exporter » + chevron, à la place de « Copier la
/// decklist » ; menu de 340 sous filet d'encre, trois entrées (titre en 700,
/// explication dessous). Ouvert : bouton inversé encre / papier.
class ExportMenu extends StatelessWidget {
  const ExportMenu({
    super.key,
    required this.actions,
    required this.isWeb,
    required this.copied,
    required this.onCopy,
    required this.enabled,
    this.height = 40,
  });

  final DeckExportActions actions;
  final bool isWeb;

  /// « Copié » juste après « Copier la decklist ».
  final bool copied;
  final VoidCallback onCopy;

  /// Désactivé sans deck.
  final bool enabled;

  /// 40 dans le pied de l'Aperçu, 32 dans Terminé.
  final double height;

  static const double menuWidth = 340;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final running = actions.running;
    return MenuAnchor(
      alignmentOffset: const Offset(0, 4),
      style: MenuStyle(
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(vertical: 4),
        ),
        backgroundColor: WidgetStatePropertyAll(c.sf),
        side: WidgetStatePropertyAll(BorderSide(color: c.fg1)),
        shape: const WidgetStatePropertyAll(RoundedRectangleBorder()),
        // Comme le menu du jeu (FT-114) : filet d'encre, sans ombre Material.
        elevation: const WidgetStatePropertyAll(0),
      ),
      menuChildren: [
        _Entry(
          key: ForgeKeys.exportCopy,
          icon: ForgeIcons.copy,
          title: AppStrings.of(context).exportCopyTitle,
          hint: AppStrings.of(context).exportCopyHint,
          onPressed: onCopy,
        ),
        _Entry(
          key: ForgeKeys.exportText,
          icon: ForgeIcons.fileText,
          title: AppStrings.of(context).exportTextTitle(isWeb: isWeb),
          hint: AppStrings.of(context).exportTextHint,
          onPressed: actions.onSaveText,
        ),
        _Entry(
          key: ForgeKeys.exportZip,
          icon: ForgeIcons.pkg,
          title: AppStrings.of(context).exportZipTitle(isWeb: isWeb),
          hint: AppStrings.of(context).exportZipHint(actions.designs),
          onPressed: actions.onExportZip,
        ),
      ],
      builder: (context, controller, _) {
        final open = controller.isOpen;
        final off = !enabled || running;
        final fg = off ? c.fg3 : (open ? c.bg : c.fg1);
        final label = running
            ? AppStrings.of(context).exportRunningLabel
            : copied
            ? AppStrings.of(context).decklistCopiedLabel
            : AppStrings.of(context).exportMenuLabel;
        return Tooltip(
          message: AppStrings.of(context).exportMenuTooltip,
          child: Material(
            color: off ? c.sf2 : (open ? c.fg1 : Colors.transparent),
            shape: off
                ? const RoundedRectangleBorder()
                : RoundedRectangleBorder(
                    side: BorderSide(color: open ? c.fg1 : c.bd),
                  ),
            child: InkWell(
              key: ForgeKeys.exportMenu,
              onTap: off
                  ? null
                  : () => open ? controller.close() : controller.open(),
              hoverColor: c.hl.withValues(alpha: .5),
              child: Container(
                height: height,
                padding: EdgeInsets.symmetric(
                  horizontal: height > 32 ? 20 : 12,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 8,
                  children: [
                    if (running)
                      SizedBox.square(
                        dimension: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: c.fg3,
                        ),
                      )
                    else if (copied)
                      Icon(ForgeIcons.check, size: 16, color: fg),
                    Text(
                      label,
                      style: ForgeText.ui(
                        ForgeSize.body,
                        color: fg,
                        weight: FontWeight.w700,
                      ),
                    ),
                    if (!running && !copied)
                      Icon(
                        open ? ForgeIcons.chevUp : ForgeIcons.chevDown,
                        size: 16,
                        color: fg,
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Entry extends StatelessWidget {
  const _Entry({
    super.key,
    required this.icon,
    required this.title,
    required this.hint,
    required this.onPressed,
  });

  final IconData icon;
  final String title;
  final String hint;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return MenuItemButton(
      onPressed: onPressed,
      style: ButtonStyle(
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        ),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        minimumSize: const WidgetStatePropertyAll(
          Size(ExportMenu.menuWidth, 0),
        ),
        maximumSize: const WidgetStatePropertyAll(
          Size(ExportMenu.menuWidth, double.infinity),
        ),
        shape: const WidgetStatePropertyAll(RoundedRectangleBorder()),
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) =>
              s.contains(WidgetState.hovered) || s.contains(WidgetState.focused)
              ? c.sf2
              : Colors.transparent,
        ),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      child: SizedBox(
        width: ExportMenu.menuWidth - 28,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(icon, size: 16, color: c.fg3),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    title,
                    style: ForgeText.ui(
                      ForgeSize.body,
                      color: c.fg1,
                      weight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    hint,
                    style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// FT-121 (E2b) : « Deck exporté : … » à l'encre, centré au-dessus du pied,
/// avec « Révéler dans le Finder » (desktop) et fermer.
class ExportDoneToast extends StatelessWidget {
  const ExportDoneToast({
    super.key,
    required this.done,
    required this.isWeb,
    required this.onReveal,
    required this.onDismiss,
  });

  final DeckExportDone done;
  final bool isWeb;
  final VoidCallback onReveal;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final style = ForgeText.ui(ForgeSize.body, color: c.bg);
    // L'unique ombre de Forge (FT-091) : l'avis flotte.
    return DecoratedBox(
      key: ForgeKeys.exportDoneBar,
      decoration: BoxDecoration(
        boxShadow: ForgeShadow.ofColors(ForgeColors.of(context)),
      ),
      child: Material(
        color: c.fg1,
        child: Container(
          height: 40,
          padding: const EdgeInsets.only(left: 14, right: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 12,
            children: [
              Icon(ForgeIcons.checkCircle, size: 16, color: c.bg),
              Flexible(
                child: Text(
                  AppStrings.of(context).exportDoneText(done, isWeb: isWeb),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: style,
                ),
              ),
              if (!isWeb)
                TextButton(
                  key: ForgeKeys.exportReveal,
                  onPressed: onReveal,
                  style: TextButton.styleFrom(
                    foregroundColor: c.bg,
                    textStyle: style.copyWith(
                      decoration: TextDecoration.underline,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  child: Text(
                    AppStrings.of(context)
                        .revealLabel(Theme.of(context).platform),
                  ),
                ),
              IconButton(
                key: ForgeKeys.exportDismiss,
                tooltip: AppStrings.of(context).designsCloseLabel,
                iconSize: 16,
                color: c.bg,
                icon: const Icon(ForgeIcons.x),
                onPressed: onDismiss,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bandeau sous la grille : fond `sf`, filet gauche 3 (`ok` ou `er`), début
/// du texte en 700.
class _TransferBar extends StatelessWidget {
  const _TransferBar({
    super.key,
    required this.ok,
    required this.text,
    required this.actions,
  });

  final bool ok;
  final String text;
  final List<Widget> actions;

  /// « Deck importé : » / « Deck importé. » / « Export impossible. » en 700.
  static (String, String) _split(String text) {
    final m = RegExp(r'^[^.:]*[.:]').firstMatch(text);
    if (m == null) return ('', text);
    return (m[0]!, text.substring(m.end));
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final accent = ok ? c.ok : c.er;
    final (lead, rest) = _split(text);
    return Container(
      constraints: BoxConstraints(minHeight: ok ? 48 : 56),
      padding: EdgeInsets.fromLTRB(12, 6, ok ? 4 : 12, 6),
      decoration: BoxDecoration(
        color: c.sf,
        border: Border(left: BorderSide(color: accent, width: 3)),
      ),
      child: Row(
        spacing: 10,
        children: [
          Icon(
            ok ? ForgeIcons.checkCircle : ForgeIcons.alert,
            size: 16,
            color: accent,
          ),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: lead,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  TextSpan(text: rest),
                ],
              ),
              style: ForgeText.ui(ForgeSize.body, color: c.fg1),
            ),
          ),
          ...actions,
        ],
      ),
    );
  }
}

/// FT-121 (E7d) : export refusé, « Retirer le design ».
class ExportRefusedBar extends StatelessWidget {
  const ExportRefusedBar({
    super.key,
    required this.names,
    required this.onRemove,
  });

  final List<String> names;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => _TransferBar(
    key: ForgeKeys.exportRefusedBar,
    ok: false,
    text: AppStrings.of(context).exportRefusedText(names),
    actions: [
      OutlinedButton(
        key: ForgeKeys.exportRemoveDesigns,
        onPressed: onRemove,
        style: _secondary(context),
        child: Text(AppStrings.of(context).removeDesignsLabel(names.length)),
      ),
    ],
  );
}

/// FT-121 (E5b, E5c) : « Deck importé : … », « Voir Mes designs », fermer.
class ImportNoticeBar extends StatelessWidget {
  const ImportNoticeBar({
    super.key,
    required this.text,
    required this.onSeeDesigns,
    required this.onDismiss,
  });

  final String text;
  final VoidCallback onSeeDesigns;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return _TransferBar(
      key: ForgeKeys.importNoticeBar,
      ok: true,
      text: text,
      actions: [
        TextButton(
          key: ForgeKeys.importSeeDesigns,
          onPressed: onSeeDesigns,
          style: TextButton.styleFrom(
            foregroundColor: c.fg1,
            textStyle: ForgeText.ui(
              ForgeSize.body,
              color: c.fg1,
              weight: FontWeight.w700,
            ).copyWith(decoration: TextDecoration.underline),
          ),
          child: Text(AppStrings.of(context).seeDesignsLabel),
        ),
        IconButton(
          key: ForgeKeys.importNoticeDismiss,
          tooltip: AppStrings.of(context).designsCloseLabel,
          iconSize: 16,
          color: c.fg3,
          icon: const Icon(ForgeIcons.x),
          onPressed: onDismiss,
        ),
      ],
    );
  }
}

ButtonStyle _secondary(BuildContext context) {
  final c = ForgeColors.of(context);
  return OutlinedButton.styleFrom(
    foregroundColor: c.fg1,
    side: BorderSide(color: c.bd),
    shape: const RoundedRectangleBorder(),
    minimumSize: const Size(0, 32),
    textStyle: ForgeText.ui(
      ForgeSize.body,
      color: c.fg1,
      weight: FontWeight.w700,
    ),
  );
}
