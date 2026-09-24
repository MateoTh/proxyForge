import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../app/app_info.dart';
import '../../domain/models/print_settings.dart';
import '../../domain/models/engine_status.dart';
import '../../domain/zip_naming.dart';
import '../cubit/forge_state.dart';
import '../forge_keys.dart';
import '../formats.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';
import 'forge_buttons.dart';
import 'forge_checkbox.dart';
import 'forge_segmented.dart';

/// Panneau droit 480 px (Réglages v2, FT-032, maquette `refs/reglages-v2`) :
/// deux onglets — **Deck** (Sortie, Impression, Dos de carte) et
/// **Installation** (Dossier de sortie, moteur d'upscale, Cache, Format de la face
/// arrière) —, une note par groupe, grisé à 0,45.
class SettingsPanel extends StatefulWidget {
  const SettingsPanel({
    super.key,
    required this.state,
    required this.onClose,
    required this.onSuffix,
    required this.onClearCache,
    required this.onChooseOutputDir,
    required this.onOutput,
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
    required this.onShowLicenses,
    required this.onSkipUpscale,
  });

  final ForgeState state;
  final VoidCallback onClose;
  final ValueChanged<String> onSuffix;
  final VoidCallback onClearCache;
  final VoidCallback onChooseOutputDir;
  final ValueChanged<OutputKind> onOutput;
  final ValueChanged<PaperSize> onPaper;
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

  static const previewName = 'Kambal, Profiteering Mayor';
  static const double width = 480;
  static const double greyedOpacity = .45;

  @override
  State<SettingsPanel> createState() => _SettingsPanelState();
}

class _SettingsPanelState extends State<SettingsPanel> {
  late final TextEditingController _suffix = TextEditingController(
    text: widget.state.settings.backSuffix,
  );
  SettingsTab _tab = SettingsTab.deck;

