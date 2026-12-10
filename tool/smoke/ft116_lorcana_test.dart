// FT-116 AC-10 : fumée sur les vraies sources Lorcana. Hors suite (réseau) :
// lancé à la main, `flutter test tool/smoke/ft116_lorcana_test.dart`. Pour
// chaque passerelle (LorcanaJSON + Ravensburger, puis dreamborn.ink appelé
// avec un en-tête `Origin` pour vérifier le CORS), il charge l'index
// anglais, résout le deck de la fixture en anglais puis en français, liste
// les autres artworks et les langues, télécharge trois images (normale,
// enchantée, Lieu) et les convertit en PNG ; le compte rendu est écrit dans
// refs/multi-jeux/qa/ft116-fumee.txt. Rien d'autre n'entre dans le dépôt.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;
import 'package:proxyforge/features/forge/data/image_edge_sampler.dart';
import 'package:proxyforge/features/forge/data/image_to_png.dart';
import 'package:proxyforge/features/forge/data/lorcana/dreamborn_gateway.dart';
import 'package:proxyforge/features/forge/data/lorcana/lorcana_decklist_parser.dart';
import 'package:proxyforge/features/forge/data/lorcana/lorcana_gateway.dart';
import 'package:proxyforge/features/forge/data/lorcana/lorcana_index_store.dart';
import 'package:proxyforge/features/forge/data/lorcana/lorcana_source.dart';
import 'package:proxyforge/features/forge/data/lorcana/lorcanajson_gateway.dart';
import 'package:proxyforge/features/forge/data/magic/http_scryfall_gateway.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/printing_catalog.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';

const String _origin = 'https://mateoth.github.io';
const Set<String> _allowedHosts = {
  'lorcanajson.org',
  'api.lorcana.ravensburger.com',
  'dreamborn.ink',
  'cdn.dreamborn.ink',
};

/// Client qui note les hôtes contactés et ajoute des en-têtes (l'`Origin`
/// d'un navigateur, pour dreamborn).
class _Probe extends http.BaseClient {
  _Probe(this._inner, {this.extra = const {}});

  final http.Client _inner;
  final Map<String, String> extra;
  final Set<String> hosts = {};
  final Set<String> cors = {};

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    hosts.add(request.url.host);
    if (!_allowedHosts.contains(request.url.host)) {
      throw StateError('Hôte non autorisé : ${request.url.host}');
    }
    request.headers.addAll(extra);
    final response = await _inner.send(request);
    cors.add(
      '${request.url.host} → '
      '${response.headers['access-control-allow-origin'] ?? 'aucun'}',
    );
    return response;
  }
}

/// Octets transférés (compressés) et code HTTP d'un GET.
Future<(int, int)> _transferred(Uri uri, Map<String, String> headers) async {
  final client = HttpClient()..autoUncompress = false;
  try {
    final request = await client.getUrl(uri);
    headers.forEach(request.headers.set);
    request.headers.set('Accept-Encoding', 'gzip');
    final response = await request.close();
    var bytes = 0;
    await for (final chunk in response) {
      bytes += chunk.length;
    }
    return (response.statusCode, bytes);
  } finally {
    client.close();
  }
}

String _format(List<int> b) {
  if (b.length > 3 && b[0] == 0xFF && b[1] == 0xD8) return 'JPEG';
  if (b.length > 3 && b[0] == 0x89 && b[1] == 0x50) return 'PNG';
  if (b.length > 12 && b[8] == 0x57 && b[9] == 0x45) return 'WebP';
  return 'inconnu';
}

