// FT-139 QA (AC-3, AC-4) : vrais PDF d'un deck où Valki fait exception
// (« Avant », puis « Arrière »), avec et sans recto-verso, dans
// refs/deux-cotes-par-carte/pdf/. La decklist est lue par l'analyseur :
// l'exception vient du suffixe de sa ligne.
//
//   flutter test tool/qa/ft139_pdf_valki_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/pdf/native_pdf_writer.dart';
import 'package:proxyforge/features/forge/domain/decklist_parser.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';
import 'package:proxyforge/features/forge/domain/printed_sides.dart';

const _img = 'refs/maquette/agrandir-img';
const _out = 'refs/deux-cotes-par-carte/pdf';

/// Valki (deux exemplaires, le premier en exception [tag], Q8), Delver of Secrets (deux
/// faces, suit le réglage) et Zulaport Cutthroat (une face). Les images
/// d'arrière et de Delver sont d'autres cartes de la maquette.
String _deck(String tag) =>
    '1 Valki, God of Lies (KHM) 114$tag\n'
    '1 Valki, God of Lies (KHM) 114\n'
    '1 Delver of Secrets (ISD) 51\n'
    '1 Zulaport Cutthroat (BFZ) 126\n';

const _files = {
  ('khm-114', FaceSide.front): 'khm_114.jpg',
  ('khm-114', FaceSide.back): 'war_94.jpg',
  ('isd-51', FaceSide.front): 'avr_86.jpg',
  ('isd-51', FaceSide.back): 'mh3_275.jpg',
  ('bfz-126', FaceSide.front): 'bfz_126.jpg',
};

void main() {
  final resolved = {
    for (final (key, name, dfc) in const [
      ('khm-114', 'Valki, God of Lies', true),
      ('isd-51', 'Delver of Secrets', true),
      ('bfz-126', 'Zulaport Cutthroat', false),
    ])
      CardKey(key): ResolvedCard(
        key: CardKey(key),
        name: name,
        faces: [
          for (final side in [FaceSide.front, if (dfc) FaceSide.back])
            CardFace(side: side, imageUrl: Uri.parse('https://c/$key.png')),
        ],
      ),
  };

  setUpAll(() => Directory(_out).createSync(recursive: true));

  for (final (mode, duplex) in [
    ('sans-recto-verso', Duplex.off),
    ('avec-recto-verso', Duplex.longEdge),
  ]) {
    for (final (name, tag) in [
      ('reglage', ''),
      ('valki-avant', ' [côtés: avant]'),
      ('valki-arriere', ' [côtés: arrière]'),
    ]) {
      test('$mode $name', () async {
        final settings = PrintSettings(
          paper: PaperSize.a4,
          bleed: Bleed.mm1,
          duplex: duplex,
          cutMarks: CutMarks.front,
        );
        final entries = const DecklistParser().parse(_deck(tag)).entries;
        // Seules les faces imprimées sont sur le disque (Q7).
        final printed = printedFaces(entries, resolved, settings.twoSided);
        final plan = const PrintPlanner().plan(
          entries: entries,
          resolved: resolved,
          images: {
            for (final (key, side) in printed)
              (key, side): '$_img/${_files[(key.value, side)]}',
          },
          settings: settings,
        );
        await const NativePdfWriter().write(
          pdfPath: '$_out/$mode-$name.pdf',
          plan: plan,
        );
        expect(File('$_out/$mode-$name.pdf').existsSync(), isTrue);
      });
    }
  }
}
