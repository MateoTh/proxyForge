import 'package:flutter/material.dart';

import '../../../domain/models/card_language.dart';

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
import '../widgets/mobile_option_sheet.dart';
import '../widgets/mobile_rows.dart';
import '../widgets/mobile_switch_row.dart';
import '../widgets/mobile_tabs.dart';

/// Réglages plein écran (maquette rangées 7 et 8, FT-047) : en-tête retour,
/// onglets Deck / Installation, groupes Impression, Image du dos, Fichiers,
/// Cache, Upscale. Sans ZIP, sans suffixe, sans impression directe.
class MobileSettingsScreen extends StatefulWidget {
  const MobileSettingsScreen({
    super.key,
    required this.state,
    required this.onBack,
    required this.onPaper,
    required this.onBleed,
    required this.onDuplex,
    required this.onCutLayout,
    required this.onCardMarks,
    required this.onBackPreset,
    required this.onBackImage,
    required this.onClearBack,
    required this.onClearCache,
    required this.onCalibrate,
    this.onPreferredLanguage,
    this.duplexOn = Duplex.longEdge,
  });

  /// FT-079 : « Langue préférée ».
  final ValueChanged<CardLanguage>? onPreferredLanguage;

  final ForgeState state;
  final VoidCallback onBack;
  final ValueChanged<PaperSize> onPaper;
  final ValueChanged<Bleed> onBleed;
  final ValueChanged<Duplex> onDuplex;
  final ValueChanged<CutLayout> onCutLayout;
  final ValueChanged<CardMarks> onCardMarks;
  final ValueChanged<BackPreset> onBackPreset;
  final VoidCallback onBackImage;
  final VoidCallback onClearBack;
  final VoidCallback onClearCache;

  /// FT-057 : écrit puis partage la planche de calibrage.
  final VoidCallback onCalibrate;

  /// Valeur émise quand on active l'interrupteur « Recto-verso » : bord long
  /// sur mobile (FT-050), bord court sur le web (FT-087).
  final Duplex duplexOn;

  @override
  State<MobileSettingsScreen> createState() => _MobileSettingsScreenState();
}

class _MobileSettingsScreenState extends State<MobileSettingsScreen> {
  SettingsTab _tab = SettingsTab.deck;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Column(
      children: [
        SizedBox(
          height: 52,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              spacing: 4,
              children: [
                SizedBox.square(
                  dimension: 44,
                  child: IconButton(
                    key: MobileKeys.settingsBack,
                    onPressed: widget.onBack,
                    padding: EdgeInsets.zero,
                    style: IconButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: Icon(Icons.chevron_left, size: 26, color: c.prt),
                  ),
                ),
                Text(
                  settingsTitle,
                  style: ForgeText.ui(
                    17,
                    color: c.fg1,
                    weight: FontWeight.w600,
                  ).copyWith(letterSpacing: -0.02 * 17),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: MobileTabs<SettingsTab>(
            // FT-060 : pas d'onglet Rendu sur mobile (pas de maquette).
            values: const [SettingsTab.deck, SettingsTab.installation],
            selected: _tab,
            label: settingsTabLabel,
            keyFor: MobileKeys.settingsTab,
            onSelect: (t) => setState(() => _tab = t),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 20,
              children: switch (_tab) {
                SettingsTab.deck || SettingsTab.render => _deck(context),
                SettingsTab.installation => _installation(context),
              },
            ),
          ),
        ),
      ],
    );
  }

  // --- Deck -----------------------------------------------------------------

