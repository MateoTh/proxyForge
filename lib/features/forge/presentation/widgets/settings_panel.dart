import 'dart:io';

import 'package:flutter/material.dart';

import '../../domain/models/print_settings.dart';
import '../../domain/models/upscayl_status.dart';
import '../../domain/zip_naming.dart';
import '../cubit/forge_state.dart';
import '../forge_keys.dart';
import '../formats.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';
import 'forge_buttons.dart';
import 'forge_segmented.dart';

/// Panneau droit 400 px : sortie et impression (FT-012), suffixe verso +
/// aperçu, cache, Upscayl, dossier de sortie.
class SettingsPanel extends StatefulWidget {
  const SettingsPanel({
    super.key,
    required this.state,
    required this.onClose,
    required this.onSuffix,
    required this.onClearCache,
    required this.onChooseUpscayl,
    required this.onChooseOutputDir,
    required this.onOutput,
    required this.onPaper,
    required this.onBleed,
    required this.onDuplex,
    required this.onCutMarks,
    required this.onChooseBackImage,
    required this.onClearBackImage,
  });

  final ForgeState state;
  final VoidCallback onClose;
  final ValueChanged<String> onSuffix;
  final VoidCallback onClearCache;
  final VoidCallback onChooseUpscayl;
  final VoidCallback onChooseOutputDir;
  final ValueChanged<OutputKind> onOutput;
  final ValueChanged<PaperSize> onPaper;
  final ValueChanged<Bleed> onBleed;
  final ValueChanged<Duplex> onDuplex;
  final ValueChanged<CutMarks> onCutMarks;
  final VoidCallback onChooseBackImage;
  final VoidCallback onClearBackImage;

  static const previewName = 'Kambal, Profiteering Mayor';

  @override
  State<SettingsPanel> createState() => _SettingsPanelState();
}

class _SettingsPanelState extends State<SettingsPanel> {
  late final TextEditingController _suffix = TextEditingController(
    text: widget.state.settings.backSuffix,
  );

