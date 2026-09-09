import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/bundled_engine.dart';
import 'package:proxyforge/features/forge/domain/models/host_os.dart';
import 'package:proxyforge/features/forge/domain/models/upscayl_status.dart';
import 'package:proxyforge/features/forge/domain/ports/file_probe.dart';
import 'package:proxyforge/features/forge/domain/upscayl_resolver.dart';

/// Système de fichiers en mémoire : fichiers existants + contenu des dossiers.
class FakeFileProbe implements FileProbe {
  FakeFileProbe({this._files = const {}, this._dirs = const {}});

  final Set<String> _files;
  final Map<String, List<String>> _dirs;

  @override
  Future<bool> exists(String path) async =>
      _files.contains(path) || _dirs.containsKey(path);

  @override
  Future<List<String>> listFiles(String dir) async => _dirs[dir] ?? const [];
}

const realModels = [
  'digital-art-4x.param',
  'digital-art-4x.bin',
  'high-fidelity-4x.param',
  'high-fidelity-4x.bin',
  'remacri-4x.param',
  'remacri-4x.bin',
  'ultramix-balanced-4x.param',
  'ultramix-balanced-4x.bin',
  'ultrasharp-4x.param',
  'ultrasharp-4x.bin',
  'upscayl-lite-4x.param',
  'upscayl-lite-4x.bin',
  'upscayl-standard-4x.param',
  'upscayl-standard-4x.bin',
];

const realModelNames = [
  'digital-art-4x',
  'high-fidelity-4x',
  'remacri-4x',
  'ultramix-balanced-4x',
  'ultrasharp-4x',
  'upscayl-lite-4x',
  'upscayl-standard-4x',
];

const macBin = '/Applications/Upscayl.app/Contents/Resources/bin/upscayl-bin';
const macModels = '/Applications/Upscayl.app/Contents/Resources/models';

UpscaylResolver mac(
  FileProbe probe, {
  Map<String, String>? env,
  EngineLocation? bundled,
}) => UpscaylResolver(
  probe: probe,
  os: HostOs.macos,
  environment: env ?? const {'HOME': '/Users/me', 'PATH': '/usr/bin:/bin'},
  bundled: bundled,
);

const bundledBin =
    '/Applications/proxyforge.app/Contents/Helpers/realesrgan-ncnn-vulkan';
const bundledModels =
    '/Applications/proxyforge.app/Contents/Resources/engine/models';
const bundledLocation = EngineLocation(
  binaryPath: bundledBin,
  modelsDir: bundledModels,
);
const bundledModelFiles = [
  'realesrgan-x4plus.param',
  'realesrgan-x4plus.bin',
  'realesrgan-x4plus-anime.param',
  'realesrgan-x4plus-anime.bin',
  'realesr-animevideov3-x2.param',
  'realesr-animevideov3-x2.bin',
];

