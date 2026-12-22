import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/app_version.dart';
import '../domain/installer_arguments.dart';
import '../domain/ports/app_exit.dart';
import '../domain/ports/installer_downloader.dart';
import '../domain/ports/installer_launcher.dart';
import '../domain/ports/update_files.dart';
import '../domain/ports/update_store.dart';
import '../domain/ports/url_opener.dart';
import '../domain/release_info.dart';
import '../domain/update_checker.dart';
import '../domain/update_record.dart';
import 'update_state.dart';

/// Ce qu'il faut pour installer soi-même (FT-135) ; absent pour la version
/// portable.
class UpdateInstaller {
  const UpdateInstaller({
    required this.downloader,
    required this.launcher,
    required this.files,
    required this.exit,
  });

  final InstallerDownloader downloader;
  final InstallerLauncher launcher;
  final UpdateFiles files;
  final AppExit exit;
}

/// Recherche (FT-115) et mise à jour en un clic (FT-135).
class UpdateCubit extends Cubit<UpdateState> {
  UpdateCubit({
    required this.checker,
    required this.store,
    required this.opener,
    required this.downloadUrl,
    this.installer,
    this.interval = const Duration(hours: 24),
  }) : super(const UpdateIdle());

  final UpdateChecker checker;
  final UpdateStore store;
  final UrlOpener opener;
  final String downloadUrl;
  final UpdateInstaller? installer;
  final Duration interval;

  /// Installations lancées pour une même version au-delà desquelles seul le
  /// lien manuel reste (FT-135, Q3).
  static const int maxAttempts = 2;

  Timer? _timer;
  UpdateRecord _record = const UpdateRecord();
  ReleaseInfo? _release;
  DownloadCancel? _cancel;

  AppVersion? get _dismissed => _record.dismissed == null
      ? null
      : AppVersion.tryParse(_record.dismissed!);

  /// Recherche au lancement, puis toutes les [interval]. N'est jamais
  /// attendue par le démarrage (`unawaited`). Constate d'abord le résultat
  /// d'une mise à jour lancée avant.
  Future<void> start() async {
    _timer ??= Timer.periodic(interval, (_) => unawaited(recheck()));
    try {
      _record = await store.load();
    } on Object {
      _record = const UpdateRecord();
    }
    await _settlePending();
    await recheck();
  }

  Future<void> _settlePending() async {
    final pending = _record.pending == null
        ? null
        : AppVersion.tryParse(_record.pending!);
    final current = AppVersion.tryParse(checker.currentVersion);
    if (pending == null || current == null) return;
    if (current < pending) {
      emit(UpdateFailed(pending, atLaunch: true, canRetry: false));
      return;
    }
    emit(UpdateDone(current));
    await installer?.files.clear();
    await _save(_record.withoutPending());
  }

  /// Nouvelle recherche (lancement, minuterie).
  Future<void> recheck() async {
    final found = await checker.check();
    if (isClosed || found == null) return;
    _release = found;
    switch (state) {
      case UpdateIdle() || UpdateAvailable():
        _offer(found);
      case UpdateFailed(:final version, atLaunch: true):
        // Réessai : la même version tant qu'elle n'a pas raté deux fois, ou
        // une version plus récente publiée depuis.
        final again =
            found.version != version || _record.attempts < maxAttempts;
        emit(
          UpdateFailed(
            version,
            atLaunch: true,
            canRetry: _automatic(found) && again,
          ),
        );
      case UpdateDownloading() ||
          UpdateReady() ||
          UpdateFailed() ||
          UpdateDone():
        break;
    }
  }

  bool _automatic(ReleaseInfo release) =>
      installer != null && release.installer != null;

  void _offer(ReleaseInfo release) {
    final dismissed = _dismissed;
    if (dismissed != null && !(release.version > dismissed)) return;
    emit(UpdateAvailable(release.version, automatic: _automatic(release)));
  }

  /// « Mettre à jour » / « Réessayer » : télécharge l'installeur en
  /// arrière-plan.
  Future<void> update() async {
    final tools = installer;
    final release = _release;
    final asset = release?.installer;
    if (tools == null || release == null || asset == null) return;
    final allowed = switch (state) {
      UpdateAvailable(automatic: true) => true,
      UpdateFailed(canRetry: true) => true,
      _ => false,
    };
    if (!allowed) return;
    final version = release.version;
    final cancel = _cancel = DownloadCancel();
    emit(UpdateDownloading(version, 0));
    try {
      final file = await tools.files.installerFor(version);
      await tools.downloader.download(
        asset,
        file,
        cancel: cancel,
        onProgress: (p) {
          final percent = (p.clamp(0, 1) * 100).floor();
          final now = state;
          if (isClosed || now is! UpdateDownloading) return;
          if (now.percent == percent) return;
          emit(UpdateDownloading(version, percent));
        },
      );
      if (isClosed) return;
      emit(UpdateReady(version));
    } on InstallerDownloadException catch (e) {
      if (isClosed) return;
      emit(
        e.reason == InstallerDownloadFailure.cancelled
            ? UpdateAvailable(version, automatic: true)
            : UpdateFailed(version),
      );
    } on Object {
      if (isClosed) return;
      emit(UpdateFailed(version));
    } finally {
      if (identical(_cancel, cancel)) _cancel = null;
    }
  }

  /// « Annuler » pendant le téléchargement.
  void cancel() => _cancel?.cancel();

  /// « Redémarrer » : note la mise à jour en cours, démarre l'installeur en
  /// silencieux, puis ferme l'app. Si l'installeur ne démarre pas, l'app
  /// reste et rien n'est noté.
  Future<void> restart() async {
    final tools = installer;
    final now = state;
    if (tools == null || now is! UpdateReady) return;
    final version = now.version;
    final before = _record;
    final attempts = before.pending == version.toString()
        ? before.attempts + 1
        : 1;
    await _save(before.withPending(version.toString(), attempts));
    try {
      final file = await tools.files.installerFor(version);
      final log = await tools.files.logPathFor(version);
      await tools.launcher.launch(
        file.path,
        silentInstallArguments(logPath: log),
      );
    } on Object {
      await _save(before);
      if (!isClosed) emit(UpdateFailed(version));
      return;
    }
    tools.exit.exit();
  }

  /// « Masquer » (E4 à E6). « À jour » : une version encore plus récente
  /// est proposée. Échec constaté au lancement : la mise à jour en cours est
  /// oubliée, le bandeau ne revient plus aux lancements suivants. Échec de
  /// la session : disparaît pour la session.
  Future<void> acknowledge() async {
    switch (state) {
      case UpdateDone():
        emit(const UpdateIdle());
        final release = _release;
        if (release != null) _offer(release);
      case UpdateFailed(atLaunch: true):
        emit(const UpdateIdle());
        await _save(_record.withoutPending());
      case UpdateFailed():
        emit(const UpdateIdle());
      case UpdateIdle() ||
          UpdateAvailable() ||
          UpdateDownloading() ||
          UpdateReady():
        break;
    }
  }

  /// Lien manuel : ouvre l'installeur dans le navigateur (FT-115).
  Future<void> download() => opener.open(downloadUrl);

  /// Ferme le bandeau « disponible » et mémorise la version.
  Future<void> dismiss() async {
    final now = state;
    if (now is! UpdateAvailable) return;
    emit(const UpdateIdle());
    await _save(_record.withDismissed(now.version.toString()));
  }

  Future<void> _save(UpdateRecord record) async {
    _record = record;
    try {
      await store.save(record);
    } on Object {
      // Écriture impossible : gardé pour la session seulement.
    }
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    _cancel?.cancel();
    return super.close();
  }
}
