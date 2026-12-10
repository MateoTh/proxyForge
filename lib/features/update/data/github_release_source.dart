import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/ports/release_source.dart';

/// `releases/latest` de l'API GitHub, sans clé (FT-115, exception réseau
/// validée par Matéo le 2026-12-10). Limite : 60 requêtes par heure et par
/// adresse IP ; une recherche par jour en est très loin.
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
  Future<String?> latestTag() async {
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
      return tag is String ? tag : null;
    } on Object {
      // Hors ligne, délai dépassé, réponse illisible : échec silencieux.
      return null;
    }
  }
}
