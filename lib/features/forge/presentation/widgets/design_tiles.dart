import '../../../../l10n/app_strings.dart';
import 'band_tile_size.dart';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';

import '../../domain/models/deck_entry.dart' show CardKey;
import '../../domain/models/design.dart';
import '../theme/forge_colors.dart';
import '../motion/motion_value.dart';
import '../motion/tile_hover.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_motion.dart';
import '../theme/forge_radius.dart';
import '../theme/forge_shadow.dart';
import '../theme/forge_text.dart';
import '../forge_keys.dart';
import 'card_tile.dart' show ThumbnailImage;
import 'forge_chip.dart';
import 'printing_tile.dart' show ApplyAllButton;
import 'skeleton.dart';

/// Extensions acceptées pour un design (FT-077).
bool isDesignImage(String path) {
  final lower = path.toLowerCase();
  return lower.endsWith('.png') ||
      lower.endsWith('.jpg') ||
      lower.endsWith('.jpeg');
}

/// Étiquette « Perso » (FT-091 : `sf2` / `fg1`, maquette F) : à la place de
/// l'étiquette de cadre dans la bande, du code d'extension dans la grille.
class PersoLabel extends StatelessWidget {
  const PersoLabel({super.key});

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(color: c.sf2),
      child: Text(
        AppStrings.of(context).persoLabel,
        style: ForgeText.ui(11, color: c.fg1, weight: FontWeight.w700),
      ),
    );
  }
}

/// Tuile « Importer une image » en tête de la bande (maquette F) : mêmes
/// dimensions qu'une vignette, bordure en pointillé `bd`.
class ImportDesignTile extends StatefulWidget {
  const ImportDesignTile({
    super.key,
    required this.onTap,
    this.label,
    this.hint,
    this.width = 136,
    this.height = 190,
  });

  final VoidCallback onTap;

  /// `null` : « Importer une image » / son aide, dans la langue affichée.
  final String? label;
  final String? hint;
  final double width;
  final double height;

  @override
  State<ImportDesignTile> createState() => _ImportDesignTileState();
}

class _ImportDesignTileState extends State<ImportDesignTile> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: CustomPaint(
          foregroundPainter: DashedBorder(color: _hover ? c.fg1 : c.bd),
          child: Container(
            width: widget.width,
            height: widget.height,
            decoration: BoxDecoration(color: _hover ? c.hl : c.sf2),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 8,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: c.sf,
                    border: Border.all(color: c.bd),
                  ),
                  child: Icon(ForgeIcons.upload, size: 16, color: c.fg1),
                ),
                Text(
                  widget.label ?? AppStrings.of(context).importDesignLabel,
                  textAlign: TextAlign.center,
                  style: ForgeText.ui(
                    13,
                    color: c.fg1,
                    weight: FontWeight.w700,
                  ),
                ),
                Text(
                  widget.hint ?? AppStrings.of(context).importDesignHint,
                  textAlign: TextAlign.center,
                  style: ForgeText.ui(12, color: c.fg3),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Filet en tirets 4 / 4 d'un rectangle (FT-077, FT-099).
class DashedBorder extends CustomPainter {
  const DashedBorder({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final path = Path()..addRect((Offset.zero & size).deflate(.5));
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 8) {
        canvas.drawPath(metric.extractPath(d, d + 4), paint);
      }
    }
  }

  @override
  bool shouldRepaint(DashedBorder old) => old.color != color;
}

/// Un design de Mes designs dans la bande (maquette A4, F') : vignette,
/// étiquette « Perso », nom et dimensions mono.
class DesignTile extends StatefulWidget {
  const DesignTile({
    super.key,
    required this.design,
    required this.thumbnailImage,
    required this.onTap,
    this.selected = false,
    this.carried,
    this.tooltip,
    this.width = 136,
    this.height = 190,
  });

  final Design design;
  final ThumbnailImage thumbnailImage;
  final VoidCallback onTap;
  final bool selected;
  final int? carried;
  final String? tooltip;
  final double width;
  final double height;

