import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/unsupported_upscale.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/upscale_job.dart';
import 'package:proxyforge/features/forge/domain/ports/upscale_runner.dart';
import 'package:proxyforge/features/forge/domain/ports/workspace.dart';

/// EN-001 AC-4 : les ports d'upscale de la racine mobile ne sont jamais
/// atteints (`skipUpscale` forcé) ; s'ils le sont, c'est un bug — ils lèvent
/// plutôt que de simuler un moteur.
void main() {
  group('EN-001 AC-4 — upscale unsupported on mobile', () {
    test('AC-4 - UnsupportedUpscaleRunner.start throws', () {
      const UpscaleRunner runner = UnsupportedUpscaleRunner();
      const job = UpscaleJob(
        binaryPath: '/none',
        modelsDir: '/none',
        model: 'realesrgan-x4plus',
        scale: Scale.x2,
        inputDir: '/raw',
        outputDir: '/upscaled',
      );

      expect(() => runner.start(job), throwsUnsupportedError);
    });

    test('AC-4 - UnsupportedWorkspaceFactory.create throws', () {
      const WorkspaceFactory factory = UnsupportedWorkspaceFactory();

      expect(factory.create, throwsUnsupportedError);
    });
  });
}
