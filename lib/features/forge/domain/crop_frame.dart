import 'package:equatable/equatable.dart';

import 'game/card_format.dart';
import 'models/design.dart';

/// Cadrage d'une image au format de la carte (FT-077 ; EN-006 : celui du
/// jeu, 63:88 pour Magic) : le plus grand rectangle à ce format, centré,
/// que l'on zoome (autour de son centre) et déplace, toujours borné à
/// l'image.
class CropFrame extends Equatable {
  const CropFrame._(this.image, this.rect, this.zoom, this._base, this.format);

  /// Écart toléré pour considérer une image déjà au format.
  static const double tolerance = 0.005;

  static const double maxZoom = 8;

  /// Sous cette largeur utile, l'image est signalée « petite » (≈ 240 ppp).
  static const int smallWidth = 600;

  /// Largeur conseillée (300 ppp) et hauteur correspondante, au format de
  /// la carte ; Magic : 744 × 1039.
  ImageSize get recommended => ImageSize(
    (format.widthMm * 300 / 25.4).round(),
    (format.heightMm * 300 / 25.4).round(),
  );

  factory CropFrame.initial(
    ImageSize image, {
    CardFormat format = CardFormat.magic,
  }) {
    final ratio = format.aspectRatio;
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
    return CropFrame._(image, rect, 1, rect, format);
  }

  final ImageSize image;
  final CropRect rect;
  final double zoom;

  /// Rectangle à zoom 1, référence des zooms.
  final CropRect _base;

  /// Format de la carte à cadrer (EN-006).
  final CardFormat format;

  /// Largeur sur hauteur du cadre.
  double get ratio => format.aspectRatio;

  /// Faux quand le rectangle est l'image entière.
  bool get needsCrop =>
      rect !=
      CropRect(left: 0, top: 0, width: image.width, height: image.height);

  /// Résolution à l'impression (largeur de la carte).
  int get ppi => (rect.width / (format.widthMm / 25.4)).round();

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
      format,
    );
  }

  /// Déplace le cadre de ([dx], [dy]) pixels de l'image.
  CropFrame panned(int dx, int dy) => CropFrame._(
    image,
    _bounded(rect.left + dx, rect.top + dy, rect.width, rect.height),
    zoom,
    _base,
    format,
  );

  CropRect _bounded(int left, int top, int width, int height) => CropRect(
    left: left.clamp(0, image.width - width),
    top: top.clamp(0, image.height - height),
    width: width,
    height: height,
  );

  @override
  List<Object?> get props => [image, rect, zoom, format];
}
