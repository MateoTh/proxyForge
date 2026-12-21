// FT-132 QA (AC-14, AC-15, AC-17) : vrais PDF tirés par le planificateur et
// l'écrivain PDF de l'app, une variante par réglage, dans
// refs/reglages-refonte/pdf/. Rendu en images par tool/qa/ft132_pdf_traits.sh.
//
//   flutter test tool/qa/ft132_pdf_traits_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/pdf/native_pdf_writer.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';

const _img = 'refs/maquette/agrandir-img';
const _out = 'refs/reglages-refonte/pdf';

CardFace _face(FaceSide side) =>
    CardFace(side: side, imageUrl: Uri.parse('https://c/${side.name}.png'));

void main() {
  // Une carte à deux faces (avant 2ed_162, arrière avr_86), puis bfz_126.
  final dfc = ResolvedCard(
    key: const CardKey('dfc-1'),
    name: 'Deux faces',
    faces: [_face(FaceSide.front), _face(FaceSide.back)],
  );
  final single = ResolvedCard(
    key: const CardKey('bfz-126'),
    name: 'Simple',
    faces: [_face(FaceSide.front)],
  );
  final entries = [
    const DeckEntry(qty: 1, name: 'Deux faces', setCode: 'dfc', number: '1'),
    const DeckEntry(qty: 1, name: 'Simple', setCode: 'bfz', number: '126'),
  ];
  final images = {
    (dfc.key, FaceSide.front): '$_img/2ed_162.jpg',
    (dfc.key, FaceSide.back): '$_img/avr_86.jpg',
    (single.key, FaceSide.front): '$_img/bfz_126.jpg',
  };
  const base = PrintSettings(
    paper: PaperSize.a4,
    bleed: Bleed.mm1,
    duplex: Duplex.off,
    cutMarks: CutMarks.front,
  );

  final variants = <String, PrintSettings>{
    '1-defaut': base,
    '2-arrondis': base.copyWith(cardMarks: CardMarks.rounded),
    '3-dedans-blanc-05-6mm': base
        .copyWith(
          cardMarkPlacement: CardMarkPlacement.inside,
          cardMarkColor: CardMarkColor.white,
        )
        .withCardMarkWidth(0.5)
        .withCardMarkLength(6),
    '4-les-deux-gris-03': base
        .copyWith(
          cardMarkPlacement: CardMarkPlacement.both,
          cardMarkColor: CardMarkColor.gray,
        )
        .withCardMarkWidth(0.3),
    '5-sans-traits-de-coupe': base.copyWith(cutMarks: CutMarks.none),
    '6-deux-cotes-les-deux': base,
    '7-deux-cotes-avant': base.copyWith(twoSided: TwoSidedPrint.front),
    '8-deux-cotes-arriere': base.copyWith(twoSided: TwoSidedPrint.back),
  };

  setUpAll(() => Directory(_out).createSync(recursive: true));

  for (final MapEntry(key: name, value: settings) in variants.entries) {
    test(name, () async {
      final plan = const PrintPlanner().plan(
        entries: entries,
        resolved: {dfc.key: dfc, single.key: single},
        images: images,
        settings: settings,
      );
      await const NativePdfWriter().write(
        pdfPath: '$_out/$name.pdf',
        plan: plan,
      );
      expect(File('$_out/$name.pdf').existsSync(), isTrue);
    });
  }
}