  @override
  void dispose() {
    _suffix.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      width: SettingsPanel.width,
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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header(c),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.hl)),
            ),
            child: ForgeSegmented<SettingsTab>(
              values: SettingsTab.values,
              selected: _tab,
              label: settingsTabLabel,
              expand: true,
              equal: true,
              onChanged: (t) => setState(() => _tab = t),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: switch (_tab) {
                  SettingsTab.deck => _deck(context),
                  SettingsTab.installation => _installation(context),
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _header(ForgeColors c) => Container(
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
          ).copyWith(letterSpacing: -.16),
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
  );

  // --- Onglet Deck -----------------------------------------------------------

  List<Widget> _deck(BuildContext context) {
    final c = ForgeColors.of(context);
    final s = widget.state;
    final print = s.settings.print;
    final zipOnly = s.settings.output == OutputKind.zip;
    final duplexOff = print.duplex == Duplex.off;
    final custom = print.backImagePath != null && print.backPreset == null;
    final note = backNote(
      zipOnly: zipOnly,
      duplexOff: duplexOff,
      custom: custom,
      preset: print.backPreset,
    );
    return [
      _Group(
        title: 'Sortie',
        children: [
          ForgeSegmented<OutputKind>(
            values: OutputKind.values,
            selected: s.settings.output,
            label: outputSegmentLabel,
            onChanged: widget.onOutput,
            expand: true,
            equal: true,
          ),
          _Note(outputHelp),
        ],
      ),
      _Divider(),
      _greyed(
        zipOnly,
        _Group(
          title: 'Impression',
          children: [
            _Row(
              'Papier',
              _PaperMenu(selected: print.paper, onChanged: widget.onPaper),
            ),
            _Row(
              'Fond perdu',
              ForgeSegmented<Bleed>(
                values: Bleed.values,
                selected: print.bleed,
                label: bleedLabel,
                onChanged: widget.onBleed,
                horizontalPadding: 12,
              ),
            ),
            _Row(
              cutLayoutRowLabel,
              ForgeSegmented<CutLayout>(
                values: CutLayout.values,
                selected: print.cutLayout,
                label: cutLayoutLabel,
                tooltip: cutLayoutTooltip,
                onChanged: widget.onCutLayout,
              ),
            ),
            Text(
              gridIndication(print),
              style: ForgeText.mono(13, color: c.fg3),
            ),
            _Row(
              'Recto-verso',
              ForgeSegmented<Duplex>(
                values: Duplex.values,
                selected: print.duplex,
                label: duplexLabel,
                onChanged: widget.onDuplex,
              ),
            ),
            _Row(
              'Traits de coupe',
              ForgeSegmented<CutMarks>(
                values: CutMarks.values,
                selected: print.cutMarks,
                label: cutMarksLabel,
                onChanged: widget.onCutMarks,
              ),
            ),
            // FT-059 : sans traits de coupe, la forme n'a plus d'objet.
            _greyed(
              print.cutMarks == CutMarks.none,
              _Row(
                cardMarksRowLabel,
                ForgeSegmented<CardMarks>(
                  values: CardMarks.values,
                  selected: print.cardMarks,
                  label: cardMarksLabel,
                  onChanged: widget.onCardMarks,
                ),
              ),
            ),
            // FT-057 : feuille d'essai pour caler le recto-verso de la
            // machine avant le tirage — même bouton secondaire que « Vider
            // le cache ».
            Align(
              alignment: Alignment.centerLeft,
              child: ForgeSecondaryButton(
                key: ForgeKeys.calibrationButton,
                label: calibrationButtonLabel,
                icon: ForgeIcons.printer,
                onPressed: widget.onCalibrate,
              ),
            ),
            Text(
              calibrationNote(widget.state.calibration),
              style: ForgeText.mono(13, color: c.fg3),
            ),
            _Note(printNote(print)),
          ],
        ),
      ),
      _Divider(),
      _greyed(
        zipOnly || duplexOff,
        _Group(
          title: 'Dos de carte',
          spacing: 10,
          children: [
            _BackRow(
              print: print,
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
                      print.backImagePath!.split(RegExp(r'[\\/]')).last,
                      overflow: TextOverflow.ellipsis,
                      style: ForgeText.mono(12, color: c.fg1),
                    ),
                  ),
                  _SmallX(
                    key: ForgeKeys.backImageClear,
                    size: 18,
                    onTap: widget.onClearBackImage,
                  ),
                ],
              ),
            if (note != null) _Note(note),
          ],
        ),
      ),
    ];
  }

  // --- Onglet Installation ---------------------------------------------------

  List<Widget> _installation(BuildContext context) {
    final c = ForgeColors.of(context);
    final s = widget.state;
    final cache = s.cache;
    // FT-033 : moteur intégré, seule source ; plus de détection d'Upscayl.
    final engineReady = s.engine is EngineReady;
    final enginePath = engineReady ? bundledEnginePath : null;
    final preview = zipFileName(
      name: SettingsPanel.previewName,
      copyIndex: 2,
      qty: 4,
      back: true,
      backSuffix: s.settings.backSuffix,
    );
    Text path(String? p, {Color? color}) => Text(
      p ?? noPathLabel,
      overflow: TextOverflow.ellipsis,
      style: ForgeText.mono(12.5, color: color ?? (p == null ? c.fg4 : c.fg1)),
    );
    return [
      _Group(
        title: 'Dossier de sortie',
        children: [
          Row(
            spacing: 10,
            children: [
              Expanded(child: path(s.settings.outputDir)),
              ForgeSecondaryButton(
                label: 'Modifier…',
                icon: ForgeIcons.folder,
                onPressed: widget.onChooseOutputDir,
              ),
            ],
          ),
        ],
      ),
      _Divider(),
      _Group(
        title: 'Moteur d’upscale',
        children: [
          Row(
            spacing: 8,
            children: [
              Icon(
                engineReady ? ForgeIcons.checkCircle : ForgeIcons.alert,
                size: 16,
                color: engineReady ? c.ok : c.er,
              ),
              Text(
                engineReady ? engineAutoLabel : engineUnavailableLabel,
                style: ForgeText.ui(13, color: engineReady ? c.fg2 : c.er),
              ),
            ],
          ),
          Row(spacing: 10, children: [Expanded(child: path(enginePath))]),
          SettingsCheckboxRow(
            key: ForgeKeys.settingsSkipUpscale,
            checked: s.settings.skipUpscale,
            label: skipUpscaleLabel,
            onChanged: widget.onSkipUpscale,
          ),
          _Note(skipUpscaleHelp),
        ],
      ),
      _Divider(),
      _Group(
        title: 'Cache',
        children: [
          path(cache?.path),
          Row(
            spacing: 10,
            children: [
              Expanded(
                child: Text(
                  cache == null
                      ? '—'
                      : '${formatBytes(cache.bytes)} · ${cache.imageCount} images',
                  overflow: TextOverflow.ellipsis,
                  style: ForgeText.mono(12.5, color: c.fg3),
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
      _Divider(),
      _Group(
        title: 'Format de la face arrière',
        children: [
          _Row(
            'Suffixe',
            SizedBox(
              width: 150,
              height: 32,
              child: TextField(
                key: ForgeKeys.suffixField,
                controller: _suffix,
                onChanged: widget.onSuffix,
                textAlignVertical: TextAlignVertical.center,
                style: ForgeText.mono(12.5, color: c.fg1, height: 1),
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
                    borderSide: BorderSide(color: c.pr, width: 2),
                  ),
                ),
              ),
            ),
          ),
          Text(
            preview,
            overflow: TextOverflow.ellipsis,
            style: ForgeText.mono(12, color: c.fg3),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(ForgeIcons.alert, size: 16, color: c.wa),
              ),
              Expanded(child: _Note(suffixConventionNote)),
            ],
          ),
        ],
      ),
      _Divider(),
      // FT-036 : identité de l'app + attributions légales des composants
      // embarqués (AGPL upscayl-bin, BSD modèles) et accès aux licences.
      _Group(
        title: 'À propos',
        children: [
          Text(
            '$appName $appVersion (build $appBuild)',
            style: ForgeText.mono(12.5, color: c.fg1),
          ),
          Text(appCopyright, style: ForgeText.ui(13, color: c.fg3)),
          _Note(
            'Moteur d’upscale : upscayl-bin (AGPL-3.0) · '
            'modèles Real-ESRGAN (BSD-3).',
          ),
          Text(
            'Code source du moteur : $engineSourceUrl',
            overflow: TextOverflow.ellipsis,
            style: ForgeText.mono(12, color: c.fg3),
          ),
          Row(
            children: [
              ForgeSecondaryButton(
                label: 'Licences',
                icon: ForgeIcons.folder,
                onPressed: widget.onShowLicenses,
              ),
            ],
          ),
        ],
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

/// Titre 11/600 majuscules `fg4` + contenu, gap 8 (10 pour Dos de carte).
class _Group extends StatelessWidget {
  const _Group({required this.title, required this.children, this.spacing = 8});

  final String title;
  final List<Widget> children;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: spacing,
      children: [
        Text(
          title.toUpperCase(),
          style: ForgeText.ui(
            11,
            color: c.fg4,
            weight: FontWeight.w600,
          ).copyWith(letterSpacing: .66),
        ),
        ...children,
      ],
    );
  }
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      Container(height: 1, color: ForgeColors.of(context).hl);
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: ForgeText.ui(13, color: ForgeColors.of(context).fg3, height: 1.45),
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
  }
}

/// Croix carrée `sf` / `hl`, radius 4.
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
          border: Border.all(color: c.hl),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Icon(ForgeIcons.x, size: 11, color: c.fg3),
      ),
    );
  }
}

