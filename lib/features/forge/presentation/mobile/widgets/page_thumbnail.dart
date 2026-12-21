import '../../../../../l10n/app_strings.dart';

import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../domain/models/print_plan.dart';
import '../../../domain/ports/page_renderer.dart';
import '../../theme/forge_colors.dart';
import '../../theme/forge_radius.dart';
import '../../theme/forge_text.dart';
import '../../widgets/skeleton.dart';
import '../mobile_keys.dart';

/// Vignette d'une page du plan (maquette Terminé) : feuille 104 × 147
/// (147 × 104 en paysage), rayon `ForgeRadius.card`, fond `paper` (FT-091 :
/// la planche est du papier dans les deux thèmes), bordure `bd`, sans ombre ;
/// rendue par le [renderer] injecté (squelette en attendant), légende
/// « Recto n » / « Verso n ».
class PageThumbnail extends StatefulWidget {
  const PageThumbnail({
    super.key,
    required this.plan,
    required this.index,
    required this.renderer,
  });

  final PrintPlan plan;
  final int index;

  /// `null` : pas de rendu (squelette seul).
  final PageRenderer? renderer;

  static const double shortSide = 104;
  static const double longSide = 147;

  /// Rendu à 3× pour rester net sur les écrans denses.
  static const int renderScale = 3;

  @override
  State<PageThumbnail> createState() => _PageThumbnailState();
}

class _PageThumbnailState extends State<PageThumbnail> {
  Future<Uint8List>? _future;

  bool get _landscape =>
      widget.plan.grid.orientation == PageOrientation.landscape;

  double get _width =>
      _landscape ? PageThumbnail.longSide : PageThumbnail.shortSide;

  double get _height =>
      _landscape ? PageThumbnail.shortSide : PageThumbnail.longSide;

  @override
  void initState() {
    super.initState();
    _future = widget.renderer?.render(
      widget.plan,
      widget.index,
      widthPx: (_width * PageThumbnail.renderScale).round(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Column(
      key: MobileKeys.pageThumb(widget.index),
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        Container(
          width: _width,
          height: _height,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: c.paper,
            border: Border.all(color: c.bd),
            borderRadius: BorderRadius.circular(ForgeRadius.card),
          ),
          child: _future == null
              ? const SkeletonBox(radius: ForgeRadius.none)
              : FutureBuilder<Uint8List>(
                  future: _future,
                  builder: (context, snapshot) {
                    final bytes = snapshot.data;
                    if (bytes == null) {
                      return const SkeletonBox(radius: ForgeRadius.none);
                    }
                    return Image.memory(
                      bytes,
                      fit: BoxFit.fill,
                      gaplessPlayback: true,
                    );
                  },
                ),
        ),
        Text(
          AppStrings.of(context).pageLabel(widget.plan, widget.index),
          style: ForgeText.ui(11, color: c.fg4),
        ),
      ],
    );
  }
}
