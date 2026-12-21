import 'package:flutter/material.dart';

import '../../domain/models/card_language.dart';
import '../../domain/models/display_language.dart';

import '../../../../app/app_info.dart';
import '../../../../l10n/app_strings.dart';
import '../../domain/color_correction.dart';
import '../../domain/models/forge_settings.dart';
import '../../domain/models/print_settings.dart';
import '../../domain/models/engine_status.dart';
import '../cubit/forge_state.dart';
import '../forge_keys.dart';
import '../formats.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_radius.dart';
import '../theme/forge_shadow.dart';
import '../theme/forge_text.dart';
import 'card_tile.dart';
import 'corrected_image.dart';
import 'forge_buttons.dart';
import 'forge_checkbox.dart';
import 'forge_segmented.dart';
import 'forge_slider.dart';
import 'skeleton.dart';
import 'game_scope.dart';
import 'card_format_scope.dart';

/// Panneau droit 480 px (FT-032, recomposé FT-100 sur la maquette page 5,
/// S1 à S5) : trois onglets — **Deck** (Impression, Dos de carte, Langue des
/// cartes, planche de calibrage), **Rendu** (illustration, couleur, planche
/// couleur) et **Installation** (dossier, moteur, cache, À propos) ; grisé
/// à 0,45.
class SettingsPanel extends StatefulWidget {
  const SettingsPanel({
    super.key,
    required this.state,
    required this.onClose,
    required this.onClearCache,
    required this.onChooseOutputDir,
    required this.onPaper,
    this.onPreferredLanguage,
    this.onDisplayLanguage,
    required this.onBleed,
    required this.onDuplex,
    required this.onCutMarks,
    required this.onCutLayout,
    required this.onCardMarks,
    required this.onCalibrate,
    required this.onChooseBackImage,
    required this.onChooseBackPreset,
    required this.onClearBackImage,
    required this.onShowLicenses,
    required this.onSkipUpscale,
    required this.onRenderTab,
    required this.onColorPreset,
    required this.onCustomMidtones,
    required this.onCustomVibrance,
    required this.onIllustrationUpscale,
    required this.onColorSheet,
    this.thumbnailImage,
    this.isWeb = false,
  });

  /// FT-106 (W7) : Deck sans calibrage, Rendu sans upscale de
  /// l'illustration, « Ce navigateur » à la place d'Installation.
  final bool isWeb;

  final ForgeState state;
  final VoidCallback onClose;
  final VoidCallback onClearCache;
  final VoidCallback onChooseOutputDir;
  final ValueChanged<PaperSize> onPaper;

  /// FT-079 : « Langue des cartes › Langue préférée ».
  final ValueChanged<CardLanguage>? onPreferredLanguage;

  /// FT-130 : « Langue de l’app », en tête de l'onglet Installation (Ce
  /// navigateur sur le web) ; `null` : pas de ligne.
  final ValueChanged<DisplayLanguage>? onDisplayLanguage;
  final ValueChanged<Bleed> onBleed;
  final ValueChanged<Duplex> onDuplex;
  final ValueChanged<CutMarks> onCutMarks;
  final ValueChanged<CutLayout> onCutLayout;
  final ValueChanged<CardMarks> onCardMarks;

  /// FT-057 : écrit puis ouvre la planche de calibrage.
  final VoidCallback onCalibrate;
  final VoidCallback onChooseBackImage;
  final ValueChanged<BackPreset> onChooseBackPreset;
  final VoidCallback onClearBackImage;
  final VoidCallback onShowLicenses;
  final ValueChanged<bool> onSkipUpscale;

  /// FT-060 : ouverture de l'onglet Rendu (charge la carte d'exemple).
  final VoidCallback onRenderTab;
  final ValueChanged<ColorPreset> onColorPreset;
  final ValueChanged<int> onCustomMidtones;
  final ValueChanged<int> onCustomVibrance;

  /// FT-063 : curseur « Upscale de l'illustration ».
  final ValueChanged<int> onIllustrationUpscale;
  final VoidCallback onColorSheet;

  /// Vignettes Avant / Après ; `null` : réseau (défaut de l'app).
  final ThumbnailImage? thumbnailImage;

  static const double width = 480;
  static const double greyedOpacity = .45;

