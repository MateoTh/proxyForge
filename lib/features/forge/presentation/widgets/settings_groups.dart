import 'package:flutter/material.dart';

import '../../../../app/app_info.dart';
import '../../../../l10n/app_strings.dart';
import '../../domain/color_correction.dart';
import '../../domain/models/card_language.dart';
import '../../domain/models/display_language.dart';
import '../../domain/models/engine_status.dart';
import '../../domain/models/forge_settings.dart';
import '../../domain/models/print_settings.dart';
import '../cubit/forge_state.dart';
import '../forge_keys.dart';
import '../formats.dart';
import '../mobile/mobile_formats.dart' show outputDirLabel;
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_radius.dart';
import '../theme/forge_text.dart';
import 'card_format_scope.dart';
import 'card_tile.dart';
import 'corrected_image.dart';
import 'forge_buttons.dart';
import 'forge_checkbox.dart';
import 'forge_segmented.dart';
import 'forge_slider.dart';
import 'game_scope.dart';
import 'layouts/layout_list.dart';
import 'skeleton.dart';

/// FT-132 : les groupes des Réglages (organisation B, maquette
/// `refs/reglages-refonte`), dans l'ordre de la liste. Les quatre premiers
/// forment la famille « Cette impression », les trois autres
/// « Application ».
enum SettingsGroup {
  print,
  duplex,
  cards,
  color,
  language,
  files,
  about;

  bool get isPrintFamily => index <= color.index;
}

/// Grisé des Réglages : opacité 0,45 et inerte (maquette).
const double settingsGreyedOpacity = .45;

/// Ce que la plateforme propose (FT-132, écarts E5, E6, E8 de la spec) :
/// pas d'upscale sur le web ni sur le téléphone, couleur en préréglages
/// seuls sur le téléphone, « Ce navigateur » sur le web.
class SettingsHost {
  const SettingsHost({this.isWeb = false, this.isMobile = false});

  final bool isWeb;
  final bool isMobile;

  bool get upscale => !isWeb && !isMobile;
  bool get customColor => !isMobile;
  bool get colorSheet => !isMobile;
}

/// Les gestes des Réglages ; un geste `null` retire sa ligne.
class SettingsActions {
  const SettingsActions({
    required this.onPaper,
    required this.onBleed,
    required this.onDuplex,
    required this.onCutMarks,
    required this.onCutLayout,
    required this.onCardMarks,
    required this.onCalibrate,
    required this.onChooseBackImage,
    required this.onChooseBackPreset,
    required this.onClearBackImage,
    required this.onColorPreset,
    required this.onClearCache,
    this.onPreferredLanguage,
    this.onDisplayLanguage,
    this.onChooseOutputDir,
    this.onSkipUpscale,
    this.onCustomMidtones,
    this.onCustomVibrance,
    this.onIllustrationUpscale,
    this.onColorSheet,
    this.onShowLicenses,
    this.onCardMarkPlacement,
    this.onCardMarkLength,
    this.onCardMarkWidth,
    this.onCardMarkColor,
    this.onTwoSided,
    this.onLayout,
    this.layoutEdit,
  });

  /// FT-137 : choisir une perso ; `null` : rien ne se choisit.
  final ValueChanged<String>? onLayout;

  /// FT-137 : créer, modifier, dupliquer, supprimer (desktop, web large) ;
  /// `null` (téléphone, web étroit, M8) : la liste sert au choix seul.
  final LayoutEditActions? layoutEdit;

  final ValueChanged<PaperSize> onPaper;
  final ValueChanged<Bleed> onBleed;
  final ValueChanged<Duplex> onDuplex;
  final ValueChanged<CutMarks> onCutMarks;
  final ValueChanged<CutLayout> onCutLayout;
  final ValueChanged<CardMarks> onCardMarks;
  final VoidCallback onCalibrate;
  final VoidCallback onChooseBackImage;
  final ValueChanged<BackPreset> onChooseBackPreset;
  final VoidCallback onClearBackImage;
  final ValueChanged<ColorPreset> onColorPreset;
  final VoidCallback onClearCache;
  final ValueChanged<CardLanguage>? onPreferredLanguage;
  final ValueChanged<DisplayLanguage>? onDisplayLanguage;
  final VoidCallback? onChooseOutputDir;
  final ValueChanged<bool>? onSkipUpscale;
  final ValueChanged<int>? onCustomMidtones;
  final ValueChanged<int>? onCustomVibrance;
  final ValueChanged<int>? onIllustrationUpscale;
  final VoidCallback? onColorSheet;
  final VoidCallback? onShowLicenses;

  /// FT-132 R3 : détail des traits aux cartes ; `null` : pas de ligne.
  final ValueChanged<CardMarkPlacement>? onCardMarkPlacement;
  final ValueChanged<double>? onCardMarkLength;
  final ValueChanged<double>? onCardMarkWidth;
  final ValueChanged<CardMarkColor>? onCardMarkColor;

  /// FT-132 R4 : cartes à deux côtés ; `null` : pas de ligne.
  final ValueChanged<TwoSidedPrint>? onTwoSided;
}

/// Titre d'un groupe, selon la plateforme (E5, Q4, E10).
String settingsGroupTitle(
  AppStrings s,
  SettingsGroup group,
  SettingsHost host,
) => switch (group) {
  SettingsGroup.print => s.printGroupTitle,
  SettingsGroup.duplex => s.duplexGroupTitle,
  SettingsGroup.cards =>
    host.upscale ? s.cardsIllustrationTitle : s.cardsGroupTitle,
  SettingsGroup.color => s.colorGroupTitle,
  SettingsGroup.language => s.appLanguageLabel,
  SettingsGroup.files =>
    host.isWeb
        ? s.webBrowserTabLabel
        : host.isMobile
        ? s.filesGroupTitle
        : s.filesEngineTitle,
  SettingsGroup.about => s.aboutTitle,
};

/// Résumé de la ligne d'un groupe (contrat FT-132).
String settingsGroupSummary(
  BuildContext context,
  SettingsGroup group,
  ForgeState state,
  SettingsHost host,
) {
  final s = AppStrings.of(context);
  final print = state.settings.print;
  switch (group) {
    case SettingsGroup.print:
      return s.printSummary(print, activeLayoutName(s, print));
    case SettingsGroup.duplex:
      return s.duplexSummary(print);
    case SettingsGroup.cards:
      final language = s.cardLanguageLabel(
        shownLanguage(
          GameScope.languagesOf(context),
          state.settings.preferredLanguage,
        ),
      );
      return host.upscale
          ? '$language · ${s.percentText('${state.settings.illustrationUpscale}')}'
          : language;
    case SettingsGroup.color:
      return s.colorPresetLabel(print.colorPreset);
    case SettingsGroup.language:
      return s.language.nativeName;
    case SettingsGroup.files:
      return host.isWeb
          ? s.webImagesSummary(state.cache)
          : s.cacheGroupSummary(state.cache);
    case SettingsGroup.about:
      return appVersion;
  }
}

