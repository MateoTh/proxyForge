import 'package:flutter/material.dart';

import '../../../domain/color_correction.dart';
import '../../../../../l10n/app_strings.dart';
import '../../../domain/models/card_language.dart';
import '../../../domain/models/display_language.dart';
import '../../../domain/models/print_settings.dart';
import '../../cubit/forge_state.dart';
import '../../formats.dart';
import '../../theme/forge_colors.dart';
import '../../theme/forge_icons.dart';
import '../../theme/forge_text.dart';
import '../mobile_formats.dart';
import '../mobile_keys.dart';
import '../widgets/back_tile.dart';
import '../widgets/mobile_buttons.dart';
import '../widgets/mobile_import_sheet.dart' show MobileSheetHeader;
import '../widgets/mobile_option_sheet.dart';
import '../widgets/mobile_top_bar.dart';
import '../../widgets/game_scope.dart';
import '../../widgets/card_format_scope.dart';

/// Réglages plein écran (FT-103, MB12) : barre 56, une seule liste en trois
/// groupes (Impression, Cartes, Fichiers), lignes de 50 qui ouvrent chacune
/// leur feuille de choix, puis la note d'upscale. Sans impression directe.
class MobileSettingsScreen extends StatelessWidget {
  const MobileSettingsScreen({
    super.key,
    required this.state,
    required this.onBack,
    required this.onPaper,
    required this.onBleed,
    required this.onDuplex,
    required this.onCutLayout,
    required this.onCutMarks,
    required this.onCardMarks,
    required this.onColorPreset,
    required this.onBackPreset,
    required this.onBackImage,
    required this.onClearBack,
    required this.onClearCache,
    required this.onCalibrate,
    this.onPreferredLanguage,
    this.onDisplayLanguage,
  });

  /// FT-079 : « Langue des cartes » ; `null` (web étroit) : pas de ligne.
  final ValueChanged<CardLanguage>? onPreferredLanguage;

  /// FT-130 : « Langue de l’app », groupe « Application » en dernier ;
  /// `null` : pas de groupe.
  final ValueChanged<DisplayLanguage>? onDisplayLanguage;
  final ForgeState state;
  final VoidCallback onBack;
  final ValueChanged<PaperSize> onPaper;
  final ValueChanged<Bleed> onBleed;
  final ValueChanged<Duplex> onDuplex;
  final ValueChanged<CutLayout> onCutLayout;
  final ValueChanged<CutMarks> onCutMarks;
  final ValueChanged<CardMarks> onCardMarks;

  /// FT-103 (décision de Matéo) : préréglages seuls, sans curseurs.
  final ValueChanged<ColorPreset> onColorPreset;
  final ValueChanged<BackPreset> onBackPreset;
  final VoidCallback onBackImage;
  final VoidCallback onClearBack;
  final VoidCallback onClearCache;

