import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/mpc/mpc_crop.dart';

/// FT-138 AC-12 : le fond perdu d'une image MPC est coupé, une carte nue non.
void main() {
  test('an image with bleed is cut to the card', () {
    expect(MpcCrop.of(3264, 4440), const MpcCrop(149, 149, 2966, 4142));
    expect(MpcCrop.of(3288, 4488), const MpcCrop(151, 151, 2986, 4186));
    expect(MpcCrop.of(294, 400), const MpcCrop(13, 13, 268, 374));
  });

  test('a bare card is kept whole', () {
    expect(MpcCrop.of(1500, 2095), isNull);
    expect(MpcCrop.of(745, 1040), isNull);
  });

  test('the threshold sits between a card and a card with bleed', () {
    expect(MpcCrop.of(7255, 10000), isNull);
    expect(MpcCrop.of(7256, 10000), isNotNull);
  });
}
