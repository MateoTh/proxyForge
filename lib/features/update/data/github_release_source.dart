import 'package:http/http.dart' as http;

import '../domain/ports/release_source.dart';

/// `releases/latest` de l'API GitHub, sans clé (FT-115, exception réseau
/// validée par Matéo le 2026-12-10).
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
  Future<String?> latestTag() => throw UnimplementedError();
}
