// FT-115 AC-10 : recherche réelle contre GitHub, hors suite. Lancé à la main :
// `dart run tool/qa/ft115_live_check.dart [version locale]` (défaut 0.1.0).
// Imprime le tag publié et le résultat de la comparaison ; FT-135 : et
// l'installeur vérifiable retenu (nom, taille, SHA-256).
// ignore_for_file: avoid_print
import 'package:http/http.dart' as http;
import 'package:proxyforge/features/update/data/github_release_source.dart';
import 'package:proxyforge/features/update/domain/update_checker.dart';

Future<void> main(List<String> args) async {
  final local = args.isEmpty ? '0.1.0' : args.first;
  final client = http.Client();
  final source = GithubReleaseSource(client: client);
  final release = await source.latest();
  final found = await UpdateChecker(
    source: source,
    currentVersion: local,
  ).check();
  client.close();
  print('GET ${GithubReleaseSource.latestUrl}');
  print('tag publié : ${release?.tag ?? '(aucun)'}');
  print('version locale : $local');
  if (found == null) {
    print('pas de bandeau');
    return;
  }
  print('bandeau : « proxyforge ${found.version} est disponible »');
  final installer = found.installer;
  print(
    installer == null
        ? 'installeur : aucun fichier vérifiable (lien FT-115)'
        : 'installeur : ${installer.name}, ${installer.size} octets, '
              'sha256 ${installer.sha256}\n  ${installer.url}',
  );
}
