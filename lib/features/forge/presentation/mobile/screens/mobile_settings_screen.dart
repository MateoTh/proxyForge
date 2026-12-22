import 'package:flutter/material.dart';

import '../../../../../l10n/app_strings.dart';
import '../../../domain/color_correction.dart';
import '../../../domain/models/card_language.dart';
import '../../../domain/models/display_language.dart';
import '../../../domain/models/print_settings.dart';
import '../../cubit/forge_state.dart';
import '../../forge_keys.dart';
import '../../theme/forge_colors.dart';
import '../../theme/forge_text.dart';
import '../../widgets/card_tile.dart';
import '../../widgets/settings_groups.dart';
import '../mobile_keys.dart';
import '../widgets/mobile_top_bar.dart';

/// Réglages de l'écran étroit, téléphone et web < 720 px (FT-132, maquette
/// `refs/reglages-refonte` RB8, RB9, RB10, RB14) : premier niveau avec
/// Papier et Disposition de coupe, puis les groupes en lignes de 56 ; une
/// ligne ouvre le détail du groupe en second écran, titré du nom du groupe.
/// Le retour de la barre ramène au premier niveau, puis quitte les Réglages.
class MobileSettingsScreen extends StatefulWidget {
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
    this.onShowLicenses,
    this.onCardMarkPlacement,
    this.onCardMarkLength,
    this.onCardMarkWidth,
    this.onCardMarkColor,
    this.onTwoSided,
    this.onLayout,
    this.thumbnailImage,
    this.isWeb = false,
  });

  /// Web étroit : « Ce navigateur », sans la ligne d'upscale (FT-132, Q4).
  final bool isWeb;

  /// FT-079 : « Langue des cartes ».
  final ValueChanged<CardLanguage>? onPreferredLanguage;

  /// FT-130 : « Langue de l’app » ; `null` : groupe vide.
  final ValueChanged<DisplayLanguage>? onDisplayLanguage;
  final ForgeState state;
  final VoidCallback onBack;
  final ValueChanged<PaperSize> onPaper;
  final ValueChanged<Bleed> onBleed;
  final ValueChanged<Duplex> onDuplex;
  final ValueChanged<CutLayout> onCutLayout;
  final ValueChanged<CutMarks> onCutMarks;
  final ValueChanged<CardMarks> onCardMarks;

  /// FT-103 (décision de Matéo, E6) : préréglages seuls, sans curseurs.
  final ValueChanged<ColorPreset> onColorPreset;
  final ValueChanged<BackPreset> onBackPreset;
  final VoidCallback onBackImage;
  final VoidCallback onClearBack;
  final VoidCallback onClearCache;

  /// FT-057 : écrit puis partage la planche de calibrage.
  final VoidCallback onCalibrate;

  /// FT-132 : « À propos » et ses licences (E12).
  final VoidCallback? onShowLicenses;

  /// FT-132 R3 : détail des traits aux cartes.
  final ValueChanged<CardMarkPlacement>? onCardMarkPlacement;
  final ValueChanged<double>? onCardMarkLength;
  final ValueChanged<double>? onCardMarkWidth;
  final ValueChanged<CardMarkColor>? onCardMarkColor;

  /// FT-132 R4 : cartes à deux côtés.
  final ValueChanged<TwoSidedPrint>? onTwoSided;

  /// FT-137 (M8, ED9) : choisir une perso ; ni création ni modification.
  final ValueChanged<String>? onLayout;

  /// Vignettes du dos perso ; `null` : réseau.
  final ThumbnailImage? thumbnailImage;

  @override
  State<MobileSettingsScreen> createState() => _MobileSettingsScreenState();
}

class _MobileSettingsScreenState extends State<MobileSettingsScreen> {
  /// `null` : premier niveau. Non retenu d'une ouverture à l'autre.
  SettingsGroup? _group;

  SettingsHost get _host => SettingsHost(isWeb: widget.isWeb, isMobile: true);

  SettingsActions get _actions => SettingsActions(
    onPaper: widget.onPaper,
    onBleed: widget.onBleed,
    onDuplex: widget.onDuplex,
    onCutMarks: widget.onCutMarks,
    onCutLayout: widget.onCutLayout,
    onCardMarks: widget.onCardMarks,
    onCalibrate: widget.onCalibrate,
    onChooseBackImage: widget.onBackImage,
    onChooseBackPreset: widget.onBackPreset,
    onClearBackImage: widget.onClearBack,
    onColorPreset: widget.onColorPreset,
    onClearCache: widget.onClearCache,
    onPreferredLanguage: widget.onPreferredLanguage,
    onDisplayLanguage: widget.onDisplayLanguage,
    onShowLicenses: widget.onShowLicenses,
    onCardMarkPlacement: widget.onCardMarkPlacement,
    onCardMarkLength: widget.onCardMarkLength,
    onCardMarkWidth: widget.onCardMarkWidth,
    onCardMarkColor: widget.onCardMarkColor,
    onTwoSided: widget.onTwoSided,
    onLayout: widget.onLayout,
  );

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final group = _group;
    return Column(
      children: [
        MobileTopBar(
          onSettings: null,
          showSettings: false,
          onBack: group == null
              ? widget.onBack
              : () => setState(() => _group = null),
          backKey: MobileKeys.settingsBack,
          title: group == null
              ? s.settingsTitle
              : settingsGroupTitle(s, group, _host),
        ),
        Expanded(child: group == null ? _firstLevel(context) : _detail(group)),
      ],
    );
  }

  Widget _firstLevel(BuildContext context) {
    final s = AppStrings.of(context);
    final c = ForgeColors.of(context);
    Widget row(SettingsGroup g) => SettingsGroupRow(
      key: ForgeKeys.settingsGroup(g),
      title: settingsGroupTitle(s, g, _host),
      summary: settingsGroupSummary(context, g, widget.state, _host),
      height: 56,
      inset: 16,
      onTap: () => setState(() => _group = g),
    );
    return SingleChildScrollView(
      key: const ValueKey('settings.first'),
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Q4 : Papier et Disposition au premier niveau et dans le détail
          // Impression, même valeur.
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: settingsPaperAndLayout(
                context,
                widget.state,
                _actions,
                narrow: true,
              ),
            ),
          ),
          Container(height: 1, color: c.bd),
          SettingsFamilyLegend(s.settingsFamilyPrint, inset: 16),
          for (final g in SettingsGroup.values)
            if (g.isPrintFamily) row(g),
          SettingsFamilyLegend(s.appGroupTitle, inset: 16),
          for (final g in SettingsGroup.values)
            if (!g.isPrintFamily) row(g),
          Container(height: 1, color: c.bd),
          // Pied du premier niveau sur téléphone : pas d'upscale (app).
          if (!widget.isWeb)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Text(
                s.mobileUpscaleLine,
                style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
              ),
            ),
        ],
      ),
    );
  }

  Widget _detail(SettingsGroup group) => SingleChildScrollView(
    key: ValueKey(group),
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
    child: SettingsGroupBody(
      group: group,
      state: widget.state,
      host: _host,
      actions: _actions,
      narrow: true,
      thumbnailImage: widget.thumbnailImage,
    ),
  );
}