/// Légende de famille de la liste : Martian Mono 12 `fg3`, 37 de haut,
/// texte en bas (maquette RB1).
class SettingsFamilyLegend extends StatelessWidget {
  const SettingsFamilyLegend(this.text, {super.key, this.inset = 20});

  final String text;
  final double inset;

  @override
  Widget build(BuildContext context) => Container(
    height: 37,
    alignment: Alignment.bottomLeft,
    padding: EdgeInsets.only(left: inset, bottom: 9),
    child: Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: ForgeText.mono(
        ForgeSize.caption,
        color: ForgeColors.of(context).fg3,
      ),
    ),
  );
}

/// Ligne d'un groupe : titre 14 gras, résumé 12 `fg3`, chevron ; filet haut
/// `bd`. [selected] : ligne inversée (fond `fg1`, texte `bg`), sans chevron
/// (RB1). 50 de haut sur grand écran, 56 sur étroit.
class SettingsGroupRow extends StatefulWidget {
  const SettingsGroupRow({
    super.key,
    required this.title,
    required this.summary,
    required this.onTap,
    this.selected = false,
    this.height = 50,
    this.inset = 20,
  });

  final String title;
  final String summary;
  final VoidCallback onTap;
  final bool selected;
  final double height;
  final double inset;

  @override
  State<SettingsGroupRow> createState() => _SettingsGroupRowState();
}

class _SettingsGroupRowState extends State<SettingsGroupRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final selected = widget.selected;
    final fg = selected ? c.bg : c.fg1;
    final sub = selected ? c.bg : c.fg3;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          height: widget.height + 1,
          padding: EdgeInsets.only(left: widget.inset, right: 16),
          decoration: BoxDecoration(
            color: selected
                ? c.fg1
                : _hover
                ? c.hl
                : null,
            border: Border(top: BorderSide(color: c.bd)),
          ),
          child: Row(
            spacing: 8,
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ForgeText.ui(
                        ForgeSize.body,
                        color: fg,
                        weight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      widget.summary,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ForgeText.ui(ForgeSize.caption, color: sub),
                    ),
                  ],
                ),
              ),
              if (!selected) Icon(ForgeIcons.chevRight, size: 16, color: c.fg3),
            ],
          ),
        ),
      ),
    );
  }
}

/// Contenu d'un groupe (FT-132), partagé par le tiroir du grand écran
/// ([narrow] faux) et le second écran de l'étroit ([narrow] vrai : libellé
/// au-dessus de son contrôle, pleine largeur).
class SettingsGroupBody extends StatelessWidget {
  const SettingsGroupBody({
    super.key,
    required this.group,
    required this.state,
    required this.host,
    required this.actions,
    this.narrow = false,
    this.thumbnailImage,
  });

  final SettingsGroup group;
  final ForgeState state;
  final SettingsHost host;
  final SettingsActions actions;
  final bool narrow;

