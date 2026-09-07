import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/image_cache_naming.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';

void main() {
  test('AC-1 - Front, back, and name keys', () {
    expect(
      cacheFileName(const CardKey('c21-336'), FaceSide.front),
      'c21-336.png',
    );
    expect(
      cacheFileName(const CardKey('c21-336'), FaceSide.back),
      'c21-336-back.png',
    );
    expect(
      cacheFileName(const CardKey('name-Fire Ice'), FaceSide.front),
      'name-Fire_Ice.png',
    );
  });
}