/// Cinq cases de 78 (gap 10) : Aucune · Classique · Classique uni · Proxy ·
/// Personnalisée(…) — vignette 44 × 61 radius 6, anneau `bd` / `pr`, libellé.
class _BackRow extends StatelessWidget {
  const _BackRow({
    required this.print,
    required this.onNone,
    required this.onPreset,
    required this.onCustom,
    required this.onClear,
  });

  final PrintSettings print;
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
      spacing: 10,
      children: [
        _BackCell(
          key: ForgeKeys.backNone,
          label: backNoneLabel,
          selected: none,
          onTap: onNone,
          child: ColoredBox(
            color: c.sf2,
            child: Center(
              child: Icon(ForgeIcons.slash, size: 18, color: c.fg4),
            ),
          ),
        ),
        for (final p in BackPreset.values)
          _BackCell(
            key: ForgeKeys.backPreset(p),
            label: p.label,
            selected: preset == p,
            onTap: () => onPreset(p),
            child: Image.asset(
              p.assetPath,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => ColoredBox(color: c.sf2),
            ),
          ),
        if (custom)
          _BackCell(
            key: ForgeKeys.backImageButton,
            label: backCustomLabel,
            selected: true,
            onTap: onCustom,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(color: c.sf2),
                Image.file(
                  File(path),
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
            label: backCustomPickLabel,
            selected: false,
            ring: false,
            onTap: onCustom,
            child: CustomPaint(
              foregroundPainter: _DashedBorder(color: c.bd, radius: 6),
              child: ColoredBox(
                color: c.sf,
                child: Center(
                  child: Icon(ForgeIcons.image, size: 18, color: c.fg4),
                ),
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

  /// Anneau `bd` au repos (la case « Personnalisée… » n'en a pas).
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
          width: 78,
          child: Column(
            spacing: 6,
            children: [
              Container(
                width: 44,
                height: 61,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  boxShadow: [
                    if (selected)
                      BoxShadow(color: c.pr, spreadRadius: 2)
                    else if (ring)
                      BoxShadow(color: c.bd, spreadRadius: 1),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: child,
                ),
              ),
              // « Personnalisée… » dépasse 78 px en Inter 12 : le libellé peut
              // déborder de 9 px dans chaque gouttière plutôt que se couper.
              SizedBox(
                width: 78,
                height: 30,
                child: OverflowBox(
                  minWidth: 96,
                  maxWidth: 96,
                  alignment: Alignment.topCenter,
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: ForgeText.ui(
                      12,
                      color: selected ? c.fg1 : c.fg3,
                      weight: selected ? FontWeight.w500 : FontWeight.w400,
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