  /// Vignettes (dos perso, paire Avant / Après) ; `null` : réseau.
  final ThumbnailImage? thumbnailImage;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: switch (group) {
      SettingsGroup.print => _print(context),
      SettingsGroup.duplex => _duplex(context),
      SettingsGroup.cards => _cards(context),
      SettingsGroup.color => _color(context),
      SettingsGroup.language => _language(context),
      SettingsGroup.files =>
        host.isWeb
            ? _browser(context)
            : host.isMobile
            ? _mobileFiles(context)
            : _files(context),
      SettingsGroup.about => _about(context),
    },
  );

  // --- Impression (RB1, RB7, RB9) -------------------------------------------

  List<Widget> _print(BuildContext context) {
    final s = AppStrings.of(context);
    final print = state.settings.print;
    // FT-081, E1 : en Silhouette, la machine découpe aux cotes SCM — fond
    // perdu et traits ne s'appliquent pas ; leurs valeurs restent.
    final silhouette = print.cutLayout == CutLayout.silhouette;
    // FT-137 (Q2) : une copie de Silhouette garde le fond perdu de
    // l'Impression sur son pourtour ; seuls les traits restent grisés.
    final fixedSilhouette = silhouette && print.activeLayout == null;
    // FT-132 (E2) : les traits aux cartes ne dépendent plus des traits de
    // coupe ; leur détail se grise avec « Aucun » (RB16) et en Silhouette.
    final noCardMarks = silhouette || print.cardMarks == CardMarks.none;
    return [
      ...settingsPaperAndLayout(context, state, actions, narrow: narrow),
      // FT-137 (Q10, E3) : la ligne de grille en mono est retirée, le
      // résumé de chaque ligne la remplace.
      SettingsAttached(
        legend: s.dependsOnLayout(activeLayoutName(s, print)),
        children: [
          _greyed(
            fixedSilhouette,
            _line(
              context,
              s.bleedRowLabel,
              _segmented<Bleed>(
                values: Bleed.values,
                selected: print.bleed,
                label: s.bleedLabel,
                onChanged: actions.onBleed,
                horizontalPadding: 12,
              ),
            ),
          ),
          _greyed(
            silhouette,
            _line(
              context,
              s.cutMarksRowLabel,
              _segmented<CutMarks>(
                values: CutMarks.values,
                selected: print.cutMarks,
                label: s.cutMarksLabel,
                onChanged: actions.onCutMarks,
                horizontalPadding: 12,
              ),
            ),
          ),
          _greyed(
            silhouette,
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 5,
              children: [
                _line(
                  context,
                  s.cardMarksRowLabel,
                  _segmented<CardMarks>(
                    values: CardMarks.values,
                    selected: print.cardMarks,
                    label: s.cardMarksLabel,
                    onChanged: actions.onCardMarks,
                  ),
                ),
                _Note(s.cardMarksNote),
              ],
            ),
          ),
          if (_hasCardMarkDetail)
            _greyed(
              noCardMarks,
              CardMarkDetail(print: print, actions: actions, narrow: narrow),
            ),
          _Note(s.cutLayoutTooltip(print.cutLayout)),
          if (fixedSilhouette) ...[
            _Note(s.silhouetteGreyNote),
            _Note(s.silhouetteNote(print.paper)),
            _Note(s.silhouetteTemplatesNote),
          ],
        ],
      ),
    ];
  }

  // --- Recto-verso et dos (RB5, RB14, RB15) ---------------------------------

  List<Widget> _duplex(BuildContext context) {
    final s = AppStrings.of(context);
    final c = ForgeColors.of(context);
    final print = state.settings.print;
    final duplexOff = print.duplex == Duplex.off;
    final custom = print.backImagePath != null && print.backPreset == null;
    final flip = s.duplexFlipPhrase(print, format: CardFormatScope.of(context));
    final game = GameScope.gameOf(context);
    return [
      _line(
        context,
        s.duplexRowLabel,
        _segmented<Duplex>(
          values: Duplex.values,
          selected: print.duplex,
          label: s.duplexLabel,
          onChanged: actions.onDuplex,
        ),
      ),
      if (flip != null) _Note('$flip.'),
      // FT-057, E4, E7 : sur toutes les plateformes, phrase de l'app.
      SettingsAttached(
        legend: s.duplexAlignLegend,
        children: [
          _SheetRow(
            button: ForgeSecondaryButton.flat(
              key: ForgeKeys.calibrationButton,
              label: s.calibrationButtonLabel,
              onPressed: actions.onCalibrate,
            ),
            text: s.calibrationInlineNote(state.calibration),
          ),
        ],
      ),
      SettingsAttached(
        legend: s.backRowTitle,
        children: [
          _greyed(
            duplexOff,
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                ForgeSegmented<bool>(
                  values: const [false, true],
                  selected: custom,
                  label: (v) => s.backSourceLabel(custom: v),
                  expand: true,
                  equal: true,
                  onChanged: (v) {
                    if (v == custom) return;
                    if (v) return actions.onChooseBackImage();
                    // Retour aux dos intégrés : le dos « Officiel » du jeu
                    // s'il existe, sinon aucun.
                    if (BackPreset.classic.availableFor(game)) {
                      actions.onChooseBackPreset(BackPreset.classic);
                    } else {
                      actions.onClearBackImage();
                    }
                  },
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: _BackRow(
                    print: print,
                    thumbnailImage: thumbnailImage ?? cardThumbnail,
                    onNone: actions.onClearBackImage,
                    onPreset: actions.onChooseBackPreset,
                    onCustom: actions.onChooseBackImage,
                    onClear: actions.onClearBackImage,
                  ),
                ),
                if (custom)
                  Row(
                    spacing: 8,
                    children: [
                      Flexible(
                        child: Text(
                          fileNameOf(print.backImagePath!),
                          overflow: TextOverflow.ellipsis,
                          style: ForgeText.mono(
                            ForgeSize.caption,
                            color: c.fg1,
                          ),
                        ),
                      ),
                      _SmallX(
                        key: ForgeKeys.backImageClear,
                        size: 18,
                        onTap: actions.onClearBackImage,
                      ),
                    ],
                  ),
              ],
            ),
          ),
          if (duplexOff) _Note(s.backImageHelpNoDuplex),
        ],
      ),
      // FT-132 R4 (Q3) : jamais grisé, il vaut avec et sans recto-verso.
      if (actions.onTwoSided case final onTwoSided?)
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 4,
          children: [
            _line(
              context,
              s.twoSidedRow,
              _segmented<TwoSidedPrint>(
                values: TwoSidedPrint.values,
                selected: print.twoSided,
                label: s.twoSidedLabel,
                onChanged: onTwoSided,
              ),
            ),
            _Note(s.twoSidedNote),
          ],
        ),
    ];
  }

  // --- Cartes et illustration (RB12) ----------------------------------------

  List<Widget> _cards(BuildContext context) {
    final s = AppStrings.of(context);
    final c = ForgeColors.of(context);
    final settings = state.settings;
    final illustration = settings.illustrationUpscale;
    final upscaleOff = settings.skipUpscale || state.engine is! EngineReady;
    final fullCount = [...?state.preview?.cards]
        .where((c) => c.unknownFrame)
        .length;
    return [
      if (actions.onPreferredLanguage case final onLanguage?) ...[
        _line(
          context,
          s.languageGroupTitle,
          _LanguageMenu(
            selected: settings.preferredLanguage,
            onChanged: onLanguage,
            width: narrow ? null : 200,
          ),
        ),
        _Note(s.mobileLanguageSheetNote),
      ],
      // FT-063 : texte toujours upscalé, illustration dosée ; pas d'upscale
      // sur le web ni sur le téléphone (E5).
      if (host.upscale && actions.onIllustrationUpscale != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: _greyed(
            upscaleOff,
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                _TitleRow(
                  s.illustrationGroupTitle,
                  s.percentText('$illustration'),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 4,
                  children: [
                    ForgeSlider(
                      key: ForgeKeys.illustrationUpscale,
                      value: illustration,
                      max: 100,
                      step: ForgeSettings.illustrationStep,
                      onChanged: actions.onIllustrationUpscale!,
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          s.illustrationMinLabel,
                          style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
                        ),
                        Text(
                          s.illustrationMaxLabel,
                          style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
                        ),
                      ],
                    ),
                  ],
                ),
                _Note(upscaleOff ? s.illustrationOffNote : s.illustrationNote),
                if (!upscaleOff && illustration < 100 && fullCount > 0)
                  _Note(s.fullUpscaleCount(fullCount)),
              ],
            ),
          ),
        ),
    ];
  }

  // --- Couleur (RB4) ---------------------------------------------------------

  List<Widget> _color(BuildContext context) {
    final s = AppStrings.of(context);
    final print = state.settings.print;
    final preset = print.colorPreset;
    // E6 : préréglages seuls sur le téléphone (FT-103).
    final presets = host.customColor
        ? ColorPreset.values
        : const [ColorPreset.neutral, ColorPreset.bright, ColorPreset.vivid];
    final custom = host.customColor && preset == ColorPreset.custom;
    final hasDeck = state.hasDecklist;
    return [
      ForgeSegmented<ColorPreset>(
        values: presets,
        selected: presets.contains(preset) ? preset : ColorPreset.neutral,
        label: s.colorPresetLabel,
        onChanged: actions.onColorPreset,
        expand: true,
        equal: true,
      ),
      if (custom)
        SettingsAttached(
          legend: s.colorPresetLabel(ColorPreset.custom),
          children: [
            _SliderRow(
              label: s.colorMidtonesLabel,
              display: signedValue(print.customMidtones),
              slider: ForgeSlider(
                key: ForgeKeys.colorMidtones,
                value: print.customMidtones,
                max: ColorCorrection.maxMidtones,
                step: ColorCorrection.step,
                onChanged: actions.onCustomMidtones ?? (_) {},
              ),
            ),
            _SliderRow(
              label: s.colorVibranceLabel,
              display: s.percentText(signedValue(print.customVibrance)),
              slider: ForgeSlider(
                key: ForgeKeys.colorVibrance,
                value: print.customVibrance,
                max: ColorCorrection.maxVibrance,
                step: ColorCorrection.step,
                onChanged: actions.onCustomVibrance ?? (_) {},
              ),
            ),
          ],
        ),
      // D5 : la paire Avant / Après reste (pas sur le téléphone, E6).
      if (host.customColor)
        Align(
          alignment: Alignment.centerLeft,
          child: _RenderPair(
            sample: state.renderSample,
            correction: print.colorCorrection,
            thumbnailImage: thumbnailImage,
          ),
        ),
      _Note(s.colorNote(preset)),
      // E3 : la planche couleur reste (FT-060).
      if (host.colorSheet && actions.onColorSheet != null)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: _SheetRow(
            button: ForgeSecondaryButton.flat(
              key: ForgeKeys.colorSheetButton,
              label: s.colorSheetButtonLabel,
              onPressed: !hasDeck ? null : actions.onColorSheet,
            ),
            text: s.colorSheetNote(state.colorSheet, hasDeck: hasDeck),
          ),
        ),
    ];
  }

  // --- Langue de l'app (RB13, FT-130) ---------------------------------------

  List<Widget> _language(BuildContext context) {
    final onLanguage = actions.onDisplayLanguage;
    if (onLanguage == null) return const [];
    final s = AppStrings.of(context);
    return [
      KeyedSubtree(
        key: ForgeKeys.displayLanguageRow,
        child: _line(
          context,
          s.appLanguageLabel,
          _segmented<DisplayLanguage>(
            values: DisplayLanguage.values,
            selected: s.language,
            label: (l) => l.nativeName,
            onChanged: onLanguage,
          ),
        ),
      ),
    ];
  }

  // --- Fichiers et moteur (RB6) ---------------------------------------------

  List<Widget> _files(BuildContext context) {
    final s = AppStrings.of(context);
    final c = ForgeColors.of(context);
    final cache = state.cache;
    // FT-033 : moteur intégré, seule source.
    final engineReady = state.engine is EngineReady;
    final model = state.settings.model;
    return [
      _Title(s.outputDirTitle),
      Row(
        spacing: 10,
        children: [
          Expanded(child: _Field(state.settings.outputDir)),
          if (actions.onChooseOutputDir != null)
            ForgeSecondaryButton.flat(
              label: s.editPathLabel,
              icon: ForgeIcons.folder,
              onPressed: actions.onChooseOutputDir,
            ),
        ],
      ),
      const SizedBox(height: 6),
      _Title(s.engineTitle),
      Row(
        spacing: 8,
        children: [
          Icon(
            engineReady ? ForgeIcons.checkCircle : ForgeIcons.alert,
            size: 16,
            color: engineReady ? c.ok : c.er,
          ),
          Flexible(
            child: Text(
              engineReady ? s.bundledEnginePath : s.engineUnavailableLabel,
              overflow: TextOverflow.ellipsis,
              style: ForgeText.ui(
                ForgeSize.body,
                color: engineReady ? c.fg1 : c.er,
              ),
            ),
          ),
          if (engineReady && model != null)
            Flexible(
              child: Text(
                model,
                overflow: TextOverflow.ellipsis,
                style: ForgeText.mono(ForgeSize.caption, color: c.fg3),
              ),
            ),
        ],
      ),
      // FT-043, E8 : réglage persistant, indépendant du statut du moteur.
      if (actions.onSkipUpscale case final onSkip?)
        SettingsCheckboxRow(
          key: ForgeKeys.settingsSkipUpscale,
          checked: state.settings.skipUpscale,
          label: s.skipUpscaleLabel,
          onChanged: onSkip,
        ),
      const SizedBox(height: 6),
      _Title(s.cacheImagesTitle),
      Row(
        spacing: 10,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  cache?.path ?? s.noPathLabel,
                  overflow: TextOverflow.ellipsis,
                  style: ForgeText.mono(
                    ForgeSize.caption,
                    color: cache == null ? c.fg3 : c.fg1,
                  ),
                ),
                Text(
                  cache == null
                      ? '—'
                      : '${s.formatBytes(cache.bytes)} · ${cache.imageCount} images',
                  overflow: TextOverflow.ellipsis,
                  style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
                ),
              ],
            ),
          ),
          ForgeSecondaryButton.flat(
            key: ForgeKeys.clearCacheButton,
            label: s.clearCacheLabel,
            onPressed: actions.onClearCache,
          ),
        ],
      ),
    ];
  }

  // --- Fichiers du téléphone (Q4) -------------------------------------------

  List<Widget> _mobileFiles(BuildContext context) {
    final s = AppStrings.of(context);
    final c = ForgeColors.of(context);
    return [
      _line(
        context,
        s.outputDirRowLabel,
        Text(
          outputDirLabel(state.settings.outputDir),
          overflow: TextOverflow.ellipsis,
          style: ForgeText.mono(ForgeSize.caption, color: c.fg1),
        ),
      ),
      const SizedBox(height: 6),
      _Title(s.cacheRowLabel),
      Text(
        s.cacheSummary(state.cache),
        style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
      ),
      Align(
        alignment: Alignment.centerLeft,
        child: ForgeSecondaryButton.flat(
          key: ForgeKeys.clearCacheButton,
          label: s.clearCacheLabel,
          onPressed: actions.onClearCache,
        ),
      ),
    ];
  }

  // --- Ce navigateur (FT-106, web) ------------------------------------------

  List<Widget> _browser(BuildContext context) {
    final s = AppStrings.of(context);
    final c = ForgeColors.of(context);
    final cache = state.cache;
    return [
      _Title(s.webImagesTitle),
      Row(
        spacing: 10,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  s.webImagesKept,
                  style: ForgeText.ui(ForgeSize.body, color: c.fg1),
                ),
                Text(
                  cache == null
                      ? '—'
                      : s.webCacheLine(cache.imageCount, cache.bytes),
                  overflow: TextOverflow.ellipsis,
                  style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
                ),
              ],
            ),
          ),
          ForgeSecondaryButton.flat(
            key: ForgeKeys.clearCacheButton,
            label: s.clearCacheLabel,
            onPressed: actions.onClearCache,
          ),
        ],
      ),
      const SizedBox(height: 6),
      _Title(s.webSettingsKeptTitle),
      Text(
        s.webSettingsKeptFor(GameScope.copyOf(context)),
        style: ForgeText.ui(ForgeSize.body, color: c.fg3),
      ),
      const SizedBox(height: 6),
      _Title(s.webOnWebTitle),
      Text(s.webOnWebNote, style: ForgeText.ui(ForgeSize.body, color: c.fg3)),
    ];
  }

  // --- À propos (FT-036, E12) ------------------------------------------------

  List<Widget> _about(BuildContext context) {
    final s = AppStrings.of(context);
    final c = ForgeColors.of(context);
    return [
      Text(
        '$appName $appVersion (build $appBuild)',
        style: ForgeText.mono(ForgeSize.caption, color: c.fg1),
      ),
      _Note(appCopyright),
      if (host.upscale) ...[
        _Note(s.engineCreditLine),
        Text(
          s.engineSourceLine(engineSourceUrl),
          overflow: TextOverflow.ellipsis,
          style: ForgeText.mono(ForgeSize.caption, color: c.fg3),
        ),
      ],
      if (actions.onShowLicenses case final onLicenses?)
        Align(
          alignment: Alignment.centerLeft,
          child: ForgeSecondaryButton.flat(
            label: s.licensesLabel,
            onPressed: onLicenses,
          ),
        ),
    ];
  }

  // --- Lignes ----------------------------------------------------------------

  Widget _line(BuildContext context, String label, Widget control) =>
      SettingsLine(label: label, control: control, narrow: narrow);

  Widget _segmented<T>({
    required List<T> values,
    required T selected,
    required String Function(T) label,
    required ValueChanged<T> onChanged,
    double horizontalPadding = 10,
  }) => ForgeSegmented<T>(
    values: values,
    selected: selected,
    label: label,
    onChanged: onChanged,
    horizontalPadding: horizontalPadding,
    expand: narrow,
    equal: narrow,
  );

  Widget _greyed(bool grey, Widget child) => settingsGreyed(grey, child);

  bool get _hasCardMarkDetail =>
      actions.onCardMarkPlacement != null &&
      actions.onCardMarkLength != null &&
      actions.onCardMarkWidth != null &&
      actions.onCardMarkColor != null;
}

