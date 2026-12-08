import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:proxyforge/features/forge/data/pdf/native_pdf_writer.dart';
import 'package:proxyforge/features/forge/data/web/virtual_files.dart';
import 'package:proxyforge/features/forge/data/web/web_pdf_writer.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';

import '../../../../support/web_fakes.dart';

CardFace face(FaceSide side) =>
    CardFace(side: side, imageUrl: Uri.parse('https://c/${side.name}.png'));

/// PNG 16 × 16, coin haut-gauche transparent si [corner].
Uint8List png(int r, int g, int b, {bool corner = false}) {
  final im = img.Image(width: 16, height: 16, numChannels: 4)
    ..clear(img.ColorRgba8(r, g, b, 255));
  if (corner) im.setPixelRgba(0, 0, 0, 0, 0, 0);
  return img.encodePng(im);
}

const bolt = CardKey('2ed-162');
const dfc = CardKey('isd-51');

/// 2 × Bolt + 1 DFC, A4, recto-verso bord long, dos JPEG : 4 images uniques.
PrintPlan plan(Map<(CardKey, FaceSide), String> images, String back) =>
    const PrintPlanner().plan(
      entries: const [
        DeckEntry(
          qty: 2,
          name: 'Lightning Bolt',
          setCode: '2ed',
          number: '162',
        ),
        DeckEntry(qty: 1, name: 'Delver', setCode: 'isd', number: '51'),
      ],
      resolved: {
        bolt: ResolvedCard(
          key: bolt,
          name: 'Lightning Bolt',
          faces: [face(FaceSide.front)],
        ),
        dfc: ResolvedCard(
          key: dfc,
          name: 'Delver',
          faces: [face(FaceSide.front), face(FaceSide.back)],
        ),
      },
      images: images,
      settings: PrintSettings(
        paper: PaperSize.a4,
        bleed: Bleed.mm1,
        duplex: Duplex.longEdge,
        cutMarks: CutMarks.front,
        backImagePath: back,
      ),
    );

/// EN-005 AC-4 : le cœur PDF est partagé — natif et web écrivent les mêmes
/// octets. Preuve en VM (le code est le même) ; la sortie dart2js est
/// couverte par l'essai de bout en bout (AC-10).
void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('pdf_parity_'));
  tearDown(() => dir.deleteSync(recursive: true));

  final sources = {
    'bolt.png': png(255, 0, 0, corner: true),
    'dfc.png': png(0, 255, 0),
    'dfc-back.png': png(0, 0, 255, corner: true),
    'back.jpg': Uint8List.fromList(
      img.encodeJpg(
        img.Image(width: 16, height: 16, numChannels: 3)
          ..clear(img.ColorRgb8(40, 40, 40)),
      ),
    ),
  };

  test('AC-4 - Native and web writers produce the same PDF', () async {
    String disk(String name) {
      final path = p.join(dir.path, name);
      File(path).writeAsBytesSync(sources[name]!);
      return path;
    }

    final files = await VirtualFiles.open(MemoryBlobs());
    Future<String> virtual(String name) async {
      final path = '/cache/scryfall/$name';
      await files.write(path, sources[name]!);
      return path;
    }

    final nativePath = p.join(dir.path, 'out', 'deck.pdf');
    final native = await const NativePdfWriter().write(
      pdfPath: nativePath,
      plan: plan({
        (bolt, FaceSide.front): disk('bolt.png'),
        (dfc, FaceSide.front): disk('dfc.png'),
        (dfc, FaceSide.back): disk('dfc-back.png'),
      }, disk('back.jpg')),
    );

    final web = await WebPdfWriter(files: files).write(
      pdfPath: '/out/deck.pdf',
      plan: plan({
        (bolt, FaceSide.front): await virtual('bolt.png'),
        (dfc, FaceSide.front): await virtual('dfc.png'),
        (dfc, FaceSide.back): await virtual('dfc-back.png'),
      }, await virtual('back.jpg')),
    );

    final nativeBytes = File(nativePath).readAsBytesSync();
    final webBytes = files.read('/out/deck.pdf');
    expect(webBytes, nativeBytes);
    expect(web.pageCount, native.pageCount);
    expect(web.duplexPages, native.duplexPages);
    expect(web.bytes, webBytes.length);
    expect(web.path, '/out/deck.pdf');
  });

  test('AC-5 - The web writer reports progress after each image', () async {
    final files = await VirtualFiles.open(MemoryBlobs());
    final images = <(CardKey, FaceSide), String>{};
    for (final (key, side, name) in [
      (bolt, FaceSide.front, 'bolt.png'),
      (dfc, FaceSide.front, 'dfc.png'),
      (dfc, FaceSide.back, 'dfc-back.png'),
    ]) {
      await files.write('/cache/scryfall/$name', sources[name]!);
      images[(key, side)] = '/cache/scryfall/$name';
    }
    await files.write('/cache/backs/back.jpg', sources['back.jpg']!);

    final progress = <(int, int)>[];
    await WebPdfWriter(files: files).write(
      pdfPath: '/out/deck.pdf',
      plan: plan(images, '/cache/backs/back.jpg'),
      onProgress: (done, total) => progress.add((done, total)),
    );

    expect(progress, [(1, 4), (2, 4), (3, 4), (4, 4)]);
  });
}
