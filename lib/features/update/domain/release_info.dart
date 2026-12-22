import 'package:equatable/equatable.dart';

import 'app_version.dart';

/// Un fichier d'une Release GitHub (FT-135). [sha256] : empreinte en
/// hexadécimal minuscule, `null` si le champ `digest` manque ou n'est pas un
/// SHA-256 lisible.
class ReleaseAsset extends Equatable {
  const ReleaseAsset({
    required this.name,
    required this.url,
    required this.size,
    required this.sha256,
  });

  final String name;
  final Uri url;
  final int size;
  final String? sha256;

  @override
  List<Object?> get props => [name, url, size, sha256];
}

/// La dernière Release publiée, telle que lue (FT-115, FT-135).
class PublishedRelease extends Equatable {
  const PublishedRelease({required this.tag, required this.assets});

  final String tag;
  final List<ReleaseAsset> assets;

  @override
  List<Object?> get props => [tag, assets];
}

/// Installeur téléchargeable et vérifiable (FT-135, Q2) : adresse https sur
/// `github.com`, taille positive, SHA-256 connu.
class InstallerAsset extends Equatable {
  const InstallerAsset({
    required this.name,
    required this.url,
    required this.size,
    required this.sha256,
  });

  final String name;
  final Uri url;
  final int size;
  final String sha256;

  /// L'installeur vérifiable que porte [asset], ou `null`.
  static InstallerAsset? from(ReleaseAsset asset) {
    final sha = asset.sha256;
    final url = asset.url;
    if (sha == null || asset.size <= 0) return null;
    if (url.scheme != 'https' || url.host != 'github.com') return null;
    return InstallerAsset(
      name: asset.name,
      url: url,
      size: asset.size,
      sha256: sha,
    );
  }

  @override
  List<Object?> get props => [name, url, size, sha256];
}

/// Une version plus récente que celle de l'app, avec son installeur
/// vérifiable s'il y en a un (FT-135).
class ReleaseInfo extends Equatable {
  const ReleaseInfo({required this.version, this.installer});

  final AppVersion version;
  final InstallerAsset? installer;

  @override
  List<Object?> get props => [version, installer];
}

/// Nom de l'installeur versionné publié par `windows-release.yml` (FT-083).
String installerNameFor(AppVersion version) =>
    'proxyforge-$version-windows-setup.exe';