  @override
  State<SettingsPanel> createState() => _SettingsPanelState();
}

class _SettingsPanelState extends State<SettingsPanel> {
  SettingsTab _tab = SettingsTab.deck;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      width: SettingsPanel.width,
      decoration: BoxDecoration(
        color: c.sf,
        border: Border(left: BorderSide(color: c.bd)),
        // FT-091 : panneau flottant, l'unique ombre Forge.
        boxShadow: ForgeShadow.ofColors(ForgeColors.of(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header(c),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.bd)),
            ),
            child: ForgeSegmented<SettingsTab>(
              values: SettingsTab.values,
              selected: _tab,
              label: (t) => widget.isWeb && t == SettingsTab.installation
                  ? AppStrings.of(context).webBrowserTabLabel
                  : AppStrings.of(context).settingsTabLabel(t),
              expand: true,
              equal: true,
              // FT-060 : point sur Rendu dès qu'une valeur diffère du défaut
              // (FT-063 : l'illustration aussi).
              marked:
                  widget.state.settings.print.colorPreset ==
                          ColorPreset.neutral &&
                      widget.state.settings.illustrationUpscale == 100
                  ? null
                  : SettingsTab.render,
              markKey: ForgeKeys.settingsTabDot,
              onChanged: (t) {
                setState(() => _tab = t);
                if (t == SettingsTab.render) widget.onRenderTab();
              },
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 10,
                children: switch (_tab) {
                  SettingsTab.deck => _deck(context),
                  SettingsTab.render => _render(context),
                  SettingsTab.installation =>
                    widget.isWeb ? _browser(context) : _installation(context),
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  // FT-100 (S1) : hauteur 56, titre `title` gras, croix 32 `fg1`.
  Widget _header(ForgeColors c) => Container(
    height: 56,
    padding: const EdgeInsets.only(left: 24, right: 10),
    decoration: BoxDecoration(
      border: Border(bottom: BorderSide(color: c.bd)),
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(
            AppStrings.of(context).settingsTitle,
            style: ForgeText.ui(
              ForgeSize.title,
              color: c.fg1,
              weight: FontWeight.w700,
            ),
          ),
        ),
        SizedBox.square(
          dimension: 32,
          child: IconButton(
            key: ForgeKeys.settingsClose,
            padding: EdgeInsets.zero,
            style: IconButton.styleFrom(shape: const RoundedRectangleBorder()),
            icon: Icon(ForgeIcons.x, size: 18, color: c.fg1),
            onPressed: widget.onClose,
          ),
        ),
      ],
    ),
  );

  // --- Onglet Deck (S1, S2) --------------------------------------------------

