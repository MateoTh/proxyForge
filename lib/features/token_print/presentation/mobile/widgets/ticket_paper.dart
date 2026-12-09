import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../forge/presentation/theme/forge_colors.dart';

/// Le ticket thermique tel qu'il sortira (FT-071, maquette rangées 4, 5 et
/// 10) : papier `#FFFFFF`, filet `bd` (FT-091 : l'anneau devient une
/// bordure, pas d'ombre hors des éléments flottants), image PNG du ticket
/// réel affichée **sans lissage** ni retouche. [child] remplace l'image
/// (chargement, échec).
class TicketPaper extends StatelessWidget {
  const TicketPaper({
    super.key,
    required this.width,
    this.png,
    this.aspectRatio = 384 / 536,
    this.child,
    this.subtle = false,
  });

  final double width;
  final Uint8List? png;
  final double aspectRatio;
  final Widget? child;

  /// Vignette de la série. FT-091 : sans ombre, le rendu est le même que
  /// le ticket plein ; gardé pour l'API.
  final bool subtle;

  @override
  Widget build(BuildContext context) {
    final png = this.png;
    return SizedBox(
      width: width,
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            border: Border.all(color: ForgeColors.of(context).bd),
          ),
          child: ColoredBox(
            // FT-091 : le ticket thermique est du papier blanc réel
            // (`#FFFFFF`), distinct du token `paper` de la planche.
            color: Colors.white,
            child:
                child ??
                (png == null
                    ? const SizedBox.expand()
                    : Image.memory(
                        png,
                        fit: BoxFit.fill,
                        filterQuality: FilterQuality.none,
                        gaplessPlayback: true,
                      )),
          ),
        ),
      ),
    );
  }
}
