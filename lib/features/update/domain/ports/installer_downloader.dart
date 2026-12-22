import 'dart:async';
import 'dart:io';

import '../release_info.dart';

/// Raison d'un téléchargement raté (FT-135).
enum InstallerDownloadFailure {
  network,
  status,
  size,
  checksum,
  disk,
  cancelled,
}

class InstallerDownloadException implements Exception {
  const InstallerDownloadException(this.reason);

  final InstallerDownloadFailure reason;

  @override
  String toString() => 'InstallerDownloadException($reason)';
}

/// Signal d'annulation d'un téléchargement.
class DownloadCancel {
  final Completer<void> _done = Completer<void>();

  bool get isCancelled => _done.isCompleted;

  Future<void> get whenCancelled => _done.future;

  void cancel() {
    if (!_done.isCompleted) _done.complete();
  }
}

/// Télécharge l'installeur (FT-135, AC-3, AC-4).
abstract interface class InstallerDownloader {
  /// Écrit [asset] dans [destination] seulement si sa taille et son SHA-256
  /// sont justes ; [onProgress] reçoit 0 à 1. Lève
  /// [InstallerDownloadException] sinon, sans rien laisser sur le disque.
  Future<void> download(
    InstallerAsset asset,
    File destination, {
    void Function(double progress)? onProgress,
    DownloadCancel? cancel,
  });
}
