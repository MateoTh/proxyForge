// FT-119 AC-10 : fumée sur les vraies sources d'images de Riftbound. Hors
// suite (réseau) : lancé à la main,
// `flutter test tool/smoke/ft119_riftbound_test.dart`. Il résout les deux
// exports Piltover Archive de fixture sur le vrai catalogue embarqué (sans
// réseau), télécharge une poignée d'images sur `cmsassets.rgpub.io` (dont un
// Battlefield demandé tourné et un Battlefield déjà servi tourné) et les
// mêmes sur `static.dotgg.gg` avec un en-tête `Origin`, liste les impressions
// de la Legend Volibear et lit la couleur de bord de trois cartes ; le compte
// rendu est écrit dans refs/multi-jeux/qa/ft119-fumee.txt.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;
import 'package:proxyforge/features/forge/data/image_edge_sampler.dart';
import 'package:proxyforge/features/forge/data/image_to_png.dart';
import 'package:proxyforge/features/forge/data/riftbound/riftbound_catalog.dart';
import 'package:proxyforge/features/forge/data/riftbound/riftbound_decklist_parser.dart';
import 'package:proxyforge/features/forge/data/riftbound/riftbound_images.dart';
import 'package:proxyforge/features/forge/data/riftbound/riftbound_source.dart';

void main() {
  test('FT-119 smoke on cmsassets.rgpub.io and static.dotgg.gg', () async {
    final out = StringBuffer();
    void log(Object line) {
      out.writeln(line);
      // ignore: avoid_print
      print(line);
    }

    final catalog = RiftboundCatalog.parse(
      File(riftboundCatalogAsset).readAsStringSync(),
    );
    log(
      'Catalogue embarqué : ${catalog.cards.length} cartes, '
      '${catalog.sets.length} extensions, '
      '${catalog.cards.where((c) => c.dotgg != null).length} images DotGG.',
    );
    final riot = RiftboundSource(catalog: () async => catalog);
    final web = RiftboundSource(
      catalog: () async => catalog,
      images: RiftboundImages.dotgg,
    );
    const parser = RiftboundDecklistParser();
    var notFound = 0;
    for (final deck in [
      'piltover_volibear.txt',
      'piltover_akali_sideboard.txt',
    ]) {
      final parsed = parser.parse(
        File('test/fixtures/riftbound/$deck').readAsStringSync(),
      );
      for (final (label, source) in [('Riot', riot), ('DotGG', web)]) {
        final result = await source.resolve(parsed.entries);
        notFound += result.notFound.length;
        log(
          '$deck ($label) : ${parsed.entries.length} lignes, non reconnues : '
          '${parsed.unrecognized.length}, résolues : '
          '${result.resolved.length}, introuvables : '
          '${result.notFound.map((n) => n.name).toList()}',
        );
      }
    }

    final client = http.Client();
    var failures = 0;

    /// Télécharge [url] ; rend l'image décodée, ou `null` (compté en échec).
    Future<img.Image?> fetch(
      String label,
      Uri url, {
      Map<String, String> headers = const {},
      bool wantCors = false,
      String format = 'PNG',
    }) async {
      final response = await client.get(url, headers: headers);
      final bytes = response.bodyBytes;
      final isPng =
          bytes.length > 4 &&
          bytes[0] == 0x89 &&
          bytes[1] == 0x50 &&
          bytes[2] == 0x4E &&
          bytes[3] == 0x47;
      final isWebp = needsPngConversion(bytes) && bytes[0] == 0x52;
      final image = response.statusCode == 200
          ? img.decodeImage(Uint8List.fromList(bytes))
          : null;
      final cors = response.headers['access-control-allow-origin'];
      final ok =
          response.statusCode == 200 &&
          image != null &&
          image.height > image.width &&
          (format == 'PNG' ? isPng : isWebp) &&
          (!wantCors || cors != null);
      if (!ok) failures++;
      log(
        '  ${ok ? 'OK ' : 'KO '} $label : ${response.statusCode}, '
        '${isPng ? 'PNG' : (isWebp ? 'WebP' : '?')}, '
        '${image == null ? '?' : '${image.width} × ${image.height}'}, '
        '${(bytes.length / 1024).round()} Ko'
        '${wantCors ? ', Access-Control-Allow-Origin: $cors' : ''}'
        '${format == 'WebP' && isWebp ? ', converti en PNG : ${decodeToPng(bytes) != null}' : ''}',
      );
      return image;
    }

    // Legend, champion, carte courante, Battlefield en paysage (demandé
    // tourné), Battlefield de SFD (déjà servi tourné), rune.
    const sample = [
      ('ogn', '249'),
      ('ogn', '036'),
      ('ogn', '001'),
      ('ogn', '284'),
      ('sfd', '207'),
      ('rad', 'r04'),
    ];
    log('Images officielles (cmsassets.rgpub.io) :');
    final downloaded = <String, img.Image>{};
    for (final (set, number) in sample) {
      final card = catalog.byCode(set, number)!;
      final url = RiftboundImages.riot.print(card)!;
      final image = await fetch(
        '${set.toUpperCase()}-$number ${catalog.displayName(card)} '
        '(${card.type}, catalogue ${card.width} × ${card.height}'
        '${url.hasQuery ? ', ?${url.query}' : ''})',
        url,
      );
      if (image != null) downloaded['$set-$number'] = image;
    }
    final obelisk = catalog.byCode('ogn', '284')!;
    await fetch(
      'vignette OGN-284 (?${RiftboundImages.riot.thumbnail(obelisk)!.query})',
      RiftboundImages.riot.thumbnail(obelisk)!,
      format: 'WebP',
    );

    log('Images DotGG (static.dotgg.gg), en-tête Origin :');
    for (final (set, number) in sample) {
      final card = catalog.byCode(set, number)!;
      await fetch(
        '${set.toUpperCase()}-$number ${card.dotgg}',
        RiftboundImages.dotgg.print(card)!,
        headers: const {'Origin': 'https://example.org'},
        wantCors: true,
        format: 'WebP',
      );
    }

    final printings = await riot.printings('relentless storm');
    log(
      'Legend Volibear, impressions : '
      '${printings.map((p) => '${p.set.toUpperCase()}-${p.number}').toList()}',
    );

    final sampler = ImageEdgeSampler(
      read: (url) async => (await client.get(Uri.parse(url))).bodyBytes,
    );
    for (final (label, set, number) in [
      ('carte courante OGN-001', 'ogn', '001'),
      ('champion OGN-036', 'ogn', '036'),
      ('Battlefield OGN-284 (tourné)', 'ogn', '284'),
    ]) {
      final url = RiftboundImages.riot.print(catalog.byCode(set, number)!)!;
      log('Bord $label : ${(await sampler.sample('$url'))?.name}');
    }

    final common = downloaded['ogn-001'];
    if (common != null) {
      var corner = 0;
      while (corner < common.width ~/ 4 &&
          common.getPixel(corner, 0).a <
              128 * common.getPixel(0, 0).maxChannelValue / 255) {
        corner++;
      }
      log(
        'OGN-001 : ${common.width} × ${common.height} px ; premier pixel '
        'opaque du bord haut à $corner px = '
        '${(corner * 63 / common.width).toStringAsFixed(2)} mm',
      );
    }

    client.close();
    log('Échecs : $failures ; introuvables : $notFound');
    final report = File('refs/multi-jeux/qa/ft119-fumee.txt')
      ..createSync(recursive: true);
    report.writeAsStringSync(out.toString());
    expect(notFound, 0);
    expect(failures, 0);
  }, timeout: const Timeout(Duration(minutes: 5)));
}