/// Détail des traits aux cartes (FT-132 R3, maquette RB1, RB2, RB16) :
/// replié, une ligne « Détail » et son résumé ; déplié, le bloc rattaché
/// « Détail des traits aux cartes » (Placement, Longueur, Épaisseur,
/// Couleur). Replié à chaque ouverture des Réglages (Q2.5) ; la légende du
/// bloc le replie.
class CardMarkDetail extends StatefulWidget {
  const CardMarkDetail({
    super.key,
    required this.print,
    required this.actions,
    this.narrow = false,
  });

  final PrintSettings print;
  final SettingsActions actions;
  final bool narrow;

  /// Outil de captures de QA seulement (`tool/qa`, RB2, RB16) : le détail
  /// s'ouvre déplié. Jamais modifié par l'app.
  static bool debugStartOpen = false;

  @override
  State<CardMarkDetail> createState() => _CardMarkDetailState();
}

class _CardMarkDetailState extends State<CardMarkDetail> {
  bool _open = CardMarkDetail.debugStartOpen;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final c = ForgeColors.of(context);
    final print = widget.print;
    final actions = widget.actions;
    final border = BoxDecoration(
      border: Border(left: BorderSide(color: c.fg3, width: 2)),
    );
    if (!_open) {
      return MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          key: ForgeKeys.cardMarkDetail,
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => _open = true),
          child: Container(
            margin: const EdgeInsets.only(left: 5),
            padding: const EdgeInsets.only(left: 14),
            constraints: const BoxConstraints(minHeight: 40),
            decoration: border,
            child: Row(
              spacing: 12,
              children: [
                Text(
                  s.cardMarkDetailRow,
                  style: ForgeText.ui(ForgeSize.body, color: c.fg3),
                ),
                Expanded(
                  child: Text(
                    s.cardMarkSummary(print),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: ForgeText.mono(ForgeSize.caption, color: c.fg1),
                  ),
                ),
                Icon(ForgeIcons.chevRight, size: 16, color: c.fg3),
              ],
            ),
          ),
        ),
      );
    }
    Widget line(String label, Widget control) =>
        SettingsLine(label: label, control: control, narrow: widget.narrow);
    Widget segmented<T>(
      List<T> values,
      T selected,
      String Function(T) label,
      ValueChanged<T> onChanged,
    ) => ForgeSegmented<T>(
      values: values,
      selected: selected,
      label: label,
      onChanged: onChanged,
      expand: widget.narrow,
      equal: widget.narrow,
    );
    final length = print.cardMarkLength;
    final width = print.cardMarkWidth;
    const eps = 1e-9;
    return Container(
      margin: const EdgeInsets.only(left: 5),
      padding: const EdgeInsets.fromLTRB(14, 2, 0, 2),
      decoration: border,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 5,
        children: [
          GestureDetector(
            key: ForgeKeys.cardMarkDetail,
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _open = false),
            child: Text(
              s.cardMarkDetailLegend,
              style: ForgeText.mono(ForgeSize.caption, color: c.fg3),
            ),
          ),
          line(
            s.cardMarkPlacementRow,
            segmented<CardMarkPlacement>(
              CardMarkPlacement.values,
              print.cardMarkPlacement,
              s.cardMarkPlacementLabel,
              actions.onCardMarkPlacement!,
            ),
          ),
          line(
            s.cardMarkLengthRow,
            SettingsStepper(
              value: s.mmValue(length),
              minusKey: ForgeKeys.cardMarkLengthMinus,
              plusKey: ForgeKeys.cardMarkLengthPlus,
              onMinus: length > PrintSettings.cardMarkLengthMin + eps
                  ? () => actions.onCardMarkLength!(
                      PrintSettings.clampCardMarkLength(
                        length - PrintSettings.cardMarkLengthStep,
                      ),
                    )
                  : null,
              onPlus: length < PrintSettings.cardMarkLengthMax - eps
                  ? () => actions.onCardMarkLength!(
                      PrintSettings.clampCardMarkLength(
                        length + PrintSettings.cardMarkLengthStep,
                      ),
                    )
                  : null,
            ),
          ),
          line(
            s.cardMarkWidthRow,
            SettingsStepper(
              value: s.mmValue(width),
              minusKey: ForgeKeys.cardMarkWidthMinus,
              plusKey: ForgeKeys.cardMarkWidthPlus,
              onMinus: width > PrintSettings.cardMarkWidthMin + eps
                  ? () => actions.onCardMarkWidth!(
                      PrintSettings.clampCardMarkWidth(
                        width - PrintSettings.cardMarkWidthStep,
                      ),
                    )
                  : null,
              onPlus: width < PrintSettings.cardMarkWidthMax - eps
                  ? () => actions.onCardMarkWidth!(
                      PrintSettings.clampCardMarkWidth(
                        width + PrintSettings.cardMarkWidthStep,
                      ),
                    )
                  : null,
            ),
          ),
          line(
            s.cardMarkColorRow,
            segmented<CardMarkColor>(
              CardMarkColor.values,
              print.cardMarkColor,
              s.cardMarkColorLabel,
              actions.onCardMarkColor!,
            ),
          ),
        ],
      ),
    );
  }
}

