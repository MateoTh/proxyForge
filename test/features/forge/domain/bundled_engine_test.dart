import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/bundled_engine.dart';
import 'package:proxyforge/features/forge/domain/models/host_os.dart';

void main() {
  group('bundledEngine (FT-031)', () {
    test('AC-1 - macOS: Helpers binary and Resources/engine/models', () {
      expect(
        bundledEngine(
          HostOs.macos,
          '/Applications/proxyforge.app/Contents/MacOS/proxyforge',
        ),
        const EngineLocation(
          binaryPath: '/Applications/proxyforge.app/Contents/Helpers/realesrgan-ncnn-vulkan',
          modelsDir:
              '/Applications/proxyforge.app/Contents/Resources/engine/models',
        ),
      );
    });

    test('AC-1 - Windows: engine folder next to the exe', () {
      expect(
        bundledEngine(
          HostOs.windows,
          r'C:\Program Files\proxyforge\proxyforge.exe',
        ),
        const EngineLocation(
          binaryPath:
              r'C:\Program Files\proxyforge\engine\realesrgan-ncnn-vulkan.exe',
          modelsDir: r'C:\Program Files\proxyforge\engine\models',
        ),
      );
    });

    test('AC-1 - Linux and a macOS path outside a bundle give null', () {
      expect(bundledEngine(HostOs.linux, '/usr/bin/proxyforge'), isNull);
      expect(bundledEngine(HostOs.macos, '/Users/me/proxyforge'), isNull);
    });
  });
}
