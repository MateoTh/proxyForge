import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../../app/app_info.dart';
import 'data/dir_update_files.dart';
import 'data/github_release_source.dart';
import 'data/http_installer_downloader.dart';
import 'data/json_update_store.dart';
import 'data/process_app_exit.dart';
import 'data/process_installer_launcher.dart';
import 'data/process_url_opener.dart';
import 'domain/install_kind.dart';
import 'domain/update_checker.dart';
import 'presentation/update_banner.dart';
import 'presentation/update_cubit.dart';

/// Lien de l'installeur Windows (même valeur que `windowsDownloadUrl`,
/// FT-110).
const String updateDownloadUrl =
    'https://github.com/MateoTh/proxyForge/releases/latest/download/'
    'proxyforge-windows-setup.exe';

/// Option d'essai (FT-115) : la recherche tourne aussi sur un desktop non
/// Windows. Jamais passée par le workflow de publication.
const bool forceUpdateCheck = bool.fromEnvironment(
  'PROXYFORGE_FORCE_UPDATE_CHECK',
);

/// Recherche active : Windows desktop, ou desktop avec [force] (FT-115,
/// décision 5 : rien sur macOS ; ni web ni mobile).
bool updateCheckEnabled({
  required bool isWeb,
  required TargetPlatform platform,
  bool force = forceUpdateCheck,
}) {
  if (isWeb) return false;
  return switch (platform) {
    TargetPlatform.windows => true,
    TargetPlatform.macOS || TargetPlatform.linux => force,
    _ => false,
  };
}

/// Page desktop avec son bandeau de mise à jour ; [child] seul quand la
/// recherche est inactive. [create] remplace le câblage réel (tests).
///
/// La recherche part au montage, sans être attendue : le démarrage ne
/// dépend jamais de GitHub (AC-9).
Widget updateHome({
  required Widget child,
  bool? enabled,
  UpdateCubit Function()? create,
}) {
  final on =
      enabled ??
      updateCheckEnabled(isWeb: kIsWeb, platform: defaultTargetPlatform);
  if (!on) return child;
  return BlocProvider<UpdateCubit>(
    lazy: false,
    create: (_) => (create ?? _buildUpdateCubit)()..start(),
    child: UpdateBanner(child: child),
  );
}

/// FT-135 : mise à jour faite par l'app pour la seule version installée
/// sous Windows ; la version portable (et l'option d'essai sur macOS) garde
/// le lien de FT-115.
UpdateInstaller? _windowsInstaller(http.Client client) {
  if (defaultTargetPlatform != TargetPlatform.windows) return null;
  final kind = installKindOf(
    Platform.resolvedExecutable,
    exists: (path) => File(path).existsSync(),
  );
  if (kind != InstallKind.installed) return null;
  return UpdateInstaller(
    downloader: HttpInstallerDownloader(client: client),
    launcher: const ProcessInstallerLauncher(),
    files: const DirUpdateFiles(directory: getApplicationSupportDirectory),
    exit: const ProcessAppExit(),
  );
}

UpdateCubit _buildUpdateCubit() {
  final client = http.Client();
  return UpdateCubit(
    checker: UpdateChecker(
      source: GithubReleaseSource(client: client),
      currentVersion: appVersion,
    ),
    store: const JsonUpdateStore(directory: getApplicationSupportDirectory),
    opener: ProcessUrlOpener(platform: defaultTargetPlatform),
    downloadUrl: updateDownloadUrl,
    installer: _windowsInstaller(client),
  );
}