  List<Widget> _deck(BuildContext context) {
    final c = ForgeColors.of(context);
    final print = widget.state.settings.print;
    final duplexOn = print.duplex != Duplex.off;
    // FT-081 : en Silhouette, fond perdu et traits aux cartes ne
    // s'appliquent pas — rangées atténuées et inertes, comme le dos.
    final silhouette = print.cutLayout == CutLayout.silhouette;
    final language = widget.state.settings.preferredLanguage;
    return [
      // FT-079 : la langue des cartes, en tête (maquette G1).
      if (widget.onPreferredLanguage case final onLanguage?)
        _Group(
          title: languageGroupTitle,
          children: [
            MobileRowGroup(
              children: [
                MobileNavRow(
                  key: MobileKeys.rowLanguage,
                  icon: ForgeIcons.card,
                  label: preferredLanguageLabel,
                  value: language.label,
                  onTap: () => showMobileOptionSheet<CardLanguage>(
                    context,
                    title: preferredLanguageLabel,
                    selected: language,
                    note: mobileLanguageSheetNote,
                    options: [
                      for (final l in CardLanguage.values)
                        SheetOption(
                          l,
                          l.label,
                          detail: l.tag,
                          key: MobileKeys.languageOption(l),
                        ),
                    ],
                    onSelect: onLanguage,
                  ),
                ),
              ],
            ),
          ],
        ),
      _Group(
        title: printGroupTitle,
        children: [
          MobileRowGroup(
            children: [
              MobileNavRow(
                key: MobileKeys.rowPaper,
                icon: ForgeIcons.printer,
                label: paperRowLabel,
                value: print.paper.label,
                onTap: () => showMobileOptionSheet<PaperSize>(
                  context,
                  title: paperRowLabel,
                  selected: print.paper,
                  options: [
                    for (final p in PaperSize.values)
                      SheetOption(p, p.label, key: MobileKeys.paperOption(p)),
                  ],
                  onSelect: widget.onPaper,
                ),
              ),
              _inert(
                silhouette,
                MobileNavRow(
                  key: MobileKeys.rowBleed,
                  icon: ForgeIcons.card,
                  label: bleedRowLabel,
                  value: bleedValueLabel(print.bleed),
                  onTap: () => showMobileOptionSheet<Bleed>(
                    context,
                    title: bleedRowLabel,
                    selected: print.bleed,
                    options: [
                      for (final b in Bleed.values)
                        SheetOption(
                          b,
                          bleedValueLabel(b),
                          key: MobileKeys.bleedOption(b),
                        ),
                    ],
                    onSelect: widget.onBleed,
                  ),
                ),
              ),
              MobileNavRow(
                key: MobileKeys.rowCutLayout,
                icon: ForgeIcons.grid,
                label: cutLayoutRowLabel,
                value: cutLayoutLabel(print.cutLayout),
                onTap: () => showMobileOptionSheet<CutLayout>(
                  context,
                  title: cutLayoutRowLabel,
                  selected: print.cutLayout,
                  options: [
                    for (final layout in CutLayout.values)
                      SheetOption(
                        layout,
                        cutLayoutLabel(layout),
                        key: MobileKeys.cutLayoutOption(layout),
                      ),
                  ],
                  onSelect: widget.onCutLayout,
                ),
              ),
              _inert(
                silhouette,
                MobileNavRow(
                  key: MobileKeys.rowCardMarks,
                  icon: ForgeIcons.card,
                  label: cardMarksRowLabel,
                  value: cardMarksLabel(print.cardMarks),
                  onTap: () => showMobileOptionSheet<CardMarks>(
                    context,
                    title: cardMarksRowLabel,
                    selected: print.cardMarks,
                    options: [
                      for (final m in CardMarks.values)
                        SheetOption(
                          m,
                          cardMarksLabel(m),
                          key: MobileKeys.cardMarksOption(m),
                        ),
                    ],
                    onSelect: widget.onCardMarks,
                  ),
                ),
              ),
              MobileSwitchRow(
                switchKey: MobileKeys.duplexSwitch,
                label: duplexRowLabel,
                value: duplexOn,
                onChanged: (on) =>
                    widget.onDuplex(on ? widget.duplexOn : Duplex.off),
              ),
              // FT-055 : le sens du retournement n'a de sens qu'en
              // recto-verso ; sans lui, la rangée disparaît.
              if (duplexOn)
                MobileNavRow(
                  key: MobileKeys.rowDuplexEdge,
                  icon: ForgeIcons.dfc,
                  label: duplexEdgeRowLabel,
                  value: duplexEdgeLabel(print.duplex),
                  onTap: () => showMobileOptionSheet<Duplex>(
                    context,
                    title: duplexEdgeRowLabel,
                    selected: print.duplex,
                    options: [
                      for (final d in const [Duplex.longEdge, Duplex.shortEdge])
                        SheetOption(
                          d,
                          duplexEdgeLabel(d),
                          key: MobileKeys.duplexEdgeOption(d),
                        ),
                    ],
                    onSelect: widget.onDuplex,
                  ),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  cutLayoutTooltip(print.cutLayout),
                  style: ForgeText.ui(12.5, color: c.fg4, height: 1.5),
                ),
                Text(
                  duplexNote(print),
                  style: ForgeText.ui(12.5, color: c.fg4, height: 1.5),
                ),
                if (silhouette)
                  Text(
                    silhouetteTemplatesNote,
                    style: ForgeText.ui(12.5, color: c.fg4, height: 1.5),
                  ),
              ],
            ),
          ),
          // FT-057 : action, pas réglage — donc un bouton, hors du groupe de
          // rangées, comme « Vider le cache ».
          Align(
            alignment: Alignment.centerLeft,
            child: MobileSecondaryButton(
              key: MobileKeys.calibrationButton,
              label: calibrationButtonLabel,
              icon: ForgeIcons.printer,
              height: 36,
              horizontalPadding: 12,
              onPressed: widget.onCalibrate,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Text(
              calibrationNote(widget.state.calibration),
              style: ForgeText.ui(12.5, color: c.fg4, height: 1.5),
            ),
          ),
        ],
      ),
      // Sans recto-verso, aucun verso n'est imprimé : le groupe est atténué
      // et inerte (maquette : `opacity`).
      Opacity(
        opacity: duplexOn ? 1 : .5,
        child: IgnorePointer(
          ignoring: !duplexOn,
          child: _Group(
            title: backGroupTitle,
            children: [_backTiles(print, enabled: duplexOn)],
          ),
        ),
      ),
    ];
  }

