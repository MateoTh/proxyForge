import 'package:equatable/equatable.dart';

import 'models/design.dart';

/// Cadrage d'une image au format carte 63:88 (FT-077) : le plus grand
/// rectangle 63:88 centré, que l'on zoome (autour de son centre) et déplace,
/// toujours borné à l'image.
class CropFrame extends Equatable {
  const CropFrame._(this.image, this.rect, this.zoom, this._base);

  /// Rapport largeur / hauteur d'une carte.
  static const double ratio = 63 / 88;

  /// Écart toléré pour considérer une image déjà au format.
  static const double tolerance = 0.005;

  static const double maxZoom = 8;

  /// Sous cette largeur utile, l'image est signalée « petite » (≈ 240 ppp).
  static const int smallWidth = 600;

  /// Largeur conseillée (300 ppp) et hauteur correspondante.
  static const ImageSize recommended = ImageSize(744, 1039);

  factory CropFrame.initial(ImageSize image) {
    final w = image.width;
    final h = image.height;
    final CropRect rect;
    if (((w / h) - ratio).abs() / ratio <= tolerance) {
      rect = CropRect(left: 0, top: 0, width: w, height: h);
    } else if (w / h > ratio) {
      final width = (h * ratio).round();
      rect = CropRect(
        left: ((w - width) / 2).floor(),
        top: 0,
        width: width,
        height: h,
      );
    } else {
      final height = (w / ratio).round();
      rect = CropRect(
        left: 0,
        top: ((h - height) / 2).floor(),
        width: w,
        height: height,
      );
    }
    return CropFrame._(image, rect, 1, rect);
  }

  final ImageSize image;
  final CropRect rect;
  final double zoom;

  /// Rectangle à zoom 1, référence des zooms.
  final CropRect _base;

  /// Faux quand le rectangle est l'image entière.
  bool get needsCrop =>
      rect !=
      CropRect(left: 0, top: 0, width: image.width, height: image.height);

  /// Résolution à l'impression (63 mm de large).
  int get ppi => (rect.width / (63 / 25.4)).round();

  bool get isSmall => rect.width < smallWidth;

  CropFrame zoomed(double z) {
    final zoom = z.clamp(1.0, maxZoom);
    final width = (_base.width / zoom).round();
    final height = (_base.height / zoom).round();
    final cx = rect.left + rect.width / 2;
    final cy = rect.top + rect.height / 2;
    return CropFrame._(
      image,
      _bounded(
        (cx - width / 2).round(),
        (cy - height / 2).round(),
        width,
        height,
      ),
      zoom,
      _base,
    );
  }

  /// Déplace le cadre de ([dx], [dy]) pixels de l'image.
  CropFrame panned(int dx, int dy) => CropFrame._(
    image,
    _bounded(rect.left + dx, rect.top + dy, rect.width, rect.height),
    zoom,
    _base,
  );

  CropRect _bounded(int left, int top, int width, int height) => CropRect(
    left: left.clamp(0, image.width - width),
    top: top.clamp(0, image.height - height),
    width: width,
    height: height,
  );

  @override
  List<Object?> get props => [image, rect, zoom];
}
