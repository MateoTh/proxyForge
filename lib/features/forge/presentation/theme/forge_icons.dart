import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Jeu d'icônes de la maquette (traits Lucide 1.5 px). Substitut : Material
/// outlined, mappé ici pour être remplaçable en un seul fichier.
abstract final class ForgeIcons {
  static const IconData check = Icons.check;
  static const IconData copy = Icons.content_copy_outlined;
  // FT-106 : Terminé sur le web.
  static const IconData download = Icons.file_download_outlined;
  static const IconData openTab = Icons.open_in_new;
  static const IconData checkCircle = Icons.check_circle_outline;
  static const IconData circle = Icons.circle_outlined;
  static const IconData alert = Icons.warning_amber_rounded;
  static const IconData x = Icons.close;
  static const IconData chevDown = Icons.expand_more;
  static const IconData chevUp = Icons.expand_less;
  static const IconData gear = Icons.settings_outlined;
  static const IconData fileText = Icons.description_outlined;
  static const IconData fileUp = Icons.upload_file_outlined;
  static const IconData pkg = Icons.inventory_2_outlined;
  static const IconData info = Icons.info_outline;
  static const IconData trash = Icons.delete_outline;
  static const IconData circleX = Icons.highlight_off;
  static const IconData folder = Icons.folder_outlined;
  static const IconData hammer = Icons.hardware_outlined;
  static const IconData grid = Icons.grid_view_outlined;
  static const IconData dfc = Icons.flip_outlined;
  static const IconData printer = Icons.print_outlined;
  static const IconData image = Icons.image_outlined;
  static const IconData card = Icons.crop_portrait_outlined;
  static const IconData slash = Icons.block;

  // FT-084 : voir une carte en grand.
  static const IconData max = Icons.open_in_full;
  static const IconData layers = Icons.layers_outlined;
  static const IconData chevLeft = Icons.chevron_left;
  static const IconData chevRight = Icons.chevron_right;

  // FT-065 : compteur et regroupement.
  static const IconData minus = Icons.remove;
  static const IconData plus = Icons.add;
  // FT-077 : Mes designs.
  static const IconData upload = Icons.file_upload_outlined;
  static const IconData images = Icons.photo_library_outlined;
  static const IconData imageOff = Icons.image_not_supported_outlined;
  static const IconData undo = Icons.undo;
  static const IconData more = Icons.more_horiz;
  static const IconData pencil = Icons.edit_outlined;
  static const IconData refresh = Icons.refresh;
  static const IconData merge = Icons.call_merge;

  // FT-089 : accueil web.
  static const IconData sparkles = Icons.auto_awesome_outlined;
  static const IconData scissors = Icons.content_cut;
  static const IconData shield = Icons.shield_outlined;
  static const IconData languages = Icons.translate;
  static const IconData file = Icons.insert_drive_file_outlined;

  /// FT-124 : ligne de filtres, recherche dans une liste.
  static const IconData filter = Icons.filter_list;
  static const IconData search = Icons.search;
}

/// Arc « loader » de la maquette (3/4 de cercle, trait 1.5), en rotation.
class SpinningLoader extends StatefulWidget {
  const SpinningLoader({super.key, required this.size, required this.color});

  final double size;
  final Color color;

  @override
  State<SpinningLoader> createState() => _SpinningLoaderState();
}

class _SpinningLoaderState extends State<SpinningLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: _controller,
      child: CustomPaint(
        size: Size.square(widget.size),
        painter: _ArcPainter(widget.color),
      ),
    );
  }
}

class _ArcPainter extends CustomPainter {
  const _ArcPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 1.5 / 20
      ..strokeCap = StrokeCap.round;
    final rect = Rect.fromLTWH(1.5, 1.5, size.width - 3, size.height - 3);
    canvas.drawArc(rect, -math.pi / 2, 3 * math.pi / 2, false, paint);
  }

  @override
  bool shouldRepaint(_ArcPainter oldDelegate) => oldDelegate.color != color;
}
