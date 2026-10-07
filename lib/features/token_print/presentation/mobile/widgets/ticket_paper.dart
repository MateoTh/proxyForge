import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Le ticket thermique tel qu'il sortira (FT-071, maquette rangées 4, 5 et
/// 10) : papier `#FFFFFF`, ombre légère, image PNG du ticket réel affichée
/// **sans lissage** ni retouche. [child] remplace l'image (chargement,
/// échec).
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

  /// Ombre réduite des vignettes de la série.
  final bool subtle;

  @override
  Widget build(BuildContext context) {
    final png = this.png;
    return SizedBox(
      width: width,
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: subtle
                ? const [
                    BoxShadow(color: Color(0x1A191E25), spreadRadius: 1),
                    BoxShadow(
                      color: Color(0x1F191E25),
                      offset: Offset(0, 1),
                      blurRadius: 3,
                    ),
                  ]
                : const [
                    BoxShadow(color: Color(0x0F191E25), spreadRadius: 1),
                    BoxShadow(
                      color: Color(0x14191E25),
                      offset: Offset(0, 2),
                      blurRadius: 4,
                    ),
                    BoxShadow(
                      color: Color(0x1F191E25),
                      offset: Offset(0, 8),
                      blurRadius: 20,
                    ),
                  ],
          ),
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
    );
  }
}