void main() {
  test('FT-116 smoke on the real Lorcana sources', () async {
    final out = StringBuffer();
    void log(Object line) {
      out.writeln(line);
      // ignore: avoid_print
      print(line);
    }

    const parser = LorcanaDecklistParser();
    final deck = File('test/fixtures/lorcana/dreamborn_sonic_boom.txt')
        .readAsStringSync();
    final parsed = parser.parse(deck);
    final cardCount = parsed.entries.fold(0, (n, e) => n + e.qty);
    log(
      'FT-116 — fumée du ${DateTime.now().toIso8601String().substring(0, 16)}',
    );
    log(
      'Deck de la fixture : ${parsed.entries.length} lignes, $cardCount '
      'cartes, non reconnues : ${parsed.unrecognized.length}',
    );

    final temp = Directory.systemTemp.createTempSync('ft116_fumee');
    final inner = http.Client();
    final failures = <String>[];

    Future<void> run(
      String label, {
      required _Probe probe,
      required LorcanaGateway Function() build,
      required Uri index,
      required Map<String, String> headers,
    }) async {
      log('');
      log('=== $label ===');
      final (status, bytes) = await _transferred(index, headers);
      log(
        'Index anglais : HTTP $status, ${(bytes / 1024).round()} Ko '
        'transférés (compressé)',
      );
      final clock = Stopwatch()..start();
      final gateway = build();
      final english = await gateway.cards(CardLanguage.en);
      log(
        'Premier chargement : ${english.length} cartes en '
        '${clock.elapsedMilliseconds} ms',
      );
      clock.reset();
      final again = gateway is LorcanaJsonGateway ? build() : gateway;
      await again.cards(CardLanguage.en);
      log(
        'Second chargement (${gateway is LorcanaJsonGateway ? 'disque, '
                  'après metadata.json' : 'mémoire'}) : '
        '${clock.elapsedMilliseconds} ms',
      );

      final source = LorcanaSource(gateway: again);
      clock.reset();
      final result = await source.resolve(parsed.entries);
      final resolvedCards = parsed.entries
          .where((e) => result.resolved.containsKey(e.key))
          .fold(0, (n, e) => n + e.qty);
      log(
        'Deck résolu : ${result.resolved.length} lignes sur '
        '${parsed.entries.length}, $resolvedCards cartes, introuvables : '
        '${result.notFound.map((n) => n.name).toList()} '
        '(${clock.elapsedMilliseconds} ms)',
      );
      for (final e in parsed.entries) {
        final c = result.resolved[e.key];
        if (c != null) log('  ${e.qty} ${e.name} → ${c.set}-${c.number}');
      }
      if (result.notFound.isNotEmpty) failures.add('$label : introuvables');

      clock.reset();
      final fr = await source.localize(
        parsed.entries,
        result.resolved,
        preferred: CardLanguage.fr,
      );
      final french = fr.entries.where((e) => e.resolvedLang == CardLanguage.fr);
      log(
        'En français : ${french.length} lignes, replis anglais : '
        '${fr.fallbacks.length} ${fr.fallbacks.map((f) => '${f.name} '
            '${f.code}').toList()} (${clock.elapsedMilliseconds} ms)',
      );
      for (final e in french.take(3)) {
        log('  ${e.name} → ${fr.resolved[e.key]!.printedName}');
      }
      final frenchName = await source.resolve([
        const DeckEntry(qty: 1, name: 'Elsa - Reine des Neiges'),
      ]);
      log(
        'Nom français « Elsa - Reine des Neiges » → '
        '${frenchName.resolved.values.map((c) => '${c.name} ${c.set}-'
            '${c.number}').toList()}',
      );

      for (final (name, current) in [
        ('Elsa - Snow Queen', '9-53'),
        ('Tinker Bell - Giant Fairy', '9-188'),
      ]) {
        final shown = PrintingCatalog.build(
          await source.printings(lorcanaIdentity(name)),
          current: CardKey(current),
        );
        log(
          'Autres artworks de $name : '
          '${shown.map((v) => '${v.set}-${v.number}'
              '${v.primary.frameEffects.isEmpty ? '' : ' '
                        '${v.primary.frameEffects.single}'}'
              '${v.primary.promo ? ' promo' : ''}').toList()}',
        );
      }
      final languages = await source.printLanguages('9', '53');
      log(
        'Langues de 9-53 : '
        '${languages.map((p) => '${p.lang} ${p.printedName ?? p.name}').toList()}',
      );

      final keys = <String, List<LorcanaCard>>{};
      for (final c in english) {
        keys.putIfAbsent(c.key, () => []).add(c);
      }
      final doubles = keys.entries.where((e) => e.value.length > 1).toList();
      log(
        'Clé p2-26 : ${keys['p2-26']?.map((c) => c.fullName).toList()} ; '
        'clés en double : ${doubles.length} '
        '${doubles.map((e) => e.key).toList()}',
      );
      final unread = [
        for (final c in english)
          if (parser.parseLine('4 ${c.fullName}')?.name != c.fullName)
            c.fullName,
      ];
      log(
        'Noms de l\'index relus par le parser : '
        '${english.length - unread.length} sur ${english.length}'
        '${unread.isEmpty ? '' : ' ; non relus : ${unread.toSet().toList()}'}',
      );
      if (unread.isNotEmpty) failures.add('$label : noms non relus');
      final kinds = <LorcanaKind, int>{};
      for (final c in english) {
        kinds[c.kind] = (kinds[c.kind] ?? 0) + 1;
      }
      log(
        'Cadres : ${kinds.entries.map((e) => '${e.key.name} ${e.value}').join(', ')} ; '
        'Lieux : ${english.where((c) => c.location).length}',
      );

      final sampler = ImageEdgeSampler(
        read: (url) async =>
            (await probe.get(Uri.parse(url), headers: headers)).bodyBytes,
      );
      for (final (what, key) in [
        ('normale', '9-53'),
        ('enchantée', '1-207'),
        ('Lieu', '3-32'),
      ]) {
        final card = keys[key]!.first;
        clock.reset();
        final response = await probe.get(card.imageUrl, headers: headers);
        final download = clock.elapsedMilliseconds;
        final raw = response.bodyBytes;
        clock.reset();
        final png = needsPngConversion(raw) ? decodeToPng(raw) : raw;
        final convert = clock.elapsedMilliseconds;
        final image = png == null
            ? null
            : img.decodePng(Uint8List.fromList(png));
        final edge = await sampler.sample(card.imageUrl.toString());
        log(
          'Image $what $key (${card.fullName}) : HTTP ${response.statusCode}, '
          '${_format(raw)} ${(raw.length / 1024).round()} Ko en $download ms ; '
          '${image?.width} × ${image?.height} px ; PNG '
          '${png == null ? 'illisible' : '${(png.length / 1024).round()} Ko'} '
          'en $convert ms ; bord : ${edge?.name}',
        );
        if (response.statusCode != 200 || image == null) {
          failures.add('$label : image $key');
        }
      }
      log('Hôtes contactés : ${probe.hosts.toList()..sort()}');
      log(
        'CORS (access-control-allow-origin) : ${probe.cors.toList()..sort()}',
      );
    }

    const userAgent = {'User-Agent': HttpScryfallGateway.userAgent};
    final desktop = _Probe(inner);
    await run(
      'LorcanaJSON + Ravensburger (desktop, mobile)',
      probe: desktop,
      build: () => LorcanaJsonGateway(
        client: desktop,
        store: DiskLorcanaIndexStore(temp),
      ),
      index: LorcanaJsonGateway.indexUri(CardLanguage.en),
      headers: userAgent,
    );
    final indexFile = File('${temp.path}/allCards_en.json');
    log(
      'Index anglais sur disque : '
      '${(indexFile.lengthSync() / 1024 / 1024).toStringAsFixed(1)} Mo',
    );

    const origin = {'Origin': _origin};
    final web = _Probe(inner, extra: origin);
    await run(
      'dreamborn.ink (web, Origin: $_origin)',
      probe: web,
      build: () => DreambornGateway(client: web),
      index: DreambornGateway.cardsUri(CardLanguage.en),
      headers: origin,
    );

    inner.close();
    temp.deleteSync(recursive: true);
    log('');
    log(failures.isEmpty ? 'Résultat : OK' : 'Résultat : ÉCHECS $failures');
    final report = File('refs/multi-jeux/qa/ft116-fumee.txt')
      ..createSync(recursive: true);
    report.writeAsStringSync(out.toString());
    expect(failures, isEmpty);
  }, timeout: const Timeout(Duration(minutes: 10)));
}