/// Compteur − / + des Réglages (FT-132), au dessin du compteur des jetons :
/// cases de 30 sous filet `bd`, valeur mono 12 au centre. Un geste `null`
/// atténue son signe et le rend inerte (borne atteinte).
class SettingsStepper extends StatelessWidget {
  const SettingsStepper({
    super.key,
    required this.value,
    required this.onMinus,
    required this.onPlus,
    this.minusKey,
    this.plusKey,
    this.valueKey,
  });

  final String value;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;
  final Key? minusKey;
  final Key? plusKey;

  /// FT-137 : clé de la valeur (colonnes, lignes de l'éditeur).
  final Key? valueKey;

  static const double cell = 30;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    Widget button(Key? key, IconData icon, VoidCallback? onTap) => MouseRegion(
      cursor: onTap == null ? MouseCursor.defer : SystemMouseCursors.click,
      child: GestureDetector(
        key: key,
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox.square(
          dimension: cell,
          child: Icon(icon, size: 14, color: onTap == null ? c.fg3 : c.fg1),
        ),
      ),
    );
    final divider = Container(width: 1, height: cell, color: c.bd);
    // Sous son libellé (étroit), la colonne étire ses enfants : le compteur
    // garde sa largeur, calé à gauche.
    return Align(
      alignment: AlignmentDirectional.centerStart,
      widthFactor: 1,
      child: Container(
        height: cell + 2,
        decoration: BoxDecoration(border: Border.all(color: c.bd)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            button(minusKey, ForgeIcons.minus, onMinus),
            divider,
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                value,
                key: valueKey,
                style: ForgeText.mono(ForgeSize.caption, color: c.fg1),
              ),
            ),
            divider,
            button(plusKey, ForgeIcons.plus, onPlus),
          ],
        ),
      ),
    );
  }
}

