// FT-137 L1 QA (AC-11) : vrais PDF tirés de dispositions perso écrites dans
// tool/qa/ft137/settings.json, relu par le codec de l'app, puis planifiées et
// écrites par le planificateur et l'écrivain PDF de l'app, dans
// refs/editeur-dispositions/pdf/. Pages rendues en PNG par
// tool/qa/ft137_pdf_pages.swift.
//
//   flutter test tool/qa/ft137_l1_pdf_test.dart
//   swift tool/qa/ft137_pdf_pages.swift refs/editeur-dispositions/pdf
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/pdf/native_pdf_writer.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';
import 'package:proxyforge/features/forge/domain/settings_codec.dart';

const _img = 'refs/maquette/agrandir-img';
const _out = 'refs/editeur-dispositions/pdf';

CardFace _face() =>
    CardFace(side: FaceSide.front, imageUrl: Uri.parse('https://c/f.png'));

void main() {
  final pictures = [
    for (final f in Directory(_img).listSync().whereType<File>())
      if (f.path.endsWith('.jpg')) f.path,
  ]..sort();

  (
    List<DeckEntry>,
    Map<CardKey, ResolvedCard>,
    Map<(CardKey, FaceSide), String>,
  )
  deck(int n) {
    final entries = <DeckEntry>[];
    final resolved = <CardKey, ResolvedCard>{};
    final images = <(CardKey, FaceSide), String>{};
    for (var i = 0; i < n; i++) {
      final key = CardKey('c-$i');
      resolved[key] = ResolvedCard(key: key, name: 'C$i', faces: [_face()]);
      images[(key, FaceSide.front)] = pictures[i % pictures.length];
      entries.add(DeckEntry(qty: 1, name: 'C$i', setCode: 'c', number: '$i'));
    }
    return (entries, resolved, images);
  }

  final settings = SettingsCodec.decode(
    jsonDecode(File('tool/qa/ft137/settings.json').readAsStringSync()),
    initial: const ForgeSettings(outputDir: '/tmp'),
  )!;

  // (fichier, perso, cartes, réglages en plus)
  final variants =
      <(String, String, int, PrintSettings Function(PrintSettings))>[
        ('1-sans-le-coin-22-cartes', 'sans-le-coin', 22, (p) => p),
        ('2-presse-copie', 'presse', 8, (p) => p),
        ('3-silhouette-calee', 'silhouette-calee', 8, (p) => p),
        (
          '4-silhouette-a3',
          'silhouette-a3',
          16,
          (p) => p.copyWith(paper: PaperSize.a3),
        ),
        (
          '5-recto-verso-decale',
          'recto-verso',
          8,
          (p) => p.copyWith(
            duplex: Duplex.longEdge,
            backImagePath: 'assets/backs/classic.jpg',
          ),
        ),
        (
          '6-ecarts-05-fond-perdu-2',
          'serree',
          9,
          (p) => p.copyWith(bleed: Bleed.mm2),
        ),
      ];

  setUpAll(() => Directory(_out).createSync(recursive: true));

  for (final (name, id, n, adjust) in variants) {
    test(name, () async {
      final print = adjust(settings.print).withLayout(id);
      expect(print.activeLayout?.id, id, reason: 'perso choisie');
      final (entries, resolved, images) = deck(n);
      final plan = const PrintPlanner().plan(
        entries: entries,
        resolved: resolved,
        images: images,
        settings: print,
      );
      await const NativePdfWriter().write(
        pdfPath: '$_out/$name.pdf',
        plan: plan,
      );
      expect(File('$_out/$name.pdf').existsSync(), isTrue);
    });
  }
}
