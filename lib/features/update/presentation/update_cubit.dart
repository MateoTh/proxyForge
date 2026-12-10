import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/app_version.dart';
import '../domain/ports/dismissed_version_store.dart';
import '../domain/ports/url_opener.dart';
import '../domain/update_checker.dart';

/// État : la version à annoncer, ou `null` (pas de bandeau) (FT-115).
class UpdateCubit extends Cubit<AppVersion?> {
  UpdateCubit({
    required this.checker,
    required this.store,
    required this.opener,
    required this.downloadUrl,
    this.interval = const Duration(hours: 24),
  }) : super(null);

  final UpdateChecker checker;
  final DismissedVersionStore store;
  final UrlOpener opener;
  final String downloadUrl;
  final Duration interval;

  Timer? _timer;
  AppVersion? _dismissed;

  /// Recherche au lancement, puis toutes les [interval]. N'est jamais
  /// attendue par le démarrage (`unawaited`).
  Future<void> start() async {
    _timer ??= Timer.periodic(interval, (_) => unawaited(_check()));
    try {
      final stored = await store.load();
      _dismissed = stored == null ? null : AppVersion.tryParse(stored);
    } on Object {
      _dismissed = null;
    }
    await _check();
  }

  Future<void> _check() async {
    final found = await checker.check();
    if (isClosed || found == null) return;
    final dismissed = _dismissed;
    if (dismissed != null && !(found > dismissed)) return;
    emit(found);
  }

  Future<void> download() => opener.open(downloadUrl);

  /// Ferme le bandeau et mémorise la version.
  Future<void> dismiss() async {
    final version = state;
    if (version == null) return;
    _dismissed = version;
    emit(null);
    try {
      await store.save(version.toString());
    } on Object {
      // Écriture impossible : ignorée pour la session seulement.
    }
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
