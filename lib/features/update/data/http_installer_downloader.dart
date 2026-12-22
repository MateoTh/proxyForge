import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

import '../domain/ports/installer_downloader.dart';
import '../domain/release_info.dart';

/// Téléchargement de l'installeur (FT-135) : écrit en `.part`, SHA-256
/// calculé en écrivant, renommé seulement si la taille et l'empreinte sont
/// justes. Sur toute erreur, le `.part` est effacé. [timeout] : attente
/// maximale de la réponse, puis entre deux morceaux.
class HttpInstallerDownloader implements InstallerDownloader {
  const HttpInstallerDownloader({
    required this.client,
    this.timeout = const Duration(seconds: 30),
  });

  final http.Client client;
  final Duration timeout;

  @override
  Future<void> download(
    InstallerAsset asset,
    File destination, {
    void Function(double progress)? onProgress,
    DownloadCancel? cancel,
  }) async {
    Never fail(InstallerDownloadFailure reason) =>
        throw InstallerDownloadException(reason);
    if (cancel?.isCancelled ?? false) fail(InstallerDownloadFailure.cancelled);

    final part = File('${destination.path}.part');
    IOSink? sink;
    try {
      final http.StreamedResponse response;
      try {
        final request = http.Request('GET', asset.url)
          ..headers['User-Agent'] = 'proxyforge';
        response = await client.send(request).timeout(timeout);
      } on Object {
        fail(InstallerDownloadFailure.network);
      }
      if (response.statusCode != 200) fail(InstallerDownloadFailure.status);

      try {
        await part.parent.create(recursive: true);
        sink = part.openWrite();
      } on Object {
        fail(InstallerDownloadFailure.disk);
      }

      final digests = _DigestSink();
      final hasher = sha256.startChunkedConversion(digests);
      var received = 0;
      final done = Completer<void>();
      late final StreamSubscription<List<int>> sub;
      void stop(InstallerDownloadFailure reason) {
        if (done.isCompleted) return;
        unawaited(sub.cancel());
        done.completeError(InstallerDownloadException(reason));
      }

      sub = response.stream
          .timeout(timeout)
          .listen(
            (chunk) {
              if (done.isCompleted) return;
              received += chunk.length;
              if (received > asset.size) {
                stop(InstallerDownloadFailure.size);
                return;
              }
              sink!.add(chunk);
              hasher.add(chunk);
              onProgress?.call(received / asset.size);
            },
            onError: (Object _) => stop(InstallerDownloadFailure.network),
            onDone: () {
              if (!done.isCompleted) done.complete();
            },
            cancelOnError: true,
          );
      unawaited(
        cancel?.whenCancelled.then(
          (_) => stop(InstallerDownloadFailure.cancelled),
        ),
      );
      await done.future;

      try {
        await sink.close();
        sink = null;
      } on Object {
        fail(InstallerDownloadFailure.disk);
      }
      hasher.close();
      if (received != asset.size) fail(InstallerDownloadFailure.size);
      if (digests.value.toString() != asset.sha256) {
        fail(InstallerDownloadFailure.checksum);
      }
      try {
        await part.rename(destination.path);
      } on Object {
        fail(InstallerDownloadFailure.disk);
      }
    } on Object catch (e) {
      try {
        await sink?.close();
      } on Object {
        // Déjà en erreur.
      }
      try {
        if (await part.exists()) await part.delete();
      } on Object {
        // Effacé au prochain téléchargement de la même version.
      }
      if (e is InstallerDownloadException) rethrow;
      fail(InstallerDownloadFailure.disk);
    }
  }
}

class _DigestSink implements Sink<Digest> {
  late Digest value;

  @override
  void add(Digest data) => value = data;

  @override
  void close() {}
}
