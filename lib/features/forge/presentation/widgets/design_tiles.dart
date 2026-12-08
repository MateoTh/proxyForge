import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/material.dart';

import '../../domain/models/design.dart';
import '../formats.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';
import 'card_tile.dart' show ThumbnailImage;
import 'skeleton.dart';

/// Extensions acceptées pour un design (FT-077).
bool isDesignImage(String path) {
  final lower = path.toLowerCase();
  return lower.endsWith('.png') ||
      lower.endsWith('.jpg') ||
      lower.endsWith('.jpeg');
}

/// Étiquette « Perso » (`prbg` / `prt`, maquette F) : à la place de
/// l'étiquette de cadre dans la bande, du code d'extension dans la grille.
class PersoLabel extends StatelessWidget {
  const PersoLabel({super.key});

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: c.prbg,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        persoLabel,
        style: ForgeText.ui(11, color: c.prt, weight: FontWeight.w500),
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
    this.label = importDesignLabel,
    this.hint = importDesignHint,
    this.width = 136,
    this.height = 190,
  });

  final VoidCallback onTap;
  final String label;
  final String hint;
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
          foregroundPainter: _DashedBorder(color: _hover ? c.pr : c.bd),
          child: Container(
            width: widget.width,
            height: widget.height,
            decoration: BoxDecoration(
              color: _hover ? c.prbg : c.sf2,
              borderRadius: BorderRadius.circular(8),
            ),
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
                    border: Border.all(color: c.hl),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(ForgeIcons.upload, size: 16, color: c.prt),
                ),
                Text(
                  widget.label,
                  textAlign: TextAlign.center,
                  style: ForgeText.ui(
                    13,
                    color: c.fg1,
                    weight: FontWeight.w500,
                  ),
                ),
                Text(
                  widget.hint,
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

class _DashedBorder extends CustomPainter {
  const _DashedBorder({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          const Radius.circular(8),
        ).deflate(.5),
      );
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 8) {
        canvas.drawPath(metric.extractPath(d, d + 4), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorder old) => old.color != color;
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
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: ring ? c.pr : c.hl,
                      spreadRadius: ring ? 2 : 1,
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ColoredBox(color: c.hl),
                      Image(
                        image: widget.thumbnailImage(Uri.file(d.frontPath)),
                        fit: BoxFit.cover,
                        frameBuilder: (context, child, frame, wasSync) =>
                            frame == null && !wasSync
                            ? const SkeletonBox(radius: 0)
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
                              border: Border.all(color: c.hl),
                              borderRadius: BorderRadius.circular(6),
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
                            decoration: BoxDecoration(
                              color: c.pr,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Sélectionnée',
                              style: ForgeText.ui(
                                11,
                                color: Colors.white,
                                weight: FontWeight.w600,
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
          borderRadius: BorderRadius.circular(6),
        ),
        textStyle: ForgeText.ui(12, color: c.tipFg),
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