  /// FT-057 : écrit puis partage la planche de calibrage.
  final VoidCallback onCalibrate;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Column(
      children: [
        MobileTopBar(
          onSettings: null,
          showSettings: false,
          onBack: onBack,
          backKey: MobileKeys.settingsBack,
          title: AppStrings.of(context).settingsTitle,
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ..._print(context),
                ..._cards(context),
                ..._files(context),
                ..._app(context),
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    AppStrings.of(context).mobileUpscaleLine,
                    style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // --- Impression -----------------------------------------------------------

  List<Widget> _print(BuildContext context) {
    final c = ForgeColors.of(context);
    final print = state.settings.print;
    final duplexOn = print.duplex != Duplex.off;
    // FT-081 : en Silhouette, fond perdu et traits ne s'appliquent pas ;
    // FT-059 : sans traits de coupe, leur forme non plus.
    final silhouette = print.cutLayout == CutLayout.silhouette;
    final noteStyle = ForgeText.ui(ForgeSize.caption, color: c.fg3);
    return [
      _Title(AppStrings.of(context).printGroupTitle),
      // Décision de Matéo (FT-100) : le menu Papier reste, en tête.
      _Row(
        key: MobileKeys.rowPaper,
        label: AppStrings.of(context).paperRowLabel,
        value: print.paper.label,
        onTap: () => showMobileOptionSheet<PaperSize>(
          context,
          title: AppStrings.of(context).paperRowLabel,
          selected: print.paper,
          options: [
            for (final p in PaperSize.values)
              SheetOption(p, p.label, key: MobileKeys.paperOption(p)),
          ],
          onSelect: onPaper,
        ),
      ),
      _Row(
        key: MobileKeys.rowCutLayout,
        label: AppStrings.of(context).cutLayoutRowLabel,
        value: AppStrings.of(context).cutLayoutLabel(print.cutLayout),
        onTap: () => showMobileOptionSheet<CutLayout>(
          context,
          title: AppStrings.of(context).cutLayoutRowLabel,
          selected: print.cutLayout,
          options: [
            for (final layout in CutLayout.values)
              SheetOption(
                layout,
                AppStrings.of(context).cutLayoutLabel(layout),
                key: MobileKeys.cutLayoutOption(layout),
              ),
          ],
          onSelect: onCutLayout,
        ),
      ),
      _Row(
        key: MobileKeys.rowBleed,
        label: AppStrings.of(context).bleedRowLabel,
        value: AppStrings.of(context).bleedValueLabel(print.bleed),
        inert: silhouette,
        onTap: () => showMobileOptionSheet<Bleed>(
          context,
          title: AppStrings.of(context).bleedRowLabel,
          selected: print.bleed,
          options: [
            for (final b in Bleed.values)
              SheetOption(
                b,
                AppStrings.of(context).bleedValueLabel(b),
                key: MobileKeys.bleedOption(b),
              ),
          ],
          onSelect: onBleed,
        ),
      ),
      // FT-103 (MB12) : une ligne à trois choix, plus d'interrupteur.
      _Row(
        key: MobileKeys.rowDuplex,
        label: AppStrings.of(context).duplexRowLabel,
        value: AppStrings.of(context).duplexValueLabel(print.duplex),
        onTap: () => showMobileOptionSheet<Duplex>(
          context,
          title: AppStrings.of(context).duplexRowLabel,
          selected: print.duplex,
          options: [
            for (final d in Duplex.values)
              SheetOption(
                d,
                AppStrings.of(context).duplexValueLabel(d),
                key: MobileKeys.duplexOption(d),
              ),
          ],
          onSelect: onDuplex,
        ),
      ),
      _Row(
        key: MobileKeys.rowCutMarks,
        label: AppStrings.of(context).cutMarksRowLabel,
        value: AppStrings.of(context).cutMarksLabel(print.cutMarks),
        inert: silhouette,
        onTap: () => showMobileOptionSheet<CutMarks>(
          context,
          title: AppStrings.of(context).cutMarksRowLabel,
          selected: print.cutMarks,
          options: [
            for (final m in CutMarks.values)
              SheetOption(
                m,
                AppStrings.of(context).cutMarksLabel(m),
                key: MobileKeys.cutMarksOption(m),
              ),
          ],
          onSelect: onCutMarks,
        ),
      ),
      _Row(
        key: MobileKeys.rowCardMarks,
        label: AppStrings.of(context).cardMarksRowLabel,
        value: AppStrings.of(context).cardMarksLabel(print.cardMarks),
        inert: silhouette || print.cutMarks == CutMarks.none,
        onTap: () => showMobileOptionSheet<CardMarks>(
          context,
          title: AppStrings.of(context).cardMarksRowLabel,
          selected: print.cardMarks,
          options: [
            for (final m in CardMarks.values)
              SheetOption(
                m,
                AppStrings.of(context).cardMarksLabel(m),
                key: MobileKeys.cardMarksOption(m),
              ),
          ],
          onSelect: onCardMarks,
        ),
      ),
      // Sans recto-verso, aucun verso n'est imprimé : ligne inerte.
      _Row(
        key: MobileKeys.rowBack,
        label: AppStrings.of(context).backRowTitle,
        value: AppStrings.of(context).backDesignValue(print),
        inert: !duplexOn,
        onTap: () => _backSheet(context),
      ),
      Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 2,
          children: [
            Text(
              AppStrings.of(context).cutLayoutTooltip(print.cutLayout),
              style: noteStyle,
            ),
            Text(
              AppStrings.of(context)
                  .duplexNote(print, format: CardFormatScope.of(context)),
              style: noteStyle,
            ),
            if (silhouette)
              Text(
                AppStrings.of(context).silhouetteTemplatesNote,
                style: noteStyle,
              ),
          ],
        ),
      ),
      // FT-057 : action, pas réglage — donc un bouton, hors des lignes.
      Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Align(
          alignment: Alignment.centerLeft,
          child: MobileSecondaryButton(
            key: MobileKeys.calibrationButton,
            label: AppStrings.of(context).calibrationButtonLabel,
            icon: ForgeIcons.printer,
            height: 44,
            onPressed: onCalibrate,
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(
          AppStrings.of(context).calibrationNote(state.calibration),
          style: noteStyle,
        ),
      ),
    ];
  }

  // --- Cartes ---------------------------------------------------------------

  List<Widget> _cards(BuildContext context) {
    final print = state.settings.print;
    // Les langues du jeu courant seulement ; la préférée reste enregistrée
    // pour les autres jeux.
    final languages = GameScope.languagesOf(context);
    final language = shownLanguage(languages, state.settings.preferredLanguage);
    return [
      _Title(AppStrings.of(context).cardsGroupTitle),
      if (onPreferredLanguage case final onLanguage?)
        _Row(
          key: MobileKeys.rowLanguage,
          label: AppStrings.of(context).languageGroupTitle,
          value: AppStrings.of(context).cardLanguageLabel(language),
          onTap: () => showMobileOptionSheet<CardLanguage>(
            context,
            title: AppStrings.of(context).languageGroupTitle,
            selected: language,
            note: AppStrings.of(context).mobileLanguageSheetNote,
            options: [
              for (final l in languages)
                SheetOption(
                  l,
                  AppStrings.of(context).cardLanguageLabel(l),
                  detail: l.tag,
                  key: MobileKeys.languageOption(l),
                ),
            ],
            onSelect: onLanguage,
          ),
        ),
      _Row(
        key: MobileKeys.rowColor,
        label: AppStrings.of(context).colorGroupTitle,
        value: AppStrings.of(context).colorPresetLabel(print.colorPreset),
        onTap: () => showMobileOptionSheet<ColorPreset>(
          context,
          title: AppStrings.of(context).colorGroupTitle,
          selected: print.colorPreset,
          options: [
            for (final p in const [
              ColorPreset.neutral,
              ColorPreset.bright,
              ColorPreset.vivid,
            ])
              SheetOption(
                p,
                AppStrings.of(context).colorPresetLabel(p),
                key: MobileKeys.colorOption(p),
              ),
          ],
          onSelect: onColorPreset,
        ),
      ),
    ];
  }

  // --- Fichiers -------------------------------------------------------------

  List<Widget> _files(BuildContext context) {
    return [
      _Title(AppStrings.of(context).filesGroupTitle),
      // Ligne informative : rien à ouvrir, donc pas de chevron.
      _Row(
        label: AppStrings.of(context).outputDirRowLabel,
        value: outputDirLabel(state.settings.outputDir),
      ),
      _Row(
        key: MobileKeys.rowCache,
        label: AppStrings.of(context).cacheRowLabel,
        value: AppStrings.of(context).cacheSizeValue(state.cache),
        onTap: () => _cacheSheet(context),
      ),
    ];
  }

  // --- Application (FT-130, AC-4) -------------------------------------------

  /// Ligne et feuille comme « Langue des cartes » ; la valeur est la langue
  /// affichée ; chaque langue se nomme dans sa langue.
  List<Widget> _app(BuildContext context) {
    final onLanguage = onDisplayLanguage;
    if (onLanguage == null) return const [];
    final strings = AppStrings.of(context);
    return [
      _Title(strings.appGroupTitle),
      _Row(
        key: MobileKeys.rowDisplayLanguage,
        label: strings.appLanguageLabel,
        value: strings.language.nativeName,
        onTap: () => showMobileOptionSheet<DisplayLanguage>(
          context,
          title: strings.appLanguageLabel,
          selected: strings.language,
          options: [
            for (final l in DisplayLanguage.values)
              SheetOption(
                l,
                l.nativeName,
                key: MobileKeys.displayLanguageOption(l),
              ),
          ],
          onSelect: onLanguage,
        ),
      ),
    ];
  }

  // --- Feuilles -------------------------------------------------------------

  Future<void> _backSheet(BuildContext context) {
    final print = state.settings.print;
    final preset = print.backPreset;
    final custom = preset == null && print.backImagePath != null;
    final none = preset == null && print.backImagePath == null;
    return _sheet(
      context,
      title: AppStrings.of(context).backRowTitle,
      builder: (sheet) {
        final c = ForgeColors.of(sheet);
        void pick(VoidCallback action) {
          Navigator.of(sheet).pop();
          action();
        }

        return SizedBox(
          height: BackTile.height + 6 + 16 + 8,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            children: [
              for (final p in BackPreset.values)
                if (p.availableFor(GameScope.gameOf(context))) ...[
                  BackTile(
                    key: MobileKeys.backTile(p),
                    label: AppStrings.of(context).backPresetLabel(p),
                    asset: p.assetFor(GameScope.gameOf(context)),
                    selected: preset == p,
                    onTap: () => pick(() => onBackPreset(p)),
                  ),
                  const SizedBox(width: 10),
                ],
              BackTile(
                key: MobileKeys.backTileNone,
                label: AppStrings.of(context).backNoneLabel,
                fill: c.bd,
                icon: ForgeIcons.slash,
                selected: none,
                onTap: () => pick(onClearBack),
              ),
              const SizedBox(width: 10),
              BackTile(
                key: MobileKeys.backTileCustom,
                label: AppStrings.of(context).backCustomLabel,
                fill: c.fg3,
                icon: ForgeIcons.image,
                selected: custom,
                onTap: () => pick(onBackImage),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _cacheSheet(BuildContext context) => _sheet(
    context,
    title: AppStrings.of(context).cacheRowLabel,
    builder: (sheet) {
      final c = ForgeColors.of(sheet);
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Text(
              AppStrings.of(context).cacheSummary(state.cache),
              style: ForgeText.ui(ForgeSize.body, color: c.fg3),
            ),
            MobileSecondaryButton(
              key: MobileKeys.clearCacheButton,
              label: AppStrings.of(context).clearCacheLabel,
              icon: ForgeIcons.trash,
              height: 44,
              onPressed: () {
                Navigator.of(sheet).pop();
                onClearCache();
              },
            ),
          ],
        ),
      );
    },
  );

  /// Feuille des Réglages : cadre des feuilles mobiles (FT-102), en-tête 52.
  Future<void> _sheet(
    BuildContext context, {
    required String title,
    required WidgetBuilder builder,
  }) {
    final c = ForgeColors.of(context);
    return showModalBottomSheet<void>(
      context: context,
      barrierColor: c.scrim,
      backgroundColor: c.sf,
      elevation: 0,
      isScrollControlled: true,
      shape: Border(top: BorderSide(color: c.fg1)),
      builder: (sheet) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MobileSheetHeader(
                title: title,
                onClose: () => Navigator.of(sheet).pop(),
              ),
              builder(sheet),
            ],
          ),
        ),
      ),
    );
  }
}

/// Titre de groupe (MB12) : `body` gras `fg1`, à 16 du groupe précédent.
class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 4),
      child: Text(
        text,
        style: ForgeText.ui(
          ForgeSize.body,
          color: c.fg1,
          weight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Ligne de réglage (MB12) : 50 au moins, filet bas `bd` ; libellé `body`
/// `fg1`, valeur `body` `fg3` + chevron `fg3`. Sans [onTap] : pas de
/// chevron. [inert] : atténuée à 50 % et sans action (FT-081).
class _Row extends StatelessWidget {
  const _Row({
    super.key,
    required this.label,
    required this.value,
    this.onTap,
    this.inert = false,
  });

  final String label;
  final String value;
  final VoidCallback? onTap;
  final bool inert;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final row = InkWell(
      onTap: inert ? null : onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 50),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: c.bd)),
        ),
        child: Row(
          spacing: 12,
          children: [
            Text(label, style: ForgeText.ui(ForgeSize.body, color: c.fg1)),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                spacing: 6,
                children: [
                  Flexible(
                    child: Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: ForgeText.ui(ForgeSize.body, color: c.fg3),
                    ),
                  ),
                  if (onTap != null)
                    Icon(ForgeIcons.chevRight, size: 18, color: c.fg3),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    return inert ? Opacity(opacity: .5, child: IgnorePointer(child: row)) : row;
  }
}
