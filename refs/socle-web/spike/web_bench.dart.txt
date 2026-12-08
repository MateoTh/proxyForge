// SPIKE web (jetable) : mesure, dans le navigateur, le coût du traitement
// d'image de la génération PDF (aplatissement PNG → JPEG de FT-011) sur de
// vraies images Scryfall. Point d'entrée séparé : -t lib/spike/web_bench.dart.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../features/forge/data/pdf/jpeg_flattener.dart';

const _n = 20;

void main() => runApp(const MaterialApp(home: _Bench()));

class _Bench extends StatefulWidget {
  const _Bench();
  @override
  State<_Bench> createState() => _BenchState();
}

class _BenchState extends State<_Bench> {
  final _log = <String>[];
  bool _running = false;

  void _say(String s) {
    // ignore: avoid_print
    print('[bench] $s');
    setState(() => _log.add(s));
  }

  Future<void> _run() async {
    setState(() {
      _running = true;
      _log.clear();
    });
    final client = http.Client();
    final search = await client.get(Uri.parse(
      'https://api.scryfall.com/cards/search?q=set%3Aneo+is%3Abooster&order=set',
    ));
    final data = (jsonDecode(search.body) as Map)['data'] as List;
    final urls = [
      for (final c in data)
        if ((c as Map)['image_uris'] is Map) (c['image_uris'] as Map)['png'] as String,
    ].take(_n).toList();
    _say('${urls.length} cartes, téléchargement…');
    final sw = Stopwatch()..start();
    final pngs = <Uint8List>[];
    for (final u in urls) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
      pngs.add((await client.get(Uri.parse(u))).bodyBytes);
    }
    final mb = pngs.fold<int>(0, (a, b) => a + b.length) / 1e6;
    _say('téléchargé ${mb.toStringAsFixed(1)} Mo en ${sw.elapsedMilliseconds} ms');
    var total = 0;
    var worst = 0;
    var out = 0;
    for (var i = 0; i < pngs.length; i++) {
      final t = Stopwatch()..start();
      final flat = flattenBytes(pngs[i], 0x111111);
      final ms = t.elapsedMilliseconds;
      total += ms;
      if (ms > worst) worst = ms;
      out += flat.bytes.length;
      if (i == 0) _say('1re carte : ${flat.width}×${flat.height}, $ms ms');
      await Future<void>.delayed(Duration.zero);
    }
    _say('aplatissement : $total ms au total, ${total ~/ pngs.length} ms/carte, '
        'pire $worst ms (fil de l\'interface bloqué d\'autant)');
    _say('JPEG produits : ${(out / 1e6).toStringAsFixed(1)} Mo');
    _say('FIN');
    setState(() => _running = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FilledButton(
            key: const Key('run'),
            onPressed: _running ? null : _run,
            child: const Text('Lancer'),
          ),
          if (_running) const LinearProgressIndicator(),
          for (final l in _log) Text(l),
        ],
      ),
    ),
  );
}