  @override
  void dispose() {
    _suffix.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final s = widget.state;
    final cache = s.cache;
    final upscaylPath =
        s.settings.upscaylOverride ??
        switch (s.upscayl) {
          // FT-031 : le moteur embarqué n'a pas de chemin à montrer.
          UpscaylDetected(bundled: true) => bundledEnginePath,
          UpscaylDetected(:final path) => path,
          _ => null,
        };
    final autoDetected =
        s.settings.upscaylOverride == null && s.upscayl is UpscaylDetected;
    final preview = zipFileName(
      name: SettingsPanel.previewName,
      copyIndex: 2,
      qty: 4,
      back: true,
      backSuffix: s.settings.backSuffix,
    );

    Widget divider() => Container(height: 1, color: c.hl);
    Text sectionTitle(String t) => Text(
      t,
      style: ForgeText.ui(13, color: c.fg1, weight: FontWeight.w600),
    );
    Text path(String? p) => Text(
      p ?? '—',
      overflow: TextOverflow.ellipsis,
      style: ForgeText.mono(12.5, color: c.fg2),
    );
    // Le contrôle garde sa largeur naturelle (il tient toujours en vraie
    // police à 400 px) et ne se réduit qu'au-delà de la ligne moins 60 px de
    // libellé (police de test très large) ; le libellé prend le reste.
    Widget row(String label, Widget control) => LayoutBuilder(
      builder: (context, constraints) => Row(
        spacing: 12,
        children: [
          Expanded(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: ForgeText.ui(13, color: c.fg3),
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
    Text help(String text) =>
        Text(text, style: ForgeText.ui(13, color: c.fg3, height: 1.45));
    // Grisé = opacité .4 et inerte (maquette, artboard D).
    Widget greyed(bool grey, Widget child) => grey
        ? Opacity(opacity: 0.4, child: IgnorePointer(child: child))
        : child;

    final print = s.settings.print;
    final backImage = print.backImagePath;
    final duplexOff = print.duplex == Duplex.off;

    return Container(
      width: 400,
      decoration: BoxDecoration(
        color: c.sf,
        border: Border(left: BorderSide(color: c.hl)),
        boxShadow: const [
          BoxShadow(color: Color(0x14191E25), blurRadius: 1, spreadRadius: 1),
          BoxShadow(color: Color(0x1F191E25), blurRadius: 20),
          BoxShadow(
            color: Color(0x33191E25),
            blurRadius: 30,
            offset: Offset(0, 25),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            height: 52,
            padding: const EdgeInsets.only(left: 24, right: 16),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.hl)),
            ),
            child: Row(
              children: [
                Text(
                  'Réglages',
                  style: ForgeText.ui(
                    16,
                    color: c.fg1,
                    weight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                SizedBox.square(
                  dimension: 32,
                  child: IconButton(
                    key: ForgeKeys.settingsClose,
                    padding: EdgeInsets.zero,
                    style: IconButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    icon: Icon(ForgeIcons.x, size: 18, color: c.fg3),
                    onPressed: widget.onClose,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 22,
                children: [
                  // --- Sortie (FT-012, artboard A1) ---
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 10,
                    children: [
                      sectionTitle('Sortie'),
                      ForgeSegmented<OutputKind>(
                        values: OutputKind.values,
                        selected: s.settings.output,
                        label: outputSegmentLabel,
                        onChanged: widget.onOutput,
                        expand: true,
                      ),
                      help(outputHelp),
                    ],
                  ),
                  divider(),
                  // --- Impression (grisée en sortie ZIP seule) ---
                  greyed(
                    s.settings.output == OutputKind.zip,
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 10,
                      children: [
                        sectionTitle('Impression'),
                        row(
                          'Papier',
                          _PaperMenu(
                            selected: print.paper,
                            onChanged: widget.onPaper,
                          ),
                        ),
                        row(
                          'Fond perdu',
                          ForgeSegmented<Bleed>(
                            values: Bleed.values,
                            selected: print.bleed,
                            label: bleedLabel,
                            onChanged: widget.onBleed,
                            horizontalPadding: 12,
                          ),
                        ),
                        Text(
                          gridIndication(print),
                          style: ForgeText.mono(13, color: c.fg3),
                        ),
                        row(
                          'Recto-verso',
                          ForgeSegmented<Duplex>(
                            values: Duplex.values,
                            selected: print.duplex,
                            label: duplexLabel,
                            onChanged: widget.onDuplex,
                          ),
                        ),
                        help(duplexHelp),
                        row(
                          'Traits de coupe',
                          ForgeSegmented<CutMarks>(
                            values: CutMarks.values,
                            selected: print.cutMarks,
                            label: cutMarksLabel,
                            onChanged: widget.onCutMarks,
                            // Maquette : segments resserrés (« Deux faces »
                            // 0 8) ; 6 ici, Inter mesure ~8 px de plus dans
                            // Flutter et le libellé s'ellipsait (écart consigné).
                            horizontalPadding: 6,
                          ),
                        ),
                        help(cutMarksHelp),
                        greyed(
                          duplexOff,
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 6,
                            children: [
                              row(
                                'Image de dos',
                                backImage == null
                                    ? ForgeSecondaryButton(
                                        key: ForgeKeys.backImageButton,
                                        label: 'Choisir…',
                                        icon: ForgeIcons.image,
                                        onPressed: widget.onChooseBackImage,
                                      )
                                    : _BackImageChip(
                                        path: backImage,
                                        onClear: widget.onClearBackImage,
                                      ),
                              ),
                              help(
                                duplexOff
                                    ? backImageHelpNoDuplex
                                    : backImageHelp,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  divider(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 8,
                    children: [
                      sectionTitle('Format de la face arrière'),
                      Row(
                        spacing: 10,
                        children: [
                          Text(
                            'Suffixe',
                            style: ForgeText.ui(13, color: c.fg3),
                          ),
                          Expanded(
                            child: SizedBox(
                              height: 32,
                              child: TextField(
                                key: ForgeKeys.suffixField,
                                controller: _suffix,
                                onChanged: widget.onSuffix,
                                textAlignVertical: TextAlignVertical.center,
                                style: ForgeText.mono(
                                  12.5,
                                  color: c.fg1,
                                  height: 1,
                                ),
                                cursorColor: c.pr,
                                decoration: InputDecoration(
                                  isDense: true,
                                  filled: true,
                                  fillColor: c.sf,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: BorderSide(color: c.bd),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: BorderSide(
                                      color: c.pr,
                                      width: 2,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 4,
                        children: [
                          Text('Aperçu', style: ForgeText.ui(12, color: c.fg4)),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: c.sf2,
                              border: Border.all(color: c.hl),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              preview,
                              overflow: TextOverflow.ellipsis,
                              style: ForgeText.mono(12.5, color: c.fg2),
                            ),
                          ),
                        ],
                      ),
                      Row(
                        spacing: 6,
                        children: [
                          Icon(ForgeIcons.info, size: 14, color: c.fg4),
                          Expanded(
                            child: Text(
                              'Convention attendue par Proxxied non confirmée',
                              style: ForgeText.ui(12, color: c.fg4),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  divider(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 8,
                    children: [
                      sectionTitle('Cache'),
                      Row(
                        spacing: 12,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 2,
                              children: [
                                path(cache?.path),
                                Text(
                                  cache == null
                                      ? '—'
                                      : '${formatBytes(cache.bytes)} · '
                                            '${cache.imageCount} images',
                                  style: ForgeText.ui(12, color: c.fg4),
                                ),
                              ],
                            ),
                          ),
                          ForgeSecondaryButton(
                            label: 'Vider le cache',
                            icon: ForgeIcons.trash,
                            onPressed: widget.onClearCache,
                          ),
                        ],
                      ),
                    ],
                  ),
                  divider(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 8,
                    children: [
                      sectionTitle('Upscayl'),
                      Row(
                        spacing: 12,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 2,
                              children: [
                                path(upscaylPath),
                                if (autoDetected)
                                  Row(
                                    spacing: 5,
                                    children: [
                                      Icon(
                                        ForgeIcons.check,
                                        size: 14,
                                        color: c.ok,
                                      ),
                                      Flexible(
                                        child: Text(
                                          'Détecté automatiquement',
                                          overflow: TextOverflow.ellipsis,
                                          style: ForgeText.ui(12, color: c.fg4),
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                          ForgeSecondaryButton(
                            label: 'Choisir manuellement…',
                            onPressed: widget.onChooseUpscayl,
                          ),
                        ],
                      ),
                    ],
                  ),
                  divider(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 8,
                    children: [
                      sectionTitle('Dossier de sortie'),
                      Row(
                        spacing: 12,
                        children: [
                          Expanded(child: path(s.settings.outputDir)),
                          ForgeSecondaryButton(
                            label: 'Modifier…',
                            onPressed: widget.onChooseOutputDir,
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Menu Papier : même gabarit que le menu Modèle, largeur 130 (maquette).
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
            child: Text(p.label, style: ForgeText.ui(13, color: c.fg1)),
          ),
      ],
      child: Container(
        height: 32,
        width: 130,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: c.sf,
          border: Border.all(color: c.bd),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          spacing: 10,
          children: [
            Text(
              selected.label,
              style: ForgeText.ui(13, color: c.fg1, weight: FontWeight.w500),
            ),
            Icon(ForgeIcons.chevDown, size: 16, color: c.fg4),
          ],
        ),
      ),
    );
  }
}

/// Image de dos choisie : vignette 28 × 39 (63:88), nom, croix (artboard D).
class _BackImageChip extends StatelessWidget {
  const _BackImageChip({required this.path, required this.onClear});

  final String path;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final name = path.split(RegExp(r'[\\/]')).last;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 10,
      children: [
        Container(
          width: 28,
          height: 39,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: c.sf2,
            border: Border.all(color: c.bd),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Image.file(
            File(path),
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
        ),
        Text(name, style: ForgeText.mono(12, color: c.fg3)),
        SizedBox.square(
          dimension: 24,
          child: IconButton(
            key: ForgeKeys.backImageClear,
            padding: EdgeInsets.zero,
            style: IconButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            icon: Icon(ForgeIcons.x, size: 12, color: c.fg4),
            onPressed: onClear,
          ),
        ),
      ],
    );
  }
}