  @override
  State<DesignTile> createState() => _DesignTileState();
}

class _DesignTileState extends State<DesignTile> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final d = widget.design;
    final ring = widget.selected || _hover;
    Widget tile = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: SizedBox(
          width: widget.width,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: [
              Container(
                height: widget.height,
                // FT-091 : l'anneau devient un filet en avant-plan (choisi ou
                // survolé : `fg1` 2 px ; sinon `bd`), la mise en page ne
                // bouge pas.
                foregroundDecoration: BoxDecoration(
                  border: ring
                      ? Border.all(color: c.fg1, width: 2)
                      : Border.all(color: c.bd),
                  borderRadius: BorderRadius.circular(ForgeRadius.card),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(ForgeRadius.card),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ColoredBox(color: c.sf2),
                      Image(
                        image: widget.thumbnailImage(Uri.file(d.frontPath)),
                        fit: BoxFit.cover,
                        frameBuilder: (context, child, frame, wasSync) =>
                            frame == null && !wasSync
                            ? const SkeletonBox(radius: ForgeRadius.none)
                            : child,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                      const Positioned(left: 6, bottom: 6, child: PersoLabel()),
                      if (widget.carried case final n?)
                        Positioned(
                          top: 6,
                          right: 6,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: c.sf,
                              border: Border.all(color: c.bd),
                              borderRadius: BorderRadius.circular(
                                ForgeRadius.pill,
                              ),
                            ),
                            child: Text(
                              '×$n',
                              style: ForgeText.mono(
                                12,
                                color: c.fg1,
                                weight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      if (widget.selected)
                        Positioned(
                          top: 6,
                          left: 6,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(color: c.fg1),
                            child: Text(
                              AppStrings.of(context).zoomSelectedLabel,
                              style: ForgeText.ui(
                                11,
                                color: c.bg,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Text(
                d.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ForgeText.ui(13, color: c.fg1),
              ),
              Transform.translate(
                offset: const Offset(0, -2),
                child: Text(
                  '${d.size}',
                  style: ForgeText.mono(12, color: c.fg4),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final tip = widget.tooltip;
    if (tip != null) {
      tile = Tooltip(
        message: tip,
        decoration: BoxDecoration(
          color: c.tip,
          boxShadow: ForgeShadow.ofColors(ForgeColors.of(context)),
        ),
        textStyle: ForgeText.ui(12, color: c.tipFg),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        child: tile,
      );
    }
    return tile;
  }
}

/// FT-099 (M1) : tuile « Importer une image » de la bande desktop. Tirets
/// 1 px `fg3` (`fg1` au survol), sans fond, icône + libellé gras dedans ;
/// l'aide « PNG ou JPEG, ou déposez-la ici » sous la tuile. [boxKey] : la
/// tuile 136 × 190 elle-même.
class BandImportTile extends StatefulWidget {
  const BandImportTile({
    super.key,
    this.boxKey,
    required this.onTap,
    this.hint,
  });

  final Key? boxKey;
  final VoidCallback onTap;

  /// Ligne sous le titre ; mobile (FT-102) : « Photos ou fichiers », sans
  /// glisser-déposer.
  /// `null` : l'aide d'« Importer une image », dans la langue affichée.
  final String? hint;

  @override
  State<BandImportTile> createState() => _BandImportTileState();
}

class _BandImportTileState extends State<BandImportTile> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return SizedBox(
      width: BandTileSize.of(context).width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          MouseRegion(
            cursor: SystemMouseCursors.click,
            onEnter: (_) => setState(() => _hover = true),
            onExit: (_) => setState(() => _hover = false),
            child: GestureDetector(
              key: widget.boxKey,
              behavior: HitTestBehavior.opaque,
              onTap: widget.onTap,
              child: CustomPaint(
                foregroundPainter: DashedBorder(color: _hover ? c.fg1 : c.fg3),
                child: SizedBox(
                  width: BandTileSize.of(context).width,
                  height: BandTileSize.of(context).height,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: 8,
                      children: [
                        Icon(ForgeIcons.upload, size: 20, color: c.fg1),
                        Text(
                          AppStrings.of(context).importDesignLabel,
                          textAlign: TextAlign.center,
                          style: ForgeText.ui(
                            ForgeSize.body,
                            color: c.fg1,
                            weight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              widget.hint ?? AppStrings.of(context).importDesignHint,
              style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
            ),
          ),
        ],
      ),
    );
  }
}

/// FT-099 (M1) : un design de Mes designs dans la bande desktop, comme une
/// impression (FT-098) : l'image nue, filet 2 `fg1` à 4 px si choisie ;
/// dessous le nom mono, « Sélectionnée » ou la taille, puis les puces
/// « Perso » et `×n`.
class BandDesignTile extends StatefulWidget {
  const BandDesignTile({
    super.key,
    required this.design,
    required this.thumbnailImage,
    required this.onTap,
    this.selected = false,
    this.carried,
    this.tooltip,
    this.applyAllLabel,
    this.onApplyAll,
  });

  final Design design;
  final ThumbnailImage thumbnailImage;
  final VoidCallback onTap;
  final bool selected;
  final int? carried;
  final String? tooltip;

  /// FT-123 : « Aux 4 » au survol ; `null` : rien.
  final String? applyAllLabel;
  final VoidCallback? onApplyAll;

  @override
  State<BandDesignTile> createState() => _BandDesignTileState();
}

class _BandDesignTileState extends State<BandDesignTile> {
  bool _hover = false;

  /// FT-128 (MA11) : appui au toucher en cours.
  bool _pressed = false;

  void _press(PointerEvent e, bool down) {
    if (e.kind != PointerDeviceKind.touch || _pressed == down) return;
    setState(() => _pressed = down);
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final reduced = ForgeMotion.reducedOf(context);
    final d = widget.design;
    final tileKey = CardKey('perso-${d.id}');
    final selected = widget.selected;
    final carried = widget.carried;
    final thumbnailImage = widget.thumbnailImage;
    Widget tile = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Listener(
        onPointerDown: (e) => _press(e, true),
        onPointerUp: (e) => _press(e, false),
        onPointerCancel: (e) => _press(e, false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: SizedBox(
            width: BandTileSize.of(context).width,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                TileHover(
                  hover: _hover,
                  pressed: _pressed,
                  radius: BorderRadius.circular(ForgeRadius.card),
                  liftKey: ForgeKeys.tileLift(tileKey),
                  shadowKey: ForgeKeys.tileShadow(tileKey),
                  pressKey: ForgeKeys.tilePress(tileKey),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      if (selected)
                        Positioned(
                          left: -4,
                          top: -4,
                          right: -4,
                          bottom: -4,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              border: Border.all(color: c.fg1, width: 2),
                              borderRadius: BorderRadius.circular(
                                ForgeRadius.card,
                              ),
                            ),
                          ),
                        ),
                      ClipRRect(
                        key: ForgeKeys.designImage(d.id),
                        borderRadius: BorderRadius.circular(ForgeRadius.card),
                        child: SizedBox(
                          width: BandTileSize.of(context).width,
                          height: BandTileSize.of(context).height,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              ColoredBox(color: c.sf2),
                              Image(
                                image: thumbnailImage(Uri.file(d.frontPath)),
                                fit: BoxFit.cover,
                                frameBuilder:
                                    (context, child, frame, wasSync) =>
                                        frame == null && !wasSync
                                        ? const SkeletonBox(
                                            radius: ForgeRadius.none,
                                          )
                                        : child,
                                errorBuilder: (_, _, _) =>
                                    const SizedBox.shrink(),
                              ),
                              if (widget.applyAllLabel case final label?
                                  when _hover && widget.onApplyAll != null)
                                Positioned(
                                  left: 6,
                                  bottom: 6,
                                  // FT-128 (MA11) : « Aux N » en fondu.
                                  child: FadeInOnMount(
                                    duration: ForgeMotion.pick(
                                      ForgeMotion.hover,
                                      reduced: reduced,
                                    ),
                                    child: ApplyAllButton(
                                      label: label,
                                      onPressed: widget.onApplyAll!,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    d.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ForgeText.mono(ForgeSize.caption, color: c.fg1),
                  ),
                ),
                if (selected)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 1,
                    ),
                    color: c.fg1,
                    child: Text(
                      AppStrings.of(context).zoomSelectedLabel,
                      maxLines: 1,
                      style: ForgeText.ui(
                        ForgeSize.caption,
                        color: c.bg,
                        weight: FontWeight.w700,
                      ),
                    ),
                  )
                else
                  Text(
                    '${d.size}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
                  ),
                Row(
                  spacing: 4,
                  children: [
                    Flexible(
                      child: ForgeChip(
                        AppStrings.of(context).persoLabel,
                        tone: ForgeChipTone.inv,
                      ),
                    ),
                    if (carried case final n?)
                      Flexible(child: ForgeChip('×$n')),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final tip = widget.tooltip;
    if (tip != null) {
      tile = Tooltip(
        message: tip,
        decoration: BoxDecoration(color: c.tip),
        textStyle: ForgeText.ui(ForgeSize.caption, color: c.tipFg),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        child: tile,
      );
    }
    return tile;
  }
}

/// Transforme un fichier déposé en chemin utilisable (EN-005 : sur le web,
/// le navigateur ne donne qu'une URL `blob:` — on range les octets) ;
/// `null` si le fichier ne peut pas être repris.
typedef DroppedFileResolver = Future<String?> Function(DropItem file);

/// Fournit, sous la page, la façon de reprendre un fichier déposé (EN-005 :
/// posé par la racine web). Sans portée, le chemin du fichier sert tel quel.
class DroppedFileScope extends InheritedWidget {
  const DroppedFileScope({
    super.key,
    required this.resolve,
    required super.child,
  });

  final DroppedFileResolver resolve;

  static DroppedFileResolver? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<DroppedFileScope>()?.resolve;

  @override
  bool updateShouldNotify(DroppedFileScope oldWidget) =>
      resolve != oldWidget.resolve;
}

/// Cible de dépôt d'une image (desktop, `desktop_drop`) : le premier fichier
/// PNG / JPEG va à [onImage] ; pendant le survol, [overlay] recouvre
/// l'enfant. Les autres fichiers sont ignorés.
class DesignDropTarget extends StatefulWidget {
  const DesignDropTarget({
    super.key,
    required this.child,
    required this.onImage,
    required this.overlay,
    this.dropKey,
  });

  /// Clé posée sur le `DropTarget` lui-même (tests).
  final Key? dropKey;
  final Widget child;
  final ValueChanged<String> onImage;
  final WidgetBuilder overlay;

  @override
  State<DesignDropTarget> createState() => _DesignDropTargetState();
}

class _DesignDropTargetState extends State<DesignDropTarget> {
  bool _over = false;

  @override
  Widget build(BuildContext context) => DropTarget(
    key: widget.dropKey,
    onDragEntered: (_) => setState(() => _over = true),
    onDragExited: (_) => setState(() => _over = false),
    onDragDone: (details) async {
      if (mounted) setState(() => _over = false);
      // EN-005 : l'extension se lit sur le nom (sur le web, le chemin est
      // une URL `blob:`).
      final resolve = DroppedFileScope.maybeOf(context);
      for (final file in details.files) {
        final name = file.name.isEmpty ? file.path : file.name;
        if (!isDesignImage(name)) continue;
        if (resolve == null) {
          widget.onImage(file.path);
          return;
        }
        final path = await resolve(file);
        if (path != null && mounted) widget.onImage(path);
        return;
      }
    },
    child: Stack(
      children: [
        widget.child,
        if (_over) Positioned.fill(child: widget.overlay(context)),
      ],
    ),
  );
}