/// Grisé = opacité 0,45 et inerte (maquette).
Widget settingsGreyed(bool grey, Widget child) => grey
    ? Opacity(
        opacity: settingsGreyedOpacity,
        child: IgnorePointer(child: child),
      )
    : child;

/// Papier et Disposition de coupe, en tête du groupe Impression et du
/// premier niveau de l'étroit (Q4, même valeur aux deux endroits). D5 : le
/// menu Papier reste en tête.
List<Widget> settingsPaperAndLayout(
  BuildContext context,
  ForgeState state,
  SettingsActions actions, {
  required bool narrow,
}) {
  final s = AppStrings.of(context);
  final print = state.settings.print;
  return [
    SettingsLine(
      label: s.paperRowLabel,
      narrow: narrow,
      control: _PaperMenu(
        selected: print.paper,
        onChanged: actions.onPaper,
        width: narrow ? null : 220,
      ),
    ),
    // FT-137 (Q10) : la liste de choix d'ED1 remplace le segmenté de
    // FT-132 ; libellé au-dessus, aussi sur grand écran.
    SettingsLine(
      label: s.layoutRowLabel,
      narrow: true,
      control: LayoutList(
        print: print,
        format: CardFormatScope.of(context),
        gameName: GameScope.copyOf(context).name,
        rowHeight: actions.layoutEdit == null ? 48 : 40,
        onFixed: actions.onCutLayout,
        onCustom: actions.onLayout ?? (_) {},
        edit: actions.layoutEdit,
      ),
    ),
    // ED9 : sans édition, la note dit où créer une disposition.
    if (actions.layoutEdit == null)
      Text(
        s.layoutMobileNote,
        style: ForgeText.ui(
          ForgeSize.caption,
          color: ForgeColors.of(context).fg3,
        ),
      ),
  ];
}

/// FT-137 : nom de la disposition qui s'applique — la perso choisie, sinon
/// la fixe.
String activeLayoutName(AppStrings s, PrintSettings print) =>
    print.activeLayout?.name ?? s.cutLayoutLabel(print.cutLayout);

/// Ligne de réglage : grand écran, libellé 14 `fg3` à gauche et contrôle à
/// droite (32 de haut) ; [narrow], libellé au-dessus et contrôle pleine
/// largeur (6 d'écart).
class SettingsLine extends StatelessWidget {
  const SettingsLine({
    super.key,
    required this.label,
    required this.control,
    this.narrow = false,
  });

  final String label;
  final Widget control;
  final bool narrow;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final text = Text(
      label,
      overflow: TextOverflow.ellipsis,
      style: ForgeText.ui(ForgeSize.body, color: c.fg3),
    );
    if (narrow) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [text, control],
      );
    }
    // Le contrôle garde sa largeur naturelle et ne se réduit qu'au-delà de
    // la ligne moins 72 px de libellé (police de test très large).
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 32),
      child: LayoutBuilder(
        builder: (context, constraints) => Row(
          spacing: 12,
          children: [
            Expanded(child: text),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: (constraints.maxWidth - 72).clamp(0, double.infinity),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: control,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bloc rattaché (FT-132) : réglage qui dépend d'un autre, placé dessous et
/// décalé — marge 5, filet vertical 2 `fg3`, retrait 14, légende Martian
/// Mono 12 `fg3`, éléments espacés de 5.
class SettingsAttached extends StatelessWidget {
  const SettingsAttached({
    super.key,
    required this.legend,
    required this.children,
  });

  final String legend;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      margin: const EdgeInsets.only(left: 5),
      padding: const EdgeInsets.fromLTRB(14, 2, 0, 2),
      decoration: BoxDecoration(
        border: Border(left: BorderSide(color: c.fg3, width: 2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 5,
        children: [
          Text(legend, style: ForgeText.mono(ForgeSize.caption, color: c.fg3)),
          ...children,
        ],
      ),
    );
  }
}

/// Titre de groupe : `body` gras `fg1`, casse normale (FT-100).
class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: ForgeText.ui(
      ForgeSize.body,
      color: ForgeColors.of(context).fg1,
      weight: FontWeight.w700,
    ),
  );
}

/// Titre de bloc et valeur mono `caption` à droite (S3).
class _TitleRow extends StatelessWidget {
  const _TitleRow(this.title, this.value);

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      spacing: 12,
      children: [
        Expanded(child: _Title(title)),
        Text(value, style: ForgeText.mono(ForgeSize.caption, color: c.fg1)),
      ],
    );
  }
}

