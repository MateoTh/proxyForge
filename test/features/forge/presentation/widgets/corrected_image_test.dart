import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:proxyforge/features/forge/domain/color_correction.dart';
import 'package:proxyforge/features/forge/presentation/widgets/corrected_image.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<(int, int, int)> firstPixel(ImageProvider provider) async {
    final completer = await Future.sync(() {
      final stream = provider.resolve(ImageConfiguration.empty);
      final done = Completer<ui.Image>();
      stream.addListener(
        ImageStreamListener(
          (info, _) => done.complete(info.image),
          onError: done.completeError,
        ),
      );
      return done.future;
    });
    final data = await completer.toByteData(
      format: ui.ImageByteFormat.rawStraightRgba,
    );
    final b = data!.buffer.asUint8List();
    return (b[0], b[1], b[2]);
  }

  test(
    'FT-060 AC-6 - The "Après" thumbnail goes through the correction',
    () async {
      final png = img.encodePng(
        img.Image(width: 2, height: 2)..clear(img.ColorRgb8(160, 100, 80)),
      );
      final source = MemoryImage(png);
      expect(await firstPixel(source), (160, 100, 80));
      expect(
        await firstPixel(CorrectedImage(source, ColorPreset.vivid.fixed!)),
        (176, 112, 89),
      );
      expect(
        await firstPixel(CorrectedImage(source, ColorCorrection.neutral)),
        (160, 100, 80),
      );
    },
  );

  test('Equality follows the source and the correction', () {
    final a = MemoryImage(img.encodePng(img.Image(width: 1, height: 1)));
    expect(
      CorrectedImage(a, ColorPreset.vivid.fixed!),
      CorrectedImage(a, ColorPreset.vivid.fixed!),
    );
    expect(
      CorrectedImage(a, ColorPreset.vivid.fixed!),
      isNot(CorrectedImage(a, ColorPreset.bright.fixed!)),
    );
  });
}
