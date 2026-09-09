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
  Stream<UpscaleTick> get progress => const Stream.empty();

  @override
  Future<void> kill() async {}
}

/// Lit stderr ligne à ligne (FT-014) : `NN.NN%` = avancement de l'image en
/// cours, `Upscayled Successfully!` (Upscayl) **ou un pourcentage qui
/// redescend** (realesrgan-ncnn-vulkan embarqué, FT-031) = une image de
/// plus ; le reste est gardé pour le message d'échec (queue de 800
/// caractères, FT-007).
class _Running implements UpscaleProcess {
  _Running(this._process) {
    _stderr = _process.stderr
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .map(_parse)
        .join('\n');
    _process.stdout.drain<void>();
    _done = _finish();
  }

  static final _percent = RegExp(r'^\s*(\d+(?:\.\d+)?)%\s*$');
  static const _success = 'Upscayled Successfully';

  final Process _process;
  final _progress = StreamController<UpscaleTick>();
  late final Future<String> _stderr;
  late final Future<UpscaleOutcome> _done;
  bool _killed = false;
  int _imagesDone = 0;
  UpscaleTick? _last;
  double? _lastPercent;

  /// L'image en cours a déjà été comptée par la ligne de succès : le retour à
  /// `0.00%` qui suit ne compte pas une seconde fois.
  bool _currentCounted = false;

  String _parse(String line) {
    final m = _percent.firstMatch(line);
    if (m != null) {
      final percent = double.parse(m[1]!);
      final last = _lastPercent;
      if (last != null && percent < last) {
        // Nouvelle image : la précédente est finie.
        if (!_currentCounted) _imagesDone++;
        _currentCounted = false;
      }
      _lastPercent = percent;
      _tick(UpscaleTick(done: _imagesDone, fraction: percent / 100));
    } else if (line.contains(_success)) {
      _imagesDone++;
      _currentCounted = true;
      _tick(UpscaleTick(done: _imagesDone, fraction: 0));
    }
    return line;
  }

  void _tick(UpscaleTick t) {
    if (t == _last || _progress.isClosed) return;
    _last = t;
    _progress.add(t);
  }

  Future<UpscaleOutcome> _finish() async {
    final code = await _process.exitCode;
    final err = await _stderr;
    // Sans abonné, `close()` ne se résout jamais : on ne l'attend pas.
    unawaited(_progress.close());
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
  Stream<UpscaleTick> get progress => _progress.stream;

  @override
  Future<void> kill() async {
    _killed = true;
    _process.kill();
    await _done;
  }
}
