import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:proxyforge/features/forge/data/pdf/native_pdf_writer.dart';
import 'package:proxyforge/features/forge/domain/models/border_color.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/models/related_part.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';

/// FT-060 AC-4 : empreinte du PDF de référence, relevée sur le HEAD de départ
/// (7d750a7) avant toute modification de `lib/`. En `Neutre`, elle ne change
/// pas : même octets, JPEG sources passés tels quels, fonds perdus intacts.
const int referenceLength = 7929;
const String referenceDigest = 'a148ed3a6cddd16a';

/// FNV-1a 64 bits : empreinte stable, sans dépendance.
String fnv1a(Uint8List bytes) {
  var h = BigInt.parse('cbf29ce484222325', radix: 16);
  final prime = BigInt.parse('100000001b3', radix: 16);
  final mask = (BigInt.one << 64) - BigInt.one;
  for (final b in bytes) {
    h = ((h ^ BigInt.from(b)) * prime) & mask;
  }
  return h.toRadixString(16).padLeft(16, '0');
}

CardFace face(FaceSide side) =>
    CardFace(side: side, imageUrl: Uri.parse('https://c/${side.name}.png'));

void main() {
  late Directory dir;
  late String jpgFront;
  late String pngFront;
  late String tokenPng;
  late String backJpg;

  String write(String name, List<int> bytes) {
    final path = p.join(dir.path, name);
    File(path).writeAsBytesSync(bytes);
    return path;
  }

  List<int> pngAlpha(int r, int g, int b) {
    final im = img.Image(width: 16, height: 16, numChannels: 4)
      ..clear(img.ColorRgba8(r, g, b, 255));
    im.setPixelRgba(0, 0, 0, 0, 0, 0);
    return img.encodePng(im);
  }

  List<int> jpg(int r, int g, int b) => img.encodeJpg(
    img.Image(width: 16, height: 16, numChannels: 3)
      ..clear(img.ColorRgb8(r, g, b)),
  );

  setUp(() {
    dir = Directory.systemTemp.createTempSync('proxyforge_color_');
    jpgFront = write('kambal.jpg', jpg(160, 100, 80));
    pngFront = write('gold.png', pngAlpha(90, 140, 200));
    tokenPng = write('token.png', pngAlpha(30, 180, 60));
    backJpg = write('back.jpg', jpg(40, 40, 40));
  });
  tearDown(() => dir.deleteSync(recursive: true));

  /// Plan de référence : une carte JPEG à bordure noire, une carte PNG alpha à
  /// bordure dorée, un jeton, un dos JPEG ; A4 1 mm, recto-verso bord long.
  PrintPlan referencePlan() {
    final kambal = ResolvedCard(
      key: const CardKey('otj-211'),
      name: 'Kambal',
      faces: [face(FaceSide.front)],
    );
    final gold = ResolvedCard(
      key: const CardKey('c21-336'),
      name: 'Gold',
      faces: [face(FaceSide.front)],
      borderColor: BorderColor.gold,
    );
    final token = ResolvedCard(
      key: const CardKey('totj-4'),
      name: 'Treasure',
      faces: [face(FaceSide.front)],
      kind: CardKind.token,
    );
    return const PrintPlanner().plan(
      entries: const [
        DeckEntry(qty: 1, name: 'Kambal', setCode: 'otj', number: '211'),
        DeckEntry(qty: 1, name: 'Gold', setCode: 'c21', number: '336'),
        DeckEntry(qty: 1, name: 'Treasure', setCode: 'totj', number: '4'),
      ],
      resolved: {kambal.key: kambal, gold.key: gold, token.key: token},
      images: {
        (kambal.key, FaceSide.front): jpgFront,
        (gold.key, FaceSide.front): pngFront,
        (token.key, FaceSide.front): tokenPng,
      },
      settings: PrintSettings(paper: PaperSize.a4, backImagePath: backJpg),
    );
  }

  test('AC-4 - Neutral writes the same PDF as the starting HEAD', () async {
    final out = p.join(dir.path, 'ref.pdf');
    await const NativePdfWriter().write(pdfPath: out, plan: referencePlan());
    final bytes = File(out).readAsBytesSync();

    expect(bytes.length, referenceLength);
    expect(fnv1a(bytes), referenceDigest);
  });

  test('AC-4 - Neutral embeds JPEG sources byte for byte', () async {
    final out = p.join(dir.path, 'ref.pdf');
    await const NativePdfWriter().write(pdfPath: out, plan: referencePlan());
    final text = latin1.decode(File(out).readAsBytesSync());

    for (final source in [jpgFront, backJpg]) {
      final raw = latin1.decode(File(source).readAsBytesSync());
      expect(text.contains(raw), isTrue, reason: p.basename(source));
    }
  });
}
