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

  /// Recherche au lancement, puis toutes les [interval].
  Future<void> start() => throw UnimplementedError();

  Future<void> download() => throw UnimplementedError();

  /// Ferme le bandeau et mémorise la version.
  Future<void> dismiss() => throw UnimplementedError();
}