  List<Widget> _deck(BuildContext context) {
    final c = ForgeColors.of(context);
    final s = widget.state;
    final print = s.settings.print;
    final duplexOff = print.duplex == Duplex.off;
    final custom = print.backImagePath != null && print.backPreset == null;
    // FT-081 : en Silhouette, la machine découpe aux cotes SCM — fond perdu et
    // traits ne s'appliquent pas ; leurs valeurs restent pour les autres.
    final silhouette = print.cutLayout == CutLayout.silhouette;
    final note = AppStrings.of(context)
        .settingsPrintNote(print, format: CardFormatScope.of(context));
    return [
      _Title(AppStrings.of(context).printGroupTitle),
      // Décision de Matéo : le menu Papier reste, en tête du groupe.
      _Row(
        AppStrings.of(context).paperRowLabel,
        _PaperMenu(selected: print.paper, onChanged: widget.onPaper),
      ),
      _Row(
        AppStrings.of(context).cutLayoutRowLabel,
        ForgeSegmented<CutLayout>(
          values: CutLayout.values,
          selected: print.cutLayout,
          label: AppStrings.of(context).cutLayoutLabel,
          tooltip: AppStrings.of(context).cutLayoutTooltip,
          onChanged: widget.onCutLayout,
        ),
      ),
      _greyed(
        silhouette,
        _Row(
          AppStrings.of(context).bleedRowLabel,
          ForgeSegmented<Bleed>(
            values: Bleed.values,
            selected: print.bleed,
            label: AppStrings.of(context).bleedLabel,
            onChanged: widget.onBleed,
            horizontalPadding: 12,
          ),
        ),
      ),
      // La ligne de grille, collée à Fond perdu, alignée à droite.
      Transform.translate(
        offset: const Offset(0, -3),
        child: Text(
          AppStrings.of(context)
              .gridSlug(print, format: CardFormatScope.of(context)),
          textAlign: TextAlign.right,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: ForgeText.mono(ForgeSize.caption, color: c.fg3),
        ),
      ),
      _Row(
        AppStrings.of(context).duplexRowLabel,
        ForgeSegmented<Duplex>(
          values: Duplex.values,
          selected: print.duplex,
          label: AppStrings.of(context).duplexLabel,
          onChanged: widget.onDuplex,
        ),
      ),
      _greyed(
        silhouette,
        _Row(
          AppStrings.of(context).cutMarksRowLabel,
          ForgeSegmented<CutMarks>(
            values: CutMarks.values,
            selected: print.cutMarks,
            label: AppStrings.of(context).cutMarksLabel,
            onChanged: widget.onCutMarks,
            horizontalPadding: 12,
          ),
        ),
      ),
      // FT-059 : sans traits de coupe, la forme n'a plus d'objet.
      _greyed(
        silhouette || print.cutMarks == CutMarks.none,
        _Row(
          AppStrings.of(context).cardMarksRowLabel,
          ForgeSegmented<CardMarks>(
            values: CardMarks.values,
            selected: print.cardMarks,
            label: AppStrings.of(context).cardMarksLabel,
            onChanged: widget.onCardMarks,
          ),
        ),
      ),
      if (note != null) _Note(note),
      if (silhouette) _Note(AppStrings.of(context).silhouetteTemplatesNote),
      _Divider(),
      _greyed(
        duplexOff,
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: [
            _Title(AppStrings.of(context).backRowTitle),
            _BackRow(
              print: print,
              thumbnailImage: widget.thumbnailImage ?? cardThumbnail,
              onNone: widget.onClearBackImage,
              onPreset: widget.onChooseBackPreset,
              onCustom: widget.onChooseBackImage,
              onClear: widget.onClearBackImage,
            ),
            if (custom)
              Row(
                spacing: 8,
                children: [
                  Flexible(
                    child: Text(
                      fileNameOf(print.backImagePath!),
                      overflow: TextOverflow.ellipsis,
                      style: ForgeText.mono(ForgeSize.caption, color: c.fg1),
                    ),
                  ),
                  _SmallX(
                    key: ForgeKeys.backImageClear,
                    size: 18,
                    onTap: widget.onClearBackImage,
                  ),
                ],
              ),
          ],
        ),
      ),
      // FT-079 : la langue des cartes, une ligne (S1).
      if (widget.onPreferredLanguage case final onLanguage?) ...[
        _Divider(),
        Row(
          spacing: 12,
          children: [
            Expanded(
              child: Text(
                AppStrings.of(context).languageGroupTitle,
                overflow: TextOverflow.ellipsis,
                style: ForgeText.ui(
                  ForgeSize.body,
                  color: c.fg1,
                  weight: FontWeight.w700,
                ),
              ),
            ),
            _LanguageMenu(
              selected: s.settings.preferredLanguage,
              onChanged: onLanguage,
            ),
          ],
        ),
      ],
      // FT-106 : sur le web, le calibrage passe dans « Ce navigateur ».
      if (!widget.isWeb) ...[_Divider(), _calibration()],
    ];
  }

  // FT-057 : feuille d'essai pour caler la machine avant le tirage.
  Widget _calibration() => _SheetRow(
    button: ForgeSecondaryButton.flat(
      key: ForgeKeys.calibrationButton,
      label: AppStrings.of(context).calibrationButtonLabel,
      onPressed: widget.onCalibrate,
    ),
    text: AppStrings.of(context)
        .calibrationInlineNote(widget.state.calibration),
  );

  // --- Onglet Rendu (S3, S4) -------------------------------------------------

  List<Widget> _render(BuildContext context) {
    final c = ForgeColors.of(context);
    final s = widget.state;
    final print = s.settings.print;
    final preset = print.colorPreset;
    final custom = preset == ColorPreset.custom;
    final hasDeck = s.hasDecklist;
    final illustration = s.settings.illustrationUpscale;
    final upscaleOff = s.settings.skipUpscale || s.engine is! EngineReady;
    final fullCount = [...?s.preview?.cards]
        .where((c) => c.unknownFrame)
        .length;
    return [
      // FT-063 : texte toujours upscalé, illustration dosée. FT-106 : pas
      // d'upscale sur le web.
      if (!widget.isWeb) ...[
        _greyed(
          upscaleOff,
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              _TitleRow(
                AppStrings.of(context).illustrationGroupTitle,
                AppStrings.of(context).percentText('$illustration'),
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
                    onChanged: widget.onIllustrationUpscale,
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        AppStrings.of(context).illustrationMinLabel,
                        style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
                      ),
                      Text(
                        AppStrings.of(context).illustrationMaxLabel,
                        style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
                      ),
                    ],
                  ),
                ],
              ),
              _Note(
                upscaleOff
                    ? AppStrings.of(context).illustrationOffNote
                    : AppStrings.of(context).illustrationNote,
              ),
              if (!upscaleOff && illustration < 100 && fullCount > 0)
                _Note(AppStrings.of(context).fullUpscaleCount(fullCount)),
            ],
          ),
        ),
        _Divider(),
      ],
      // FT-100 : le résumé reste affiché en Personnalisé (S4).
      _TitleRow(
        AppStrings.of(context).colorGroupTitle,
        AppStrings.of(context).colorSummary(print.colorCorrection),
        valueColor: c.fg3,
      ),
      ForgeSegmented<ColorPreset>(
        values: ColorPreset.values,
        selected: preset,
        label: AppStrings.of(context).colorPresetLabel,
        onChanged: widget.onColorPreset,
        // Le segment choisi garde sa largeur (coche + « Personnalisé »).
        expand: true,
      ),
      if (custom) ...[
        _SliderRow(
          label: AppStrings.of(context).colorMidtonesLabel,
          display: signedValue(print.customMidtones),
          slider: ForgeSlider(
            key: ForgeKeys.colorMidtones,
            value: print.customMidtones,
            max: ColorCorrection.maxMidtones,
            step: ColorCorrection.step,
            onChanged: widget.onCustomMidtones,
          ),
        ),
        _SliderRow(
          label: AppStrings.of(context).colorVibranceLabel,
          display: AppStrings.of(context)
              .percentText(signedValue(print.customVibrance)),
          slider: ForgeSlider(
            key: ForgeKeys.colorVibrance,
            value: print.customVibrance,
            max: ColorCorrection.maxVibrance,
            step: ColorCorrection.step,
            onChanged: widget.onCustomVibrance,
          ),
        ),
      ] else
        _Note(AppStrings.of(context).colorNote(preset)),
      // Décision de Matéo : la paire Avant / Après reste.
      Align(
        alignment: Alignment.centerLeft,
        child: _RenderPair(
          sample: s.renderSample,
          correction: print.colorCorrection,
          thumbnailImage: widget.thumbnailImage,
        ),
      ),
      _Divider(),
      // FT-060 : même geste que la planche de calibrage (FT-057).
      _SheetRow(
        button: ForgeSecondaryButton.flat(
          key: ForgeKeys.colorSheetButton,
          label: AppStrings.of(context).colorSheetButtonLabel,
          onPressed: !hasDeck ? null : widget.onColorSheet,
        ),
        text: AppStrings.of(context)
            .colorSheetNote(s.colorSheet, hasDeck: hasDeck),
      ),
    ];
  }

  // --- Langue de l'app (FT-130, AC-3) ---------------------------------------

  /// Ligne libellé + sélecteur, comme « Recto-verso » ; l'option cochée est
  /// la langue affichée ; chaque langue se nomme dans sa langue.
  Widget _languageRow(
    BuildContext context,
    ValueChanged<DisplayLanguage> onLanguage,
  ) {
    final strings = AppStrings.of(context);
    return KeyedSubtree(
      key: ForgeKeys.displayLanguageRow,
      child: _Row(
        strings.appLanguageLabel,
        ForgeSegmented<DisplayLanguage>(
          values: DisplayLanguage.values,
          selected: strings.language,
          label: (l) => l.nativeName,
          onChanged: onLanguage,
        ),
      ),
    );
  }

  // --- Onglet Ce navigateur (FT-106, W7) -------------------------------------

  List<Widget> _browser(BuildContext context) {
    final c = ForgeColors.of(context);
    final cache = widget.state.cache;
    return [
      if (widget.onDisplayLanguage case final onLanguage?) ...[
        _languageRow(context, onLanguage),
        _Divider(),
      ],
      _Title(AppStrings.of(context).webImagesTitle),
      Row(
        spacing: 10,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  AppStrings.of(context).webImagesKept,
                  style: ForgeText.ui(ForgeSize.body, color: c.fg1),
                ),
                Text(
                  cache == null
                      ? '—'
                      : AppStrings.of(context)
                            .webCacheLine(cache.imageCount, cache.bytes),
                  overflow: TextOverflow.ellipsis,
                  style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
                ),
              ],
            ),
          ),
          ForgeSecondaryButton.flat(
            label: AppStrings.of(context).clearCacheLabel,
            onPressed: widget.onClearCache,
          ),
        ],
      ),
      _Divider(),
      _Title(AppStrings.of(context).webSettingsKeptTitle),
      Text(
        AppStrings.of(context).webSettingsKeptFor(GameScope.copyOf(context)),
        style: ForgeText.ui(ForgeSize.body, color: c.fg3),
      ),
      _Divider(),
      _Title(AppStrings.of(context).webOnWebTitle),
      Text(
        AppStrings.of(context).webOnWebNote,
        style: ForgeText.ui(ForgeSize.body, color: c.fg3),
      ),
      _Divider(),
      _calibration(),
      _Divider(),
      // FT-036 : attributions légales et licences (règle 2).
      _Title(AppStrings.of(context).aboutTitle),
      Text(
        '$appName $appVersion (build $appBuild)',
        style: ForgeText.mono(ForgeSize.caption, color: c.fg1),
      ),
      _Note(appCopyright),
      Align(
        alignment: Alignment.centerLeft,
        child: ForgeSecondaryButton.flat(
          label: AppStrings.of(context).licensesLabel,
          onPressed: widget.onShowLicenses,
        ),
      ),
    ];
  }

  // --- Onglet Installation (S5) ---------------------------------------------

  List<Widget> _installation(BuildContext context) {
    final c = ForgeColors.of(context);
    final s = widget.state;
    final cache = s.cache;
    // FT-033 : moteur intégré, seule source ; plus de détection d'Upscayl.
    final engineReady = s.engine is EngineReady;
    final model = s.settings.model;
    return [
      if (widget.onDisplayLanguage case final onLanguage?) ...[
        _languageRow(context, onLanguage),
        _Divider(),
      ],
      _Title(AppStrings.of(context).outputDirTitle),
      Row(
        spacing: 10,
        children: [
          Expanded(child: _Field(s.settings.outputDir)),
          ForgeSecondaryButton.flat(
            label: AppStrings.of(context).editPathLabel,
            icon: ForgeIcons.folder,
            onPressed: widget.onChooseOutputDir,
          ),
        ],
      ),
      _Divider(),
      _Title(AppStrings.of(context).engineTitle),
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
              engineReady
                  ? AppStrings.of(context).bundledEnginePath
                  : AppStrings.of(context).engineUnavailableLabel,
              overflow: TextOverflow.ellipsis,
              style: ForgeText.ui(
                ForgeSize.body,
                color: engineReady ? c.fg1 : c.er,
              ),
            ),
          ),
        ],
      ),
      if (engineReady && model != null)
        Text(model, style: ForgeText.mono(ForgeSize.caption, color: c.fg3)),
      // FT-043 : réglage persistant, indépendant du statut du moteur.
      SettingsCheckboxRow(
        key: ForgeKeys.settingsSkipUpscale,
        checked: s.settings.skipUpscale,
        label: AppStrings.of(context).skipUpscaleLabel,
        onChanged: widget.onSkipUpscale,
      ),
      _Divider(),
      _Title(AppStrings.of(context).cacheImagesTitle),
      Row(
        spacing: 10,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  cache?.path ?? AppStrings.of(context).noPathLabel,
                  overflow: TextOverflow.ellipsis,
                  style: ForgeText.mono(
                    ForgeSize.caption,
                    color: cache == null ? c.fg3 : c.fg1,
                  ),
                ),
                Text(
                  cache == null
                      ? '—'
                      : '${AppStrings.of(context).formatBytes(cache.bytes)} · ${cache.imageCount} images',
                  overflow: TextOverflow.ellipsis,
                  style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
                ),
              ],
            ),
          ),
          ForgeSecondaryButton.flat(
            label: AppStrings.of(context).clearCacheLabel,
            onPressed: widget.onClearCache,
          ),
        ],
      ),
      _Divider(),
      // FT-036 : identité de l'app + attributions légales des composants
      // embarqués (AGPL upscayl-bin, BSD modèles) et accès aux licences.
      _Title(AppStrings.of(context).aboutTitle),
      Text(
        '$appName $appVersion (build $appBuild)',
        style: ForgeText.mono(ForgeSize.caption, color: c.fg1),
      ),
      _Note(appCopyright),
      _Note(AppStrings.of(context).engineCreditLine),
      Text(
        AppStrings.of(context).engineSourceLine(engineSourceUrl),
        overflow: TextOverflow.ellipsis,
        style: ForgeText.mono(ForgeSize.caption, color: c.fg3),
      ),
      Align(
        alignment: Alignment.centerLeft,
        child: ForgeSecondaryButton.flat(
          label: AppStrings.of(context).licensesLabel,
          onPressed: widget.onShowLicenses,
        ),
      ),
    ];
  }

  /// Grisé = opacité 0,45 et inerte (maquette).
  Widget _greyed(bool grey, Widget child) => grey
      ? Opacity(
          opacity: SettingsPanel.greyedOpacity,
          child: IgnorePointer(child: child),
        )
      : child;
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

