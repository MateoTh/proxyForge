import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/crop_frame.dart';
import 'package:proxyforge/features/forge/domain/models/design.dart';

void main() {
  group('FT-077 AC-3 CropFrame', () {
    test('a landscape image is cropped to 63:88, centered', () {
      final f = CropFrame.initial(const ImageSize(1200, 900));
      expect(
        f.rect,
        const CropRect(left: 278, top: 0, width: 644, height: 900),
      );
      expect(f.needsCrop, isTrue);
      expect(f.ppi, 260);
      // 260 ppp : correct (maquette A2) ; « petite » sous 600 px de large.
      expect(f.isSmall, isFalse);
    });

    test('a 63:88 image is taken whole, nothing to crop', () {
      final f = CropFrame.initial(const ImageSize(2480, 3464));
      expect(
        f.rect,
        const CropRect(left: 0, top: 0, width: 2480, height: 3464),
      );
      expect(f.needsCrop, isFalse);
      expect(f.ppi, 1000);
      expect(f.isSmall, isFalse);
    });

    test('a tall image is cropped in height', () {
      final f = CropFrame.initial(const ImageSize(1000, 2000));
      expect(f.rect.width, 1000);
      expect(f.rect.height, 1397);
      expect(f.rect.top, 301);
      expect(f.needsCrop, isTrue);
    });

    test('a small image is flagged, never refused', () {
      final f = CropFrame.initial(const ImageSize(500, 700));
      expect(f.ppi, 202);
      expect(f.isSmall, isTrue);
      expect(f.rect.width, 500);
      expect(CropFrame.initial(const ImageSize(599, 836)).isSmall, isTrue);
      expect(CropFrame.initial(const ImageSize(600, 838)).isSmall, isFalse);
    });

    test('zoom shrinks the frame around its center and stays >= 1', () {
      final f = CropFrame.initial(const ImageSize(1200, 900));
      final z = f.zoomed(2);
      expect(z.zoom, 2);
      expect(z.rect.width, 322);
      expect(z.rect.height, 450);
      expect(z.rect.left + z.rect.width / 2, closeTo(600, 1));
      expect(z.rect.top + z.rect.height / 2, closeTo(450, 1));
      expect(f.zoomed(0.5).rect, f.rect);
      expect(f.zoomed(100).zoom, CropFrame.maxZoom);
    });

    test('panning is bounded to the image', () {
      final f = CropFrame.initial(const ImageSize(1200, 900));
      expect(f.panned(-1000, 0).rect.left, 0);
      expect(f.panned(1000, 0).rect.left, 1200 - 644);
      expect(f.panned(0, 50).rect.top, 0);
      final z = f.zoomed(2).panned(0, 1000);
      expect(z.rect.top + z.rect.height, 900);
    });

    test('ppi follows the frame width after zoom', () {
      final f = CropFrame.initial(const ImageSize(2480, 3464)).zoomed(2);
      expect(f.ppi, 500);
      expect(f.needsCrop, isTrue);
    });
  });
}