/// Libellé `body` `fg3` et valeur mono `caption` `fg1` au-dessus d'un
/// curseur (S4).
class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.display,
    required this.slider,
  });

  final String label;
  final String display;
  final Widget slider;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 4,
      children: [
        Row(
          spacing: 12,
          children: [
            Expanded(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: ForgeText.ui(ForgeSize.body, color: c.fg3),
              ),
            ),
            Text(
              display,
              style: ForgeText.mono(ForgeSize.caption, color: c.fg1),
            ),
          ],
        ),
        slider,
      ],
    );
  }
}

/// Bouton de planche et sa phrase sur la même ligne (S1, S3).
class _SheetRow extends StatelessWidget {
  const _SheetRow({required this.button, required this.text});

  final Widget button;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 12,
    children: [
      button,
      Expanded(child: _Note(text)),
    ],
  );
}

/// Champ `.fld` en lecture : chemin mono `caption`, fond `sf`, filet `bd`.
class _Field extends StatelessWidget {
  const _Field(this.path);

  final String? path;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      height: 32,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: c.sf,
        border: Border.all(color: c.bd),
      ),
      child: Text(
        path ?? AppStrings.of(context).noPathLabel,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: ForgeText.mono(
          ForgeSize.caption,
          color: path == null ? c.fg3 : c.fg1,
        ),
      ),
    );
  }
}

/// Paire de vignettes 63:88 `Avant` / `Après` de la carte d'exemple, ou un
/// emplacement vide de même taille (FT-060, maquette F1 / F2).
class _RenderPair extends StatelessWidget {
  const _RenderPair({
    required this.sample,
    required this.correction,
    required this.thumbnailImage,
  });

  static const double _w = 60;
  static const double _h = 84;
  static const double _gap = 8;
  static const double _labelH = 20;

  final RenderSampleState sample;
  final ColorCorrection correction;
  final ThumbnailImage? thumbnailImage;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    const width = 2 * _w + _gap;
    Widget empty(String text) => SizedBox(
      width: width,
      height: _h + _labelH,
      child: CustomPaint(
        foregroundPainter: _DashedBorder(color: c.bd, radius: ForgeRadius.none),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 6,
            children: [
              Icon(ForgeIcons.image, size: 18, color: c.fg4),
              Flexible(
                child: Text(
                  text,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 4,
                  style: ForgeText.ui(
                    ForgeSize.caption,
                    color: c.fg3,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return switch (sample) {
      RenderSampleNone() => empty(AppStrings.of(context).renderNoDeck),
      RenderSampleFailed() => empty(AppStrings.of(context).renderFailed),
      RenderSampleLoading() => const SkeletonBox(
        width: width,
        height: _h + _labelH,
        radius: ForgeRadius.none,
      ),
      RenderSampleReady(:final sample) => switch (sample.thumbnailUrl) {
        null => empty(AppStrings.of(context).renderFailed),
        final url => Row(
          spacing: _gap,
          children: [
            _tile(context, _provider(url), AppStrings.of(context).renderBefore),
            _tile(
              context,
              CorrectedImage(_provider(url), correction),
              AppStrings.of(context).renderAfter,
            ),
          ],
        ),
      },
    };
  }

  ImageProvider _provider(Uri url) =>
      thumbnailImage?.call(url) ?? cardThumbnail(url);

  Widget _tile(BuildContext context, ImageProvider image, String label) {
    final c = ForgeColors.of(context);
    return Column(
      spacing: 4,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(ForgeRadius.card),
          child: SizedBox(
            width: _w,
            height: _h,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(color: c.sf2),
                Image(
                  image: image,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
        Text(label, style: ForgeText.ui(ForgeSize.caption, color: c.fg3)),
      ],
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: ForgeText.ui(
      ForgeSize.caption,
      color: ForgeColors.of(context).fg3,
      height: 1.5,
    ),
  );
}

class _SmallX extends StatelessWidget {
  const _SmallX({super.key, required this.size, required this.onTap});

  final double size;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: c.sf,
          border: Border.all(color: c.bd),
        ),
        child: Icon(ForgeIcons.x, size: 11, color: c.fg3),
      ),
    );
  }
}

/// Cinq cases de 72 (`spacing` 14, FT-100 S1) : Aucune · Classique ·
/// Classique uni · Proxy · Personnalisée(…) — vignette 48 × 67 au rayon de
/// carte, filet 2 `fg1` à 2 px autour du dos choisi, libellé dessous.
class _BackRow extends StatelessWidget {
  const _BackRow({
    required this.print,
    required this.thumbnailImage,
    required this.onNone,
    required this.onPreset,
    required this.onCustom,
    required this.onClear,
  });

  final PrintSettings print;

  /// EN-005 : le dos perso passe par les vignettes de la page (fichier sur
  /// desktop, fichiers virtuels sur le web).
  final ThumbnailImage thumbnailImage;
  final VoidCallback onNone;
  final ValueChanged<BackPreset> onPreset;
  final VoidCallback onCustom;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final path = print.backImagePath;
    final preset = print.backPreset;
    final custom = path != null && preset == null;
    final none = path == null;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 14,
      children: [
        _BackCell(
          key: ForgeKeys.backNone,
          label: AppStrings.of(context).backNoneLabel,
          selected: none,
          onTap: onNone,
          child: ColoredBox(
            color: c.sf2,
            child: Center(
              child: Icon(ForgeIcons.slash, size: 18, color: c.fg4),
            ),
          ),
        ),
        // EN-007 : un dos sans asset pour ce jeu n'est pas proposé.
        for (final p in BackPreset.values)
          if (p.availableFor(GameScope.gameOf(context)))
            _BackCell(
              key: ForgeKeys.backPreset(p),
              label: AppStrings.of(context).backPresetLabel(p),
              selected: preset == p,
              onTap: () => onPreset(p),
              // FT-114 : « Officiel » montre le dos du jeu courant.
              child: Image.asset(
                p.assetFor(GameScope.gameOf(context))!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => ColoredBox(color: c.sf2),
              ),
            ),
        if (custom)
          _BackCell(
            key: ForgeKeys.backImageButton,
            label: AppStrings.of(context).backCustomLabel,
            selected: true,
            onTap: onCustom,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(color: c.sf2),
                Image(
                  image: thumbnailImage(Uri.file(path)),
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Center(
                    child: Icon(ForgeIcons.image, size: 18, color: c.fg4),
                  ),
                ),
                Positioned(
                  top: 2,
                  right: 2,
                  child: _SmallX(size: 16, onTap: onClear),
                ),
              ],
            ),
          )
        else
          _BackCell(
            key: ForgeKeys.backImageButton,
            label: AppStrings.of(context).backCustomPickLabel,
            selected: false,
            ring: false,
            onTap: onCustom,
            child: CustomPaint(
              foregroundPainter: _DashedBorder(
                color: c.fg3,
                radius: ForgeRadius.card,
              ),
              child: Center(
                child: Icon(ForgeIcons.plus, size: 18, color: c.fg3),
              ),
            ),
          ),
      ],
    );
  }
}