  Widget _inert(bool inert, Widget child) =>
      inert ? Opacity(opacity: .5, child: IgnorePointer(child: child)) : child;

  Widget _backTiles(PrintSettings print, {required bool enabled}) {
    final c = ForgeColors.of(context);
    final preset = print.backPreset;
    final custom = preset == null && print.backImagePath != null;
    final none = preset == null && print.backImagePath == null;
    return SizedBox(
      height: BackTile.height + 6 + 16 + 8,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(4, 4, 4, 4),
        children: [
          for (final p in BackPreset.values) ...[
            BackTile(
              key: MobileKeys.backTile(p),
              label: p.label,
              asset: p.assetPath,
              selected: preset == p,
              onTap: enabled ? () => widget.onBackPreset(p) : null,
            ),
            const SizedBox(width: 10),
          ],
          BackTile(
            key: MobileKeys.backTileNone,
            label: backNoneLabel,
            fill: c.bd,
            icon: ForgeIcons.slash,
            selected: none,
            onTap: enabled ? widget.onClearBack : null,
          ),
          const SizedBox(width: 10),
          BackTile(
            key: MobileKeys.backTileCustom,
            label: backCustomLabel,
            fill: c.fg3,
            icon: ForgeIcons.image,
            selected: custom,
            onTap: enabled ? widget.onBackImage : null,
          ),
        ],
      ),
    );
  }

  // --- Installation ---------------------------------------------------------

  List<Widget> _installation(BuildContext context) {
    final c = ForgeColors.of(context);
    final state = widget.state;
    return [
      _Group(
        title: filesGroupTitle,
        children: [
          MobileRowGroup(
            children: [
              _InfoRow(
                label: outputDirRowLabel,
                detail: Text(
                  outputDirLabel(state.settings.outputDir),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ForgeText.mono(12.5, color: c.fg3),
                ),
              ),
            ],
          ),
        ],
      ),
      _Group(
        title: cacheGroupTitle,
        children: [
          MobileRowGroup(
            children: [
              _InfoRow(
                label: cacheRowLabel,
                detail: Text(
                  cacheSummary(state.cache),
                  style: ForgeText.ui(12.5, color: c.fg3),
                ),
                trailing: MobileSecondaryButton(
                  key: MobileKeys.clearCacheButton,
                  label: clearCacheLabel,
                  icon: ForgeIcons.trash,
                  height: 36,
                  horizontalPadding: 12,
                  onPressed: widget.onClearCache,
                ),
              ),
            ],
          ),
        ],
      ),
      _Group(
        title: upscaleGroupTitle,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: c.sf,
              border: Border.all(color: c.hl),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(ForgeIcons.info, size: 18, color: c.fg4),
                ),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      style: ForgeText.ui(13.5, color: c.fg3, height: 1.5),
                      children: [
                        const TextSpan(text: mobileUpscaleSettingsLead),
                        TextSpan(
                          text: mobileUpscaleNoteSize,
                          style: ForgeText.mono(
                            12.5,
                            color: c.fg3,
                            height: 1.5,
                          ),
                        ),
                        const TextSpan(text: mobileUpscaleSettingsTail),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ];
  }
}

/// Titre de groupe 13/600 `fg3` capitales, `gap 8`.
class _Group extends StatelessWidget {
  const _Group({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Text(
            title,
            style: ForgeText.ui(
              13,
              color: c.fg3,
              weight: FontWeight.w600,
            ).copyWith(letterSpacing: 0.05 * 13),
          ),
        ),
        ...children,
      ],
    );
  }
}

/// Ligne `min-height 60`, `padding 10 12 10 16` : libellé + détail, action
/// optionnelle à droite. Sans chevron (informative).
class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.detail, this.trailing});

  final String label;
  final Widget detail;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 60),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
        child: Row(
          spacing: 12,
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(label, style: ForgeText.ui(15, color: c.fg1)),
                  detail,
                ],
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}
