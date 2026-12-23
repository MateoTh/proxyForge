import 'package:equatable/equatable.dart';

/// Le cadre de la carte dans une image MPC (FT-138, Q5) : ces images portent
/// 3,175 mm (1/8 de pouce) de fond perdu par côté, soit 69,35 × 94,35 mm pour
/// une carte de 63 × 88. Coupées, elles suivent le chemin de toute carte, et
/// FT-131 leur rend le fond perdu réglé.
class MpcCrop extends Equatable {
  const MpcCrop(this.x, this.y, this.width, this.height);

  static const double _bleedMm = 3.175;
  static const double _widthMm = 63 + 2 * _bleedMm;
  static const double _heightMm = 88 + 2 * _bleedMm;

  /// À mi-chemin entre une carte nue (0,716) et une carte avec fond perdu
  /// (0,735).
  static const double threshold = 0.7255;

  final int x;
  final int y;
  final int width;
  final int height;

  /// `null` : l'image est déjà au format de la carte, on la garde entière.
  static MpcCrop? of(int width, int height) {
    if (width / height <= threshold) return null;
    final x = (width * _bleedMm / _widthMm).round();
    final y = (height * _bleedMm / _heightMm).round();
    return MpcCrop(x, y, width - 2 * x, height - 2 * y);
  }

  @override
  List<Object?> get props => [x, y, width, height];
}
