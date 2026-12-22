import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/ports/release_source.dart';
import '../domain/release_info.dart';

/// `releases/latest` de l'API GitHub, sans clé (FT-115, exception réseau
/// validée par Matéo le 2026-12-10). Limite : 60 requêtes par heure et par
/// adresse IP ; une recherche par jour en est très loin. FT-135 : lit aussi
/// les fichiers de la Release, leur taille et leur empreinte (`digest`,
/// calculée par GitHub au dépôt du fichier).
class GithubReleaseSource implements ReleaseSource {
  const GithubReleaseSource({
    required this.client,
    this.timeout = const Duration(seconds: 10),
  });

  static final Uri latestUrl = Uri.parse(
    'https://api.github.com/repos/MateoTh/proxyForge/releases/latest',
  );

  final http.Client client;
  final Duration timeout;

  @override
  Future<PublishedRelease?> latest() async {
    try {
      final response = await client
          .get(
            latestUrl,
            headers: const {
              'Accept': 'application/vnd.github+json',
              'User-Agent': 'proxyforge',
            },
          )
          .timeout(timeout);
      if (response.statusCode != 200) return null;
      final json = jsonDecode(response.body);
      if (json is! Map<String, Object?>) return null;
      if (json['prerelease'] == true || json['draft'] == true) return null;
      final tag = json['tag_name'];
      if (tag is! String) return null;
      return PublishedRelease(tag: tag, assets: _assets(json['assets']));
    } on Object {
      // Hors ligne, délai dépassé, réponse illisible : échec silencieux.
      return null;
    }
  }

  static final RegExp _sha256 = RegExp(r'^sha256:([0-9a-fA-F]{64})$');

  static List<ReleaseAsset> _assets(Object? raw) {
    if (raw is! List) return const [];
    return [for (final item in raw) ?_asset(item)];
  }

  static ReleaseAsset? _asset(Object? item) {
    if (item is! Map<String, Object?>) return null;
    final name = item['name'];
    final size = item['size'];
    final link = item['browser_download_url'];
    if (name is! String || size is! int || link is! String) return null;
    final url = Uri.tryParse(link);
    if (url == null || !url.hasScheme || url.host.isEmpty) return null;
    final digest = item['digest'];
    final sha = digest is String ? _sha256.firstMatch(digest)?.group(1) : null;
    return ReleaseAsset(
      name: name,
      url: url,
      size: size,
      sha256: sha?.toLowerCase(),
    );
  }
}
