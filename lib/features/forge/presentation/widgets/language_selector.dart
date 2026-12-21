import '../../../../l10n/app_strings.dart';

import 'package:flutter/material.dart';

import '../../domain/models/card_language.dart';
import '../cubit/forge_state.dart';
import '../forge_keys.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';

/// Sélecteur « Langue » de l'en-tête du panneau (FT-080, maquette 1C–1F,
/// approche 1) : code + nom + « · préférée » / rien / « · seule langue »
/// (désactivé) ; menu « Langue préférée (Français) », puis les langues de
/// l'impression.
class LanguageSelector extends StatelessWidget {
  const LanguageSelector({
    super.key,
    required this.preview,
    required this.onChanged,
    required this.onRetry,
    this.compact = false,
  });

  final PreviewState preview;

  /// En-tête chargé (design appliqué, carte répartie) : code et chevron
  /// seuls, le libellé complet en infobulle.
  final bool compact;

  static double _text(BuildContext context, String text, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  /// Largeur du sélecteur compact (code et chevron).
  static double compactWidth(BuildContext context, PreviewState preview) {
    final lang = preview.openOnlyEnglish
        ? CardLanguage.en
        : preview.openLanguage!;
    return 22 +
        _text(
          context,
          lang.tag,
          ForgeText.mono(12, color: Colors.transparent),
        ) +
        6 +
        16;
  }

  /// Largeur du sélecteur complet (libellé, code, nom, suffixe), mesurée
  /// avec ses polices : le panneau passe en [compact] s'il ne tient pas.
  static double fullWidth(BuildContext context, PreviewState preview) {
    final only = preview.openOnlyEnglish;
    final lang = only ? CardLanguage.en : preview.openLanguage!;
    final suffix = only
        ? AppStrings.of(context).onlyLanguageSuffix
        : preview.openLanguageChosen
        ? null
        : AppStrings.of(context).preferredLanguageSuffix;
    final ui = ForgeText.ui(13, color: Colors.transparent);
    return _text(context, AppStrings.of(context).languageSelectorLabel, ui) +
        8 +
        22 + // bordure et marges du bouton
        _text(
          context,
          lang.tag,
          ForgeText.mono(12, color: Colors.transparent),
        ) +
        6 +
        _text(
          context,
          AppStrings.of(context).cardLanguageLabel(lang),
          ForgeText.ui(13, color: Colors.transparent, weight: FontWeight.w700),
        ) +
        (suffix == null ? 0 : 6 + _text(context, suffix, ui)) +
        6 +
        16;
  }

  /// `null` : revenir à la langue préférée.
  final ValueChanged<CardLanguage?> onChanged;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final only = preview.openOnlyEnglish;
    final lang = only ? CardLanguage.en : preview.openLanguage!;
    final suffix = only
        ? AppStrings.of(context).onlyLanguageSuffix
        : preview.openLanguageChosen
        ? null
        : AppStrings.of(context).preferredLanguageSuffix;
    final button = Container(
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: c.sf,
        border: Border.all(color: c.bd),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Text(lang.tag, style: ForgeText.mono(12, color: c.fg2)),
          if (!compact) ...[
            Text(
              AppStrings.of(context).cardLanguageLabel(lang),
              style: ForgeText.ui(13, color: c.fg1, weight: FontWeight.w700),
            ),
            if (suffix != null)
              Text(suffix, style: ForgeText.ui(13, color: c.fg4)),
          ],
          Icon(ForgeIcons.chevDown, size: 16, color: c.fg4),
        ],
      ),
    );
    // Taille naturelle : le nom et le groupe du panneau cèdent la place.
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        if (!compact)
          Text(
            AppStrings.of(context).languageSelectorLabel,
            style: ForgeText.ui(13, color: c.fg3),
          ),
        Opacity(
          opacity: only ? .5 : 1,
          child: PopupMenuButton<_Choice>(
            key: ForgeKeys.languageSelector,
            enabled: !only,
            tooltip: compact
                ? AppStrings.of(context).languageSelectorTooltip(lang, suffix)
                : '',
            position: PopupMenuPosition.under,
            constraints: const BoxConstraints(minWidth: 280, maxWidth: 340),
            onSelected: (choice) => switch (choice) {
              _Retry() => onRetry(),
              _Pick(:final language) => onChanged(language),
            },
            itemBuilder: (context) => _items(context),
            child: button,
          ),
        ),
      ],
    );
  }

  List<PopupMenuEntry<_Choice>> _items(BuildContext context) {
    final c = ForgeColors.of(context);
    final card = preview.openCard!;
    final langs = preview.openPrintLanguages;
    final preferred = preview.preferredLanguage;
    final preferredLow =
        langs?.any((l) => l.language == preferred && l.lowRes) ?? false;
    Widget low() => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 3,
      children: [
        Icon(ForgeIcons.imageOff, size: 12, color: c.wa),
        Text(
          AppStrings.of(context).lowResShort,
          style: ForgeText.ui(11, color: c.wa),
        ),
      ],
    );
    Widget check(bool on) => SizedBox(
      width: 16,
      child: on ? Icon(ForgeIcons.check, size: 16, color: c.fg1) : null,
    );
    return [
      PopupMenuItem<_Choice>(
        key: ForgeKeys.languageMenuPreferred,
        value: const _Pick(null),
        height: 36,
        child: Row(
          spacing: 8,
          children: [
            Icon(ForgeIcons.undo, size: 14, color: c.fg3),
            Flexible(
              child: Text(
                AppStrings.of(context).preferredLanguageLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ForgeText.ui(13, color: c.fg1),
              ),
            ),
            Flexible(
              child: Text(
                AppStrings.of(context).preferredLanguageHint(preferred),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ForgeText.ui(13, color: c.fg4),
              ),
            ),
            const Spacer(),
            if (preferredLow) low(),
            check(!preview.openLanguageChosen),
          ],
        ),
      ),
      const PopupMenuDivider(height: 9),
      PopupMenuItem<_Choice>(
        enabled: false,
        height: 24,
        child: Text(
          AppStrings.of(context).printLanguagesCaption(card.code),
          style: ForgeText.ui(11, color: c.fg4, weight: FontWeight.w700),
        ),
      ),
      if (preview.openLanguagesFailed)
        PopupMenuItem<_Choice>(
          key: ForgeKeys.languagesRetry,
          value: const _Retry(),
          height: 32,
          child: Row(
            spacing: 6,
            children: [
              Flexible(
                child: Text(
                  AppStrings.of(context).languagesFailed,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ForgeText.ui(13, color: c.fg3),
                ),
              ),
              Text('·', style: ForgeText.ui(13, color: c.fg4)),
              Text(
                AppStrings.of(context).languagesRetryLabel,
                style: ForgeText.ui(13, color: c.fg1),
              ),
            ],
          ),
        )
      else if (langs == null)
        PopupMenuItem<_Choice>(
          enabled: false,
          height: 32,
          child: Text(
            AppStrings.of(context).languagesLoading,
            style: ForgeText.ui(13, color: c.fg4),
          ),
        )
      else
        for (final l in langs)
          PopupMenuItem<_Choice>(
            key: ForgeKeys.languageMenuItem(l.language),
            value: _Pick(l.language),
            height: 32,
            child: Row(
              spacing: 8,
              children: [
                SizedBox(
                  width: 30,
                  child: Text(
                    l.language.tag,
                    style: ForgeText.mono(12, color: c.fg2),
                  ),
                ),
                Expanded(
                  child: Text(
                    AppStrings.of(context).cardLanguageLabel(l.language),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ForgeText.ui(13, color: c.fg1),
                  ),
                ),
                if (l.lowRes) low(),
                check(card.explicitLang == l.language),
              ],
            ),
          ),
    ];
  }
}

sealed class _Choice {
  const _Choice();
}

class _Pick extends _Choice {
  const _Pick(this.language);
  final CardLanguage? language;
}

class _Retry extends _Choice {
  const _Retry();
}