class _BackCell extends StatelessWidget {
  const _BackCell({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    required this.child,
    this.ring = true,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  /// Filet `bd` au repos (la case « Personnalisée… » n'en a pas).
  final bool ring;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 72,
          child: Column(
            spacing: 6,
            children: [
              // Filet 2 `fg1` du choisi, à 2 px de la vignette
              // (outline-offset) : la mise en page ne bouge pas.
              Container(
                padding: const EdgeInsets.all(4),
                foregroundDecoration: selected
                    ? BoxDecoration(
                        border: Border.all(color: c.fg1, width: 2),
                        borderRadius: BorderRadius.circular(ForgeRadius.card),
                      )
                    : null,
                child: Container(
                  width: 48,
                  height: 67,
                  foregroundDecoration: ring && !selected
                      ? BoxDecoration(
                          border: Border.all(color: c.bd),
                          borderRadius: BorderRadius.circular(ForgeRadius.card),
                        )
                      : null,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(ForgeRadius.card),
                    child: child,
                  ),
                ),
              ),
              // « Personnalisée… » dépasse 72 : le libellé déborde de 14 de
              // chaque côté plutôt que se couper (voisins courts).
              SizedBox(
                width: 72,
                height: 30,
                child: OverflowBox(
                  minWidth: 100,
                  maxWidth: 100,
                  alignment: Alignment.topCenter,
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: ForgeText.ui(
                      ForgeSize.caption,
                      color: selected ? c.fg1 : c.fg3,
                      weight: selected ? FontWeight.w700 : FontWeight.w400,
                      height: 1.25,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Cadre pointillé `bd` de la case « Personnalisée… ».
class _DashedBorder extends CustomPainter {
  const _DashedBorder({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(.5, .5, size.width - 1, size.height - 1),
          Radius.circular(radius),
        ),
      );
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, d + 4), paint);
        d += 7;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorder old) =>
      old.color != color || old.radius != radius;
}

/// Menu « Langue préférée » (FT-079, maquette Ab) : nom, code mono à droite,
/// « par défaut » sous l'anglais.
class _LanguageMenu extends StatelessWidget {
  const _LanguageMenu({
    required this.selected,
    required this.onChanged,
    this.width = 200,
  });

  final CardLanguage selected;
  final ValueChanged<CardLanguage> onChanged;

  /// `null` : pleine largeur (étroit, FT-132).
  final double? width;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return PopupMenuButton<CardLanguage>(
      key: ForgeKeys.languageMenu,
      tooltip: '',
      position: PopupMenuPosition.under,
      onSelected: onChanged,
      itemBuilder: (_) => [
        // Les langues du jeu courant seulement.
        for (final l in GameScope.languagesOf(context))
          PopupMenuItem(
            key: ForgeKeys.languageOption(l),
            value: l,
            height: 32,
            child: Row(
              spacing: 12,
              children: [
                Expanded(
                  child: Text(
                    l == CardLanguage.en
                        ? '${AppStrings.of(context).cardLanguageLabel(l)} · ${AppStrings.of(context).preferredLanguageDefault}'
                        : AppStrings.of(context).cardLanguageLabel(l),
                    style: ForgeText.ui(ForgeSize.body, color: c.fg1),
                  ),
                ),
                Text(
                  l.tag,
                  style: ForgeText.mono(ForgeSize.caption, color: c.fg3),
                ),
              ],
            ),
          ),
      ],
      // FT-100 (S1) : champ de 200, nom de la langue et chevron.
      child: Container(
        height: 32,
        width: width,
        padding: const EdgeInsets.only(left: 12, right: 10),
        decoration: BoxDecoration(
          color: c.sf,
          border: Border.all(color: c.bd),
        ),
        child: Row(
          spacing: 8,
          children: [
            Expanded(
              child: Text(
                AppStrings.of(context).cardLanguageLabel(
                  shownLanguage(GameScope.languagesOf(context), selected),
                ),
                overflow: TextOverflow.ellipsis,
                style: ForgeText.ui(ForgeSize.body, color: c.fg1),
              ),
            ),
            Icon(ForgeIcons.chevDown, size: 16, color: c.fg3),
          ],
        ),
      ),
    );
  }
}

/// Menu Papier (D5), libellé « A4 · 210 × 297 mm » (FT-132).
class _PaperMenu extends StatelessWidget {
  const _PaperMenu({
    required this.selected,
    required this.onChanged,
    this.width = 220,
  });

  final PaperSize selected;
  final ValueChanged<PaperSize> onChanged;

  /// 220 sur grand écran (RB1) ; `null` : pleine largeur (étroit).
  final double? width;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return PopupMenuButton<PaperSize>(
      key: ForgeKeys.paperMenu,
      tooltip: '',
      position: PopupMenuPosition.under,
      onSelected: onChanged,
      itemBuilder: (_) => [
        for (final p in PaperSize.values)
          PopupMenuItem(
            value: p,
            height: 32,
            child: Text(
              AppStrings.of(context).paperLabel(p),
              style: ForgeText.ui(ForgeSize.body, color: c.fg1),
            ),
          ),
      ],
      child: Container(
        height: 32,
        width: width,
        padding: const EdgeInsets.only(left: 12, right: 10),
        decoration: BoxDecoration(
          color: c.sf,
          border: Border.all(color: c.bd),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          spacing: 10,
          children: [
            Flexible(
              child: Text(
                AppStrings.of(context).paperLabel(selected),
                overflow: TextOverflow.ellipsis,
                style: ForgeText.ui(ForgeSize.body, color: c.fg1),
              ),
            ),
            Icon(ForgeIcons.chevDown, size: 16, color: c.fg3),
          ],
        ),
      ),
    );
  }
}
