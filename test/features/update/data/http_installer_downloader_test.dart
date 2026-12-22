import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path/path.dart' as p;
import 'package:proxyforge/features/update/data/http_installer_downloader.dart';
import 'package:proxyforge/features/update/domain/ports/installer_downloader.dart';
import 'package:proxyforge/features/update/domain/release_info.dart';

/// FT-135 AC-3, AC-4 : téléchargement de l'installeur, vérifié par sa taille
/// et son SHA-256 ; aucun fichier gardé sur un échec.
void main() {
  late Directory dir;
  late File destination;

  final body = List<int>.generate(10000, (i) => i % 251);
  final sha = sha256.convert(body).toString();

  setUp(() {
    dir = Directory.systemTemp.createTempSync('ft135_dl_');
    destination = File(p.join(dir.path, 'updates', 'setup.exe'));
  });
  tearDown(() => dir.deleteSync(recursive: true));

  InstallerAsset asset({int? size, String? digest}) => InstallerAsset(
    name: 'proxyforge-0.1.9-windows-setup.exe',
    url: Uri.parse('https://github.com/x/setup.exe'),
    size: size ?? body.length,
    sha256: digest ?? sha,
  );

  /// Réponse en morceaux de 1000 octets.
  MockClient serving(
    List<int> bytes, {
    int status = 200,
    List<http.BaseRequest>? requests,
    Stream<List<int>>? stream,
  }) => MockClient.streaming((request, _) async {
    requests?.add(request);
    return http.StreamedResponse(
      stream ??
          Stream.fromIterable([
            for (var i = 0; i < bytes.length; i += 1000)
              bytes.sublist(i, (i + 1000).clamp(0, bytes.length)),
          ]),
      status,
    );
  });

  List<String> leftovers() => dir.existsSync()
      ? [
          for (final e in dir.listSync(recursive: true))
            if (e is File) p.basename(e.path),
        ]
      : const [];

  Future<InstallerDownloadFailure?> failureOf(Future<void> run) async {
    try {
      await run;
      return null;
    } on InstallerDownloadException catch (e) {
      return e.reason;
    }
  }

  test(
    'AC-3 - GET de l’adresse, fichier écrit, progression jusqu’à 1',
    () async {
      final requests = <http.BaseRequest>[];
      final progress = <double>[];
      await HttpInstallerDownloader(client: serving(body, requests: requests))
          .download(asset(), destination, onProgress: progress.add);
      expect(requests.single.method, 'GET');
      expect(requests.single.url, Uri.parse('https://github.com/x/setup.exe'));
      expect(destination.readAsBytesSync(), body);
      expect(progress, isNotEmpty);
      expect(progress.last, 1.0);
      expect(progress, orderedEquals([...progress]..sort()));
      expect(leftovers(), ['setup.exe'], reason: 'pas de .part laissé');
    },
  );

  test('AC-3 - remplace un fichier plus ancien', () async {
    destination.parent.createSync(recursive: true);
    destination.writeAsStringSync('vieux');
    await HttpInstallerDownloader(client: serving(body))
        .download(asset(), destination);
    expect(destination.readAsBytesSync(), body);
  });

  test('AC-4 - empreinte fausse : effacé', () async {
    final wrong = sha.replaceRange(0, 1, sha[0] == 'a' ? 'b' : 'a');
    final failure = await failureOf(
      HttpInstallerDownloader(client: serving(body))
          .download(asset(digest: wrong), destination),
    );
    expect(failure, InstallerDownloadFailure.checksum);
    expect(leftovers(), isEmpty);
  });

  test('AC-4 - fichier plus court que la taille annoncée : effacé', () async {
    final failure = await failureOf(
      HttpInstallerDownloader(client: serving(body.sublist(0, 5000)))
          .download(asset(), destination),
    );
    expect(failure, InstallerDownloadFailure.size);
    expect(leftovers(), isEmpty);
  });

  test(
    'AC-4 - fichier plus long que la taille annoncée : arrêté, effacé',
    () async {
      final failure = await failureOf(
        HttpInstallerDownloader(client: serving([...body, ...body]))
            .download(asset(), destination),
      );
      expect(failure, InstallerDownloadFailure.size);
      expect(leftovers(), isEmpty);
    },
  );

  for (final status in [403, 404, 500]) {
    test('AC-4 - statut $status : rien écrit', () async {
      final failure = await failureOf(
        HttpInstallerDownloader(client: serving(body, status: status))
            .download(asset(), destination),
      );
      expect(failure, InstallerDownloadFailure.status);
      expect(leftovers(), isEmpty);
    });
  }

  test('AC-4 - hors ligne', () async {
    final failure = await failureOf(
      HttpInstallerDownloader(
        client: MockClient.streaming(
          (_, _) async => throw const SocketException('offline'),
        ),
      ).download(asset(), destination),
    );
    expect(failure, InstallerDownloadFailure.network);
    expect(leftovers(), isEmpty);
  });

  test('AC-4 - coupure au milieu : effacé', () async {
    final controller = StreamController<List<int>>();
    final run = failureOf(
      HttpInstallerDownloader(client: serving(body, stream: controller.stream))
          .download(asset(), destination),
    );
    controller.add(body.sublist(0, 1000));
    await Future<void>.delayed(Duration.zero);
    controller.addError(const SocketException('reset'));
    await controller.close();
    expect(await run, InstallerDownloadFailure.network);
    expect(leftovers(), isEmpty);
  });

  test('AC-4 - plus rien ne vient : délai dépassé, effacé', () async {
    final controller = StreamController<List<int>>();
    addTearDown(controller.close);
    final run = failureOf(
      HttpInstallerDownloader(
        client: serving(body, stream: controller.stream),
        timeout: const Duration(milliseconds: 20),
      ).download(asset(), destination),
    );
    controller.add(body.sublist(0, 1000));
    expect(await run, InstallerDownloadFailure.network);
    expect(leftovers(), isEmpty);
  });

  test('AC-3 - annulation : arrêté tout de suite, effacé', () async {
    final controller = StreamController<List<int>>();
    addTearDown(controller.close);
    final cancel = DownloadCancel();
    final run = failureOf(
      HttpInstallerDownloader(client: serving(body, stream: controller.stream))
          .download(asset(), destination, cancel: cancel),
    );
    controller.add(body.sublist(0, 1000));
    await Future<void>.delayed(Duration.zero);
    cancel.cancel();
    expect(await run, InstallerDownloadFailure.cancelled);
    expect(leftovers(), isEmpty);
  });

  test('AC-3 - déjà annulé : aucune requête', () async {
    final requests = <http.BaseRequest>[];
    final failure = await failureOf(
      HttpInstallerDownloader(client: serving(body, requests: requests))
          .download(asset(), destination, cancel: DownloadCancel()..cancel()),
    );
    expect(failure, InstallerDownloadFailure.cancelled);
    expect(requests, isEmpty);
  });

  test('AC-4 - écriture impossible : disque', () async {
    final blocker = File(p.join(dir.path, 'bloque'))..writeAsStringSync('x');
    final failure = await failureOf(
      HttpInstallerDownloader(client: serving(body))
          .download(asset(), File(p.join(blocker.path, 'setup.exe'))),
    );
    expect(failure, InstallerDownloadFailure.disk);
  });

  test('délai par défaut : 30 s', () {
    expect(
      HttpInstallerDownloader(client: serving(body)).timeout,
      const Duration(seconds: 30),
    );
  });
}
