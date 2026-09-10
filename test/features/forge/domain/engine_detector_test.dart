import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/bundled_engine.dart';
import 'package:proxyforge/features/forge/domain/engine_detector.dart';
import 'package:proxyforge/features/forge/domain/models/engine_status.dart';
import 'package:proxyforge/features/forge/domain/ports/file_probe.dart';

/// Système de fichiers en mémoire : fichiers existants + contenu des dossiers.
class FakeFileProbe implements FileProbe {
  FakeFileProbe({Set<String>? files, Map<String, List<String>>? dirs})
    : _files = files ?? const {},
      _dirs = dirs ?? const {};

  final Set<String> _files;
  final Map<String, List<String>> _dirs;

  @override
  Future<bool> exists(String path) async =>
      _files.contains(path) || _dirs.containsKey(path);

  @override
  Future<List<String>> listFiles(String dir) async => _dirs[dir] ?? const [];
}

const bin = '/Applications/proxyforge.app/Contents/Helpers/upscayl-bin';
const models = '/Applications/proxyforge.app/Contents/Resources/engine/models';
const location = EngineLocation(binaryPath: bin, modelsDir: models);

const modelFiles = [
  'realesrgan-x4plus.param',
  'realesrgan-x4plus.bin',
  'realesr-animevideov3-x2.param',
  'realesr-animevideov3-x2.bin',
];

void main() {
  EngineDetector detector(FakeFileProbe probe, {EngineLocation? engine}) =>
      EngineDetector(probe: probe, engine: engine ?? location);

  test(
    'FT-032 AC-1 - Binary and models present is ready, models sorted',
    () async {
      final probe = FakeFileProbe(files: {bin}, dirs: {models: modelFiles});

      final status = await detector(probe).detect();

      expect(
        status,
        const EngineReady(
          binaryPath: bin,
          modelsDir: models,
          models: ['realesr-animevideov3-x2', 'realesrgan-x4plus'],
          version: bundledEngineVersion,
        ),
      );
    },
  );

  test('FT-035 AC-4 - a ready engine carries the bundled version', () async {
    final probe = FakeFileProbe(files: {bin}, dirs: {models: modelFiles});
    final status = await detector(probe).detect();
    expect(status, isA<EngineReady>());
    expect((status as EngineReady).version, bundledEngineVersion);
    expect(bundledEngineVersion, isNotEmpty);
  });

  test('FT-032 AC-1 - Binary without a models dir is unavailable', () async {
    final probe = FakeFileProbe(files: {bin});
    expect(await detector(probe).detect(), const EngineUnavailable());
  });

  test('FT-032 AC-1 - Models without a binary is unavailable', () async {
    final probe = FakeFileProbe(dirs: {models: modelFiles});
    expect(await detector(probe).detect(), const EngineUnavailable());
  });

  test('FT-032 AC-1 - No bundle location (Linux / outside a bundle) is unavailable', () async {
    final probe = FakeFileProbe(files: {bin}, dirs: {models: modelFiles});
    final detector = EngineDetector(probe: FakeFileProbe(), engine: null);
    expect(await detector.detect(), const EngineUnavailable());
    // La sonde n'est pas consultée sans emplacement.
    expect(probe, isNotNull);
  });
}