/// Titre de groupe et valeur mono `caption` à droite (S3, S4).
class _TitleRow extends StatelessWidget {
  const _TitleRow(this.title, this.value, {this.valueColor});

  final String title;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      spacing: 12,
      children: [
        Expanded(child: _Title(title)),
        Text(
          value,
          style: ForgeText.mono(ForgeSize.caption, color: valueColor ?? c.fg1),
        ),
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

/// Filet `bd` de 1, 2 de marge (S1).
class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Container(height: 1, color: ForgeColors.of(context).bd),
  );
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

/// Ligne « libellé à gauche, contrôle à droite ». Le contrôle garde sa largeur
/// naturelle et ne se réduit qu'au-delà de la ligne moins 60 px de libellé
/// (police de test très large) ; le libellé prend le reste.
class _Row extends StatelessWidget {
  const _Row(this.label, this.control);

  final String label;
  final Widget control;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return LayoutBuilder(
      builder: (context, constraints) => Row(
        spacing: 12,
        children: [
          Expanded(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: ForgeText.ui(ForgeSize.body, color: c.fg3),
            ),
          ),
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
    );
  }
}

/// Croix carrée `sf` / `bd`, sans arrondi.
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

/// Menu Papier : même gabarit que le menu Modèle, largeur 130 (maquette).
/// Menu « Langue préférée » (FT-079, maquette Ab) : nom, code mono à droite,
/// « par défaut » sous l'anglais.
class _LanguageMenu extends StatelessWidget {
  const _LanguageMenu({required this.selected, required this.onChanged});

  final CardLanguage selected;
  final ValueChanged<CardLanguage> onChanged;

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
        width: 200,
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

class _PaperMenu extends StatelessWidget {
  const _PaperMenu({required this.selected, required this.onChanged});

  final PaperSize selected;
  final ValueChanged<PaperSize> onChanged;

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
              p.label,
              style: ForgeText.ui(ForgeSize.body, color: c.fg1),
            ),
          ),
      ],
      child: Container(
        height: 32,
        width: 130,
        padding: const EdgeInsets.only(left: 12, right: 10),
        decoration: BoxDecoration(
          color: c.sf,
          border: Border.all(color: c.bd),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          spacing: 10,
          children: [
            Text(
              selected.label,
              style: ForgeText.ui(ForgeSize.body, color: c.fg1),
            ),
            Icon(ForgeIcons.chevDown, size: 16, color: c.fg3),
          ],
        ),
      ),
    );
  }
}
