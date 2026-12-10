import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../domain/models/border_color.dart';
import '../domain/ports/edge_color_sampler.dart';

/// Lit la couleur de bordure sur l'image (FT-112) : chaque pixel opaque de
/// deux bandes verticales, à gauche et à droite, de 0,2 % à 1,2 % de la
/// largeur depuis le bord et sur le tiers central de la hauteur (loin des
/// coins arrondis), vote pour la couleur de [BorderColor] la plus proche ; la
/// majorité l'emporte. Les images TCGdex sont rognées au ras de la carte, il
/// ne reste parfois que quelques pixels de bordure, que l'illustration
/// voisine tirerait vers une autre teinte en moyenne : c'est ce bord, celui
/// qui sera imprimé, que le fond perdu prolonge.
class ImageEdgeSampler implements EdgeColorSampler {
  const ImageEdgeSampler({
    required this.read,
    this.palette = BorderColor.cardBorders,
  });

  final Future<List<int>> Function(String path) read;

  /// Les couleurs entre lesquelles les pixels votent (FT-118 : noir ou
  /// gris-bleu pour Yu-Gi-Oh! sur le web).
  final List<BorderColor> palette;

  @override
  Future<BorderColor?> sample(String path) async {
    img.Image? image;
    try {
      image = img.decodeImage(await _bytes(path));
    } on Object {
      return null;
    }
    if (image == null || image.width < 20 || image.height < 20) return null;
    final from = (image.width * 0.002).floor();
    final to = (image.width * 0.012).ceil().clamp(from + 1, image.width ~/ 2);
    final top = image.height ~/ 3;
    final bottom = image.height * 2 ~/ 3;
    final votes = <BorderColor, int>{};
    for (var y = top; y < bottom; y++) {
      for (var dx = from; dx < to; dx++) {
        for (final x in [dx, image.width - 1 - dx]) {
          final p = image.getPixel(x, y);
          final max = p.maxChannelValue;
          if (p.a < 128 * max / 255) continue;
          int c(num v) => (v * 255 / max).round();
          final color = BorderColor.nearest(
            c(p.r) << 16 | c(p.g) << 8 | c(p.b),
            palette: palette,
          );
          votes[color] = (votes[color] ?? 0) + 1;
        }
      }
    }
    if (votes.isEmpty) return null;
    return votes.entries.reduce((a, b) => b.value > a.value ? b : a).key;
  }

  Future<Uint8List> _bytes(String path) async {
    final bytes = await read(path);
    return bytes is Uint8List ? bytes : Uint8List.fromList(bytes);
  }
}
