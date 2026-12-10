// FT-115 AC-10 : recherche réelle contre GitHub, hors suite. Lancé à la main :
// `dart run tool/qa/ft115_live_check.dart [version locale]` (défaut 0.1.0).
// Imprime le tag publié et le résultat de la comparaison.
// ignore_for_file: avoid_print
import 'package:http/http.dart' as http;
import 'package:proxyforge/features/update/data/github_release_source.dart';
import 'package:proxyforge/features/update/domain/update_checker.dart';

Future<void> main(List<String> args) async {
  final local = args.isEmpty ? '0.1.0' : args.first;
  final client = http.Client();
  final source = GithubReleaseSource(client: client);
  final tag = await source.latestTag();
  final found = await UpdateChecker(
    source: source,
    currentVersion: local,
  ).check();
  client.close();
  print('GET ${GithubReleaseSource.latestUrl}');
  print('tag publié : ${tag ?? '(aucun)'}');
  print('version locale : $local');
  print(
    found == null
        ? 'pas de bandeau'
        : 'bandeau : « proxyforge $found est disponible »',
  );
}
