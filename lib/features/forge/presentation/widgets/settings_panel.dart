import 'package:flutter/material.dart';

import '../../../../l10n/app_strings.dart';
import '../../domain/color_correction.dart';
import '../../domain/models/card_language.dart';
import '../../domain/models/display_language.dart';
import '../../domain/models/print_settings.dart';
import '../cubit/forge_state.dart';
import '../forge_keys.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_shadow.dart';
import '../theme/forge_text.dart';
import 'card_tile.dart';
import 'layouts/layout_list.dart';
import 'settings_groups.dart';

/// Tiroir Réglages du grand écran, desktop et web large (FT-132,
/// organisation B, maquette `refs/reglages-refonte` RB1 à RB7, RB11 à RB13,
/// RB15) : en-tête de 56, liste des groupes à gauche (232), détail du groupe
/// courant à droite ; ouvert sur Impression. Remplace les trois onglets de
/// FT-100 et l'onglet Ce navigateur de FT-106.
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
    required this.onColorGroup,
    required this.onColorPreset,
    required this.onCustomMidtones,
    required this.onCustomVibrance,
    required this.onIllustrationUpscale,
    required this.onColorSheet,
    this.onCardMarkPlacement,
    this.onCardMarkLength,
    this.onCardMarkWidth,
    this.onCardMarkColor,
    this.onTwoSided,
    this.onLayout,
    this.layoutEdit,
    this.thumbnailImage,
    this.isWeb = false,
  });

  /// Web large : « Ce navigateur », pas d'upscale (FT-106, E5).
  final bool isWeb;

  final ForgeState state;
  final VoidCallback onClose;
  final VoidCallback onClearCache;
  final VoidCallback onChooseOutputDir;
  final ValueChanged<PaperSize> onPaper;

  /// FT-079 : « Langue des cartes ».
  final ValueChanged<CardLanguage>? onPreferredLanguage;

  /// FT-130 : « Langue de l’app » ; `null` : groupe vide.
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

  /// FT-132 : ouverture du groupe Couleur (charge la carte d'exemple de la
  /// paire Avant / Après, rôle de l'ancien onglet Rendu).
  final VoidCallback onColorGroup;
  final ValueChanged<ColorPreset> onColorPreset;
  final ValueChanged<int> onCustomMidtones;
  final ValueChanged<int> onCustomVibrance;

  /// FT-063 : curseur « Upscale de l'illustration ».
  final ValueChanged<int> onIllustrationUpscale;
  final VoidCallback onColorSheet;

  /// FT-132 R3 : détail des traits aux cartes.
  final ValueChanged<CardMarkPlacement>? onCardMarkPlacement;
  final ValueChanged<double>? onCardMarkLength;
  final ValueChanged<double>? onCardMarkWidth;
  final ValueChanged<CardMarkColor>? onCardMarkColor;

  /// FT-132 R4 : cartes à deux côtés.
  final ValueChanged<TwoSidedPrint>? onTwoSided;

  /// FT-137 : choisir une perso, et les gestes d'édition de la liste.
  final ValueChanged<String>? onLayout;
  final LayoutEditActions? layoutEdit;

  /// Vignettes Avant / Après et dos perso ; `null` : réseau.
  final ThumbnailImage? thumbnailImage;

  static const double width = 720;
  static const double listWidth = 232;
  static const double greyedOpacity = settingsGreyedOpacity;

  @override
  State<SettingsPanel> createState() => _SettingsPanelState();
}

class _SettingsPanelState extends State<SettingsPanel> {
  SettingsGroup _group = SettingsGroup.print;

  SettingsHost get _host => SettingsHost(isWeb: widget.isWeb);

  SettingsActions get _actions => SettingsActions(
    onPaper: widget.onPaper,
    onBleed: widget.onBleed,
    onDuplex: widget.onDuplex,
    onCutMarks: widget.onCutMarks,
    onCutLayout: widget.onCutLayout,
    onCardMarks: widget.onCardMarks,
    onCalibrate: widget.onCalibrate,
    onChooseBackImage: widget.onChooseBackImage,
    onChooseBackPreset: widget.onChooseBackPreset,
    onClearBackImage: widget.onClearBackImage,
    onColorPreset: widget.onColorPreset,
    onClearCache: widget.onClearCache,
    onPreferredLanguage: widget.onPreferredLanguage,
    onDisplayLanguage: widget.onDisplayLanguage,
    onChooseOutputDir: widget.onChooseOutputDir,
    onSkipUpscale: widget.onSkipUpscale,
    onCustomMidtones: widget.onCustomMidtones,
    onCustomVibrance: widget.onCustomVibrance,
    onIllustrationUpscale: widget.onIllustrationUpscale,
    onColorSheet: widget.onColorSheet,
    onShowLicenses: widget.onShowLicenses,
    onCardMarkPlacement: widget.onCardMarkPlacement,
    onCardMarkLength: widget.onCardMarkLength,
    onCardMarkWidth: widget.onCardMarkWidth,
    onCardMarkColor: widget.onCardMarkColor,
    onTwoSided: widget.onTwoSided,
    onLayout: widget.onLayout,
    layoutEdit: widget.layoutEdit,
  );

  void _open(SettingsGroup group) {
    if (group == _group) return;
    setState(() => _group = group);
    if (group == SettingsGroup.color) widget.onColorGroup();
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      width: SettingsPanel.width,
      decoration: BoxDecoration(
        color: c.sf,
        border: Border(left: BorderSide(color: c.bd)),
        // FT-091 : panneau flottant, l'unique ombre Forge.
        boxShadow: ForgeShadow.ofColors(c),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header(c),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  key: ForgeKeys.settingsGroupList,
                  width: SettingsPanel.listWidth,
                  decoration: BoxDecoration(
                    border: Border(right: BorderSide(color: c.bd)),
                  ),
                  child: _list(context),
                ),
                Expanded(child: _detail(context)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // RB1 : hauteur 56, « Réglages » `title` gras, croix 32 `fg1`.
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

  Widget _list(BuildContext context) {
    final s = AppStrings.of(context);
    Widget row(SettingsGroup g) => SettingsGroupRow(
      key: ForgeKeys.settingsGroup(g),
      title: settingsGroupTitle(s, g, _host),
      summary: settingsGroupSummary(context, g, widget.state, _host),
      selected: g == _group,
      onTap: () => _open(g),
    );
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        SettingsFamilyLegend(s.settingsFamilyPrint),
        for (final g in SettingsGroup.values)
          if (g.isPrintFamily) row(g),
        SettingsFamilyLegend(s.appGroupTitle),
        for (final g in SettingsGroup.values)
          if (!g.isPrintFamily) row(g),
      ],
    );
  }

  Widget _detail(BuildContext context) {
    final c = ForgeColors.of(context);
    return SingleChildScrollView(
      key: ValueKey(_group),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Text(
            settingsGroupTitle(AppStrings.of(context), _group, _host),
            key: ForgeKeys.settingsDetailTitle,
            style: ForgeText.ui(
              ForgeSize.title,
              color: c.fg1,
              weight: FontWeight.w700,
            ),
          ),
          SettingsGroupBody(
            group: _group,
            state: widget.state,
            host: _host,
            actions: _actions,
            thumbnailImage: widget.thumbnailImage,
          ),
        ],
      ),
    );
  }
}