void main() {
  group('UpscaylResolver — macOS', () {
    test('AC-1 - Standard macOS install', () async {
      final probe = FakeFileProbe(
        files: {macBin},
        dirs: {macModels: realModels},
      );

      final status = await mac(probe).detect();

      expect(
        status,
        const UpscaylDetected(
          path: '/Applications/Upscayl.app',
          binaryPath: macBin,
          modelsDir: macModels,
          models: realModelNames,
        ),
      );
    });

    test('AC-1 - asar variant under ~/Applications', () async {
      const app = '/Users/me/Applications/Upscayl.app';
      const bin =
          '$app/Contents/Resources/app.asar.unpacked/resources/mac/bin/upscayl-bin';
      const models =
          '$app/Contents/Resources/app.asar.unpacked/resources/mac/models';
      final probe = FakeFileProbe(
        files: {bin},
        dirs: {
          models: ['x.param'],
        },
      );

      final status = await mac(probe).detect();

      expect(
        status,
        const UpscaylDetected(
          path: app,
          binaryPath: bin,
          modelsDir: models,
          models: ['x'],
        ),
      );
    });

    test(
      'AC-4 - Binary without models dir is skipped, PATH binary wins',
      () async {
        final probe = FakeFileProbe(
          files: {macBin, '/opt/homebrew/bin/upscayl-bin'},
          dirs: {
            '/opt/homebrew/bin/models': ['m.param'],
          },
        );

        final status = await mac(
          probe,
          env: const {
            'HOME': '/Users/me',
            'PATH': '/usr/bin:/opt/homebrew/bin',
          },
        ).detect();

        expect(
          status,
          const UpscaylDetected(
            path: '/opt/homebrew/bin/upscayl-bin',
            binaryPath: '/opt/homebrew/bin/upscayl-bin',
            modelsDir: '/opt/homebrew/bin/models',
            models: ['m'],
          ),
        );
      },
    );

    test('AC-4 - Empty models dir is still detected, with no models', () async {
      final probe = FakeFileProbe(files: {macBin}, dirs: {macModels: const []});

      final status = await mac(probe).detect();

      expect(
        status,
        isA<UpscaylDetected>().having((d) => d.models, 'models', isEmpty),
      );
    });

    test('AC-4 - Only .param files count, sorted', () async {
      final probe = FakeFileProbe(
        files: {macBin},
        dirs: {
          macModels: ['foo.param', 'foo.bin', 'README.md', 'bar.param'],
        },
      );

      final status = await mac(probe).detect();

      expect((status as UpscaylDetected).models, ['bar', 'foo']);
    });
  });

  group('UpscaylResolver — Windows', () {
    const env = {
      'PROGRAMFILES': r'C:\Program Files',
      'LOCALAPPDATA': r'C:\Users\me\AppData\Local',
      'PATH': r'C:\Windows\system32;C:\Windows',
    };
    UpscaylResolver win(FileProbe probe) =>
        UpscaylResolver(probe: probe, os: HostOs.windows, environment: env);

    test('AC-2 - Program Files install', () async {
      const bin = r'C:\Program Files\Upscayl\resources\bin\upscayl-bin.exe';
      const models = r'C:\Program Files\Upscayl\resources\models';
      final probe = FakeFileProbe(
        files: {bin},
        dirs: {
          models: ['a.param'],
        },
      );

      final status = await win(probe).detect();

      expect(
        status,
        const UpscaylDetected(
          path: r'C:\Program Files\Upscayl',
          binaryPath: bin,
          modelsDir: models,
          models: ['a'],
        ),
      );
    });

    test('AC-2 - LOCALAPPDATA fallback', () async {
      const bin =
          r'C:\Users\me\AppData\Local\Programs\Upscayl\resources\bin\upscayl-bin.exe';
      const models =
          r'C:\Users\me\AppData\Local\Programs\Upscayl\resources\models';
      final probe = FakeFileProbe(
        files: {bin},
        dirs: {
          models: ['a.param'],
        },
      );

      final status = await win(probe).detect();

      expect(
        (status as UpscaylDetected).path,
        r'C:\Users\me\AppData\Local\Programs\Upscayl',
      );
    });

    test('AC-3 - PATH fallback uses .exe on Windows', () async {
      const bin = r'C:\Tools\realesrgan-ncnn-vulkan.exe';
      final probe = FakeFileProbe(
        files: {bin},
        dirs: {
          r'C:\Tools\models': ['a.param'],
        },
      );

      final status = await UpscaylResolver(
        probe: probe,
        os: HostOs.windows,
        environment: {...env, 'PATH': r'C:\Windows;C:\Tools'},
      ).detect();

      expect((status as UpscaylDetected).binaryPath, bin);
    });
  });

  group('UpscaylResolver — PATH et absence', () {
    test(
      'AC-3 - Linux only looks at PATH, realesrgan-ncnn-vulkan accepted',
      () async {
        const bin = '/opt/homebrew/bin/realesrgan-ncnn-vulkan';
        final probe = FakeFileProbe(
          files: {bin},
          dirs: {
            '/opt/homebrew/bin/models': ['a.param'],
          },
        );

        final status = await UpscaylResolver(
          probe: probe,
          os: HostOs.linux,
          environment: const {'PATH': '/usr/bin:/opt/homebrew/bin'},
        ).detect();

        expect(
          status,
          const UpscaylDetected(
            path: bin,
            binaryPath: bin,
            modelsDir: '/opt/homebrew/bin/models',
            models: ['a'],
          ),
        );
      },
    );

    test('AC-3 - Nothing anywhere is missing', () async {
      expect(await mac(FakeFileProbe()).detect(), const UpscaylMissing());
    });
  });

  group('UpscaylResolver — override', () {
    test('AC-5 - An .app override is resolved inside the bundle', () async {
      const app = '/Volumes/Apps/Upscayl.app';
      const bin = '$app/Contents/Resources/bin/upscayl-bin';
      const models = '$app/Contents/Resources/models';
      final probe = FakeFileProbe(
        files: {bin},
        dirs: {
          models: ['a.param'],
        },
      );

      final status = await mac(probe).detect(override: app);

      expect(
        status,
        const UpscaylDetected(
          path: app,
          binaryPath: bin,
          modelsDir: models,
          models: ['a'],
        ),
      );
    });

    test('AC-5 - A binary override uses the parent/../models rule', () async {
      const bin = '/opt/tools/bin/upscayl-bin';
      final probe = FakeFileProbe(
        files: {bin},
        dirs: {
          '/opt/tools/models': ['a.param'],
        },
      );

      final status = await mac(probe).detect(override: bin);

      expect(
        status,
        const UpscaylDetected(
          path: bin,
          binaryPath: bin,
          modelsDir: '/opt/tools/models',
          models: ['a'],
        ),
      );
    });

    test(
      'AC-5 - A binary override falls back to the sibling models dir',
      () async {
        const bin = '/opt/tools/upscayl-bin';
        final probe = FakeFileProbe(
          files: {bin},
          dirs: {
            '/opt/tools/models': ['a.param'],
          },
        );

        final status = await mac(probe).detect(override: bin);

        expect((status as UpscaylDetected).modelsDir, '/opt/tools/models');
      },
    );

    test(
      'AC-5 - An invalid override is missing, no silent auto fallback',
      () async {
        final probe = FakeFileProbe(
          files: {macBin},
          dirs: {macModels: realModels},
        );

        final status = await mac(probe)
            .detect(override: '/nowhere/Upscayl.app');

        expect(status, const UpscaylMissing());
      },
    );
  });

  group('UpscaylResolver — moteur embarqué (FT-031)', () {
    test('AC-2 - The bundled engine comes first, flagged bundled', () async {
      final probe = FakeFileProbe(
        files: {bundledBin, macBin},
        dirs: {bundledModels: bundledModelFiles, macModels: realModels},
      );

      final status = await mac(probe, bundled: bundledLocation).detect();

      expect(
        status,
        const UpscaylDetected(
          path: bundledBin,
          binaryPath: bundledBin,
          modelsDir: bundledModels,
          models: [
            'realesr-animevideov3-x2',
            'realesrgan-x4plus',
            'realesrgan-x4plus-anime',
          ],
          bundled: true,
        ),
      );
    });

    test(
      'AC-2 - Bundled binary without models falls back to Upscayl',
      () async {
        final probe = FakeFileProbe(
          files: {bundledBin, macBin},
          dirs: {macModels: realModels},
        );

        final status = await mac(probe, bundled: bundledLocation).detect();

        expect(status, isA<UpscaylDetected>());
        final d = status as UpscaylDetected;
        expect(d.binaryPath, macBin);
        expect(d.bundled, isFalse);
      },
    );

    test('AC-2 - An override still wins over the bundled engine', () async {
      final probe = FakeFileProbe(
        files: {bundledBin, '/opt/up/bin/upscayl-bin'},
        dirs: {bundledModels: bundledModelFiles, '/opt/up/models': realModels},
      );

      final status = await mac(
        probe,
        bundled: bundledLocation,
      ).detect(override: '/opt/up/bin/upscayl-bin');

      expect((status as UpscaylDetected).binaryPath, '/opt/up/bin/upscayl-bin');
      expect(status.bundled, isFalse);
    });

    test('AC-2 - Nothing at all is still missing', () async {
      final status = await mac(
        FakeFileProbe(),
        bundled: bundledLocation,
      ).detect();
      expect(status, const UpscaylMissing());
    });
  });
}
