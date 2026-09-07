import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../domain/models/host_os.dart';
import '../domain/models/upscale_job.dart';
import '../domain/ports/upscale_runner.dart';

/// `upscayl-bin` via `Process.start`. Ne lève jamais : binaire absent,
/// code ≠ 0, chemin trop long sous Windows → `UpscaleFailed`.
class ProcessUpscaleRunner implements UpscaleRunner {
  const ProcessUpscaleRunner({required this.os});

  /// Limite documentée par le projet Upscayl sous Windows (~256).
  static const int maxWindowsPath = 250;

  /// Comme le script : les 800 derniers caractères de stderr.
  static const int stderrTail = 800;

  final HostOs os;

  @override
  Future<UpscaleProcess> start(UpscaleJob job) async {
    if (os == HostOs.windows) {
      final tooLong = [
        job.inputDir,
        job.outputDir,
        job.binaryPath,
        job.modelsDir,
      ].where((p) => p.length > maxWindowsPath);
      if (tooLong.isNotEmpty) {
        return _Finished(
          UpscaleFailed(
            'chemin trop long pour Windows (> $maxWindowsPath caractères) : '
            '${tooLong.first}',
          ),
        );
      }
    }
    try {
      final process = await Process.start(job.binaryPath, job.arguments);
      return _Running(process);
    } on ProcessException catch (e) {
      return _Finished(UpscaleFailed('${e.executable} : ${e.message}'));
    }
  }
}

class _Finished implements UpscaleProcess {
  const _Finished(this.outcome);

  final UpscaleOutcome outcome;

  @override
  Future<UpscaleOutcome> get done async => outcome;

  @override
  Future<void> kill() async {}
}

class _Running implements UpscaleProcess {
  _Running(this._process) {
    _stderr = _process.stderr.transform(utf8.decoder).join();
    _process.stdout.drain<void>();
    _done = _finish();
  }

  final Process _process;
  late final Future<String> _stderr;
  late final Future<UpscaleOutcome> _done;
  bool _killed = false;

  Future<UpscaleOutcome> _finish() async {
    final code = await _process.exitCode;
    final err = await _stderr;
    if (_killed) return const UpscaleKilled();
    if (code == 0) return const UpscaleSucceeded();
    final tail = err.length > ProcessUpscaleRunner.stderrTail
        ? err.substring(err.length - ProcessUpscaleRunner.stderrTail)
        : err;
    return UpscaleFailed('code $code\n$tail');
  }

  @override
  Future<UpscaleOutcome> get done => _done;

  @override
  Future<void> kill() async {
    _killed = true;
    _process.kill();
    await _done;
  }
}
