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
    final bin = script('sleep.sh', 'sleep 30');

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
