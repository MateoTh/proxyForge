// SPIKE : même mesure que web_bench, en Dart natif sur un seul fil (repère).
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../features/forge/data/pdf/jpeg_flattener.dart';

Future<void> main() async {
  final client = http.Client();
  final search = await client.get(Uri.parse(
    'https://api.scryfall.com/cards/search?q=set%3Aneo+is%3Abooster&order=set',
  ), headers: {'User-Agent': 'proxyforge-spike/0.1', 'Accept': 'application/json'});
  final data = (jsonDecode(search.body) as Map)['data'] as List;
  final urls = [
    for (final c in data)
      if ((c as Map)['image_uris'] is Map) (c['image_uris'] as Map)['png'] as String,
  ].take(20).toList();
  final pngs = <Uint8List>[];
  for (final u in urls) {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    pngs.add((await client.get(Uri.parse(u), headers: {'User-Agent': 'proxyforge-spike/0.1'})).bodyBytes);
  }
  client.close();
  var total = 0;
  var worst = 0;
  for (final b in pngs) {
    final t = Stopwatch()..start();
    flattenBytes(b, 0x111111);
    total += t.elapsedMilliseconds;
    if (t.elapsedMilliseconds > worst) worst = t.elapsedMilliseconds;
  }
  print('natif : $total ms, ${total ~/ pngs.length} ms/carte, pire $worst ms');
}
