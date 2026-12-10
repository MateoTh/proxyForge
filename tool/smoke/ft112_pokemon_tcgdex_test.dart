// FT-112 AC-7 : fumée sur le vrai TCGdex. Hors suite (réseau) : lancé à la
// main, `flutter test tool/smoke/ft112_pokemon_tcgdex_test.dart`. Il résout
// le deck Limitless de la fixture en anglais puis en français, liste les
// autres artworks de Charizard ex, lit la couleur de bordure de deux images
// réelles et mesure l'arrondi des coins ; le compte rendu est écrit dans
// refs/multi-jeux/qa/ft112-fumee.txt.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;
import 'package:proxyforge/features/forge/data/image_edge_sampler.dart';
import 'package:proxyforge/features/forge/data/pokemon/http_tcgdex_gateway.dart';
import 'package:proxyforge/features/forge/data/pokemon/pokemon_decklist_parser.dart';
import 'package:proxyforge/features/forge/data/pokemon/tcgdex_source.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';

void main() {
  test('FT-112 smoke on api.tcgdex.net', () async {
    final out = StringBuffer();
    void log(Object line) {
      out.writeln(line);
      // ignore: avoid_print
      print(line);
    }

    final client = http.Client();
    final source = TcgdexSource(gateway: HttpTcgdexGateway(client: client));
    final deck = File('test/fixtures/pokemon/limitless_32026.txt')
        .readAsStringSync();
    final parsed = const PokemonDecklistParser().parse(deck);
    log(
      'Lignes : ${parsed.entries.length}, non reconnues : '
      '${parsed.unrecognized.length}',
    );

    final clock = Stopwatch()..start();
    final result = await source.resolve(parsed.entries);
    log(
      'Résolues : ${result.resolved.length}, introuvables : '
      '${result.notFound.map((n) => '${n.name} ${n.setCode} ${n.number}').toList()} '
      '(${clock.elapsed.inMilliseconds} ms)',
    );
    for (final e in parsed.entries) {
      final c = result.resolved[e.key];
      if (c == null) continue;
      final swapped = '${c.set}-${c.number}' != e.printKey.value;
      log(
        '  ${e.qty} ${e.name} ${e.setCode?.toUpperCase()} ${e.number}'
        ' → ${c.name} ${c.set?.toUpperCase()} ${c.number}'
        '${swapped ? '  (autre impression : sans image)' : ''}',
      );
    }

    clock.reset();
    final fr = await source.localize(
      parsed.entries,
      result.resolved,
      preferred: CardLanguage.fr,
    );
    final french = fr.entries.where((e) => e.resolvedLang == CardLanguage.fr);
    log(
      'Français : ${french.length} lignes, repli anglais : '
      '${fr.fallbacks.map((f) => '${f.name} ${f.code}').toList()} '
      '(${clock.elapsed.inMilliseconds} ms)',
    );
    for (final e in french.take(5)) {
      log('  ${e.name} → ${fr.resolved[e.key]!.printedName}');
    }

    const charizard = 'Charizard ex|330|Burning Darkness|Infernal Reign';
    clock.reset();
    final printings = await source.printings(charizard);
    log(
      'Charizard ex (OBF 125), autres artworks : '
      '${printings.map((p) => '${p.set.toUpperCase()} ${p.number}').toList()} '
      '(${clock.elapsed.inMilliseconds} ms)',
    );
    final languages = await source.printLanguages('obf', '125');
    log(
      'Langues de OBF 125 : ${languages.map((p) => '${p.lang} ${p.printedName ?? p.name}').toList()}',
    );

    final sampler = ImageEdgeSampler(
      read: (url) async => (await client.get(Uri.parse(url))).bodyBytes,
    );
    for (final (label, url) in [
      (
        'OBF 125 (Écarlate et Violet)',
        'https://assets.tcgdex.net/en/sv/sv03/125/high.png',
      ),
      (
        'FLF 11 (XY, bordure rognée)',
        'https://assets.tcgdex.net/en/xy/xy2/11/high.png',
      ),
      (
        'GRI 167 (Soleil et Lune, bordure jaune)',
        'https://assets.tcgdex.net/en/sm/sm2/167/high.png',
      ),
      (
        'BS 4 (Set de base)',
        'https://assets.tcgdex.net/en/base/base1/4/high.png',
      ),
      (
        'PAL 278 (énergie, full art)',
        'https://assets.tcgdex.net/en/sv/sv02/278/high.png',
      ),
    ]) {
      log('Bordure $label : ${(await sampler.sample(url))?.name}');
    }

    final bytes = (await client.get(
      Uri.parse('https://assets.tcgdex.net/en/sv/sv03/125/high.png'),
    )).bodyBytes;
    final image = img.decodeImage(bytes)!;
    var corner = 0;
    while (corner < image.width ~/ 4 &&
        image.getPixel(corner, 0).a <
            128 * image.getPixel(0, 0).maxChannelValue / 255) {
      corner++;
    }
    log(
      'Image ${image.width} × ${image.height} px ; premier pixel opaque du '
      'bord haut à $corner px = '
      '${(corner * 63 / image.width).toStringAsFixed(2)} mm',
    );

    client.close();
    final report = File('refs/multi-jeux/qa/ft112-fumee.txt')
      ..createSync(recursive: true);
    report.writeAsStringSync(out.toString());
    expect(result.notFound, isEmpty);
  }, timeout: const Timeout(Duration(minutes: 5)));
}
