import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:proxyforge/features/forge/data/process_upscale_runner.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/host_os.dart';
import 'package:proxyforge/features/forge/domain/models/upscale_job.dart';

void main() {
  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('proxyforge_runner_'));
  tearDown(() => dir.deleteSync(recursive: true));

  String script(String name, String body) {
    final f = File(p.join(dir.path, name))
      ..writeAsStringSync('#!/bin/sh\n$body\n');
    Process.runSync('chmod', ['+x', f.path]);
    return f.path;
  }

  UpscaleJob job(String binary) {
    final raw = Directory(p.join(dir.path, 'raw'))..createSync();
    final up = Directory(p.join(dir.path, 'upscaled'))..createSync();
    File(p.join(raw.path, 'a.png')).writeAsStringSync('png');
    return UpscaleJob(
      binaryPath: binary,
      modelsDir: p.join(dir.path, 'models'),
      model: 'upscayl-standard-4x',
      scale: Scale.x2,
      inputDir: raw.path,
      outputDir: up.path,
    );
  }

  test('AC-7 - Arguments and success', () async {
    final record = p.join(dir.path, 'args.txt');
    final bin = script('ok.sh', 'echo "\$@" > "$record"\ncp "\$2"/* "\$4"/');
    final j = job(bin);

    final process = await const ProcessUpscaleRunner(os: HostOs.macos).start(j);
    final outcome = await process.done;

    expect(outcome, const UpscaleSucceeded());
    expect(
      File(record).readAsStringSync().trim(),
      '-i ${j.inputDir} -o ${j.outputDir} -s 2 -n upscayl-standard-4x -m ${j.modelsDir} -f png',
    );
    expect(File(p.join(j.outputDir, 'a.png')).existsSync(), isTrue);
  });

  test('AC-1 (FT-014) - stderr lines become progress ticks', () async {
    final bin = script(
      'progress.sh',
      'echo "Starting Upscayl" >&2\n'
          'echo "0.00%" >&2\necho "50.00%" >&2\necho "100.00" >&2\n'
          'echo "Upscayled Successfully!" >&2\n'
          'echo "0.00%" >&2\necho "25.00%" >&2\n'
          'echo "Upscayled Successfully!" >&2\ncp "\$2"/* "\$4"/',
    );

    final process = await const ProcessUpscaleRunner(os: HostOs.macos)
        .start(job(bin));
    final ticks = await process.progress.toList();

    expect(ticks, const [
      UpscaleTick(done: 0, fraction: 0),
      UpscaleTick(done: 0, fraction: 0.5),
      UpscaleTick(done: 1, fraction: 0),
      UpscaleTick(done: 1, fraction: 0.25),
      UpscaleTick(done: 2, fraction: 0),
    ]);
    expect(await process.done, const UpscaleSucceeded());
  });

  test('FT-031 AC-4 - Without a success line, a falling percentage counts an image', () async {
    final bin = script(
      'realesrgan.sh',
      'echo "[0 Apple M3 Pro]  queueC=0[1]" >&2\n'
          'echo "0.00%" >&2\necho "50.00%" >&2\necho "90.00%" >&2\n'
          'echo "0.00%" >&2\necho "50.00%" >&2\ncp "\$2"/* "\$4"/',
    );

    final process = await const ProcessUpscaleRunner(os: HostOs.macos)
        .start(job(bin));
    final ticks = await process.progress.toList();

    expect(ticks, const [
      UpscaleTick(done: 0, fraction: 0),
      UpscaleTick(done: 0, fraction: 0.5),
      UpscaleTick(done: 0, fraction: 0.9),
      UpscaleTick(done: 1, fraction: 0),
      UpscaleTick(done: 1, fraction: 0.5),
    ]);
    expect(await process.done, const UpscaleSucceeded());
  });

  test(
    'FT-031 AC-4 - A success line followed by a restart is counted once',
    () async {
      final bin = script(
        'mixed.sh',
        'echo "90.00%" >&2\necho "Upscayled Successfully!" >&2\n'
            'echo "0.00%" >&2\necho "40.00%" >&2\ncp "\$2"/* "\$4"/',
      );

      final process = await const ProcessUpscaleRunner(os: HostOs.macos)
          .start(job(bin));
      final ticks = await process.progress.toList();

      expect(ticks, const [
        UpscaleTick(done: 0, fraction: 0.9),
        UpscaleTick(done: 1, fraction: 0),
        UpscaleTick(done: 1, fraction: 0.4),
      ]);
    },
  );

  test(
    'AC-1 (FT-014) - A missing binary has an empty progress stream',
    () async {
      final process = await const ProcessUpscaleRunner(os: HostOs.macos)
          .start(job(p.join(dir.path, 'nope')));

      expect(await process.progress.toList(), isEmpty);
    },
  );

  test('AC-7 - Failure carries the stderr tail', () async {
    final bin = script('ko.sh', 'echo "vulkan device not found" >&2\nexit 1');

    final outcome = await (await const ProcessUpscaleRunner(
      os: HostOs.macos,
    ).start(job(bin))).done;

    expect(
      outcome,
      isA<UpscaleFailed>().having(
        (f) => f.message,
        'message',
        contains('vulkan device not found'),
      ),
    );
  });

  test('AC-7 - Missing binary', () async {
    final outcome = await (await const ProcessUpscaleRunner(
      os: HostOs.macos,
    ).start(job(p.join(dir.path, 'nope')))).done;

    expect(outcome, isA<UpscaleFailed>());
  });

  test('AC-7 - Kill', () async {
    // `exec` : le processus tué est `sleep` lui-même. Sans lui, le shell
    // meurt mais son enfant garde stderr ouvert jusqu'au bout des 30 s.
    final bin = script('sleep.sh', 'exec sleep 30');

    final process = await const ProcessUpscaleRunner(os: HostOs.macos)
        .start(job(bin));
    await Future<void>.delayed(const Duration(milliseconds: 100));
    await process.kill();

    expect(await process.done, const UpscaleKilled());
  });

  test('AC-7 - Windows path guard refuses before launching', () async {
    final longDir = p.join(dir.path, 'x' * 300);
    final j = UpscaleJob(
      binaryPath: r'C:\Program Files\Upscayl\resources\bin\upscayl-bin.exe',
      modelsDir: r'C:\Program Files\Upscayl\resources\models',
      model: 'm',
      scale: Scale.x2,
      inputDir: longDir,
      outputDir: p.join(dir.path, 'up'),
    );

    final outcome = await (await const ProcessUpscaleRunner(
      os: HostOs.windows,
    ).start(j)).done;

    expect(
      outcome,
      isA<UpscaleFailed>().having(
        (f) => f.message,
        'message',
        contains('trop long'),
      ),
    );
  });
}
