// FT-137 L3 QA (AC-27) : les trois fichiers de coupe à ouvrir dans
// Silhouette Studio, écrits par l'écrivain de l'app depuis le gabarit
// embarqué, pour trois copies de Silhouette en A4 :
//   1. intacte (8 cartes) ;
//   2. sans l'emplacement en bas à droite (7 cartes) ;
//   3. écarts de 3 mm (8 cartes).
// Hors suite : `flutter test tool/qa/ft137_l3_studio3_test.dart` ; écrit
// dans refs/editeur-dispositions/studio3/.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/custom_layout.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';
import 'package:proxyforge/features/forge/domain/studio3_writer.dart';

const _out = 'refs/editeur-dispositions/studio3';

void main() {
  final base = CustomLayout.copyOf(
    CutLayout.silhouette,
    paper: PaperSize.a4,
    bleed: Bleed.mm1,
    id: 's',
    name: 'Silhouette — copie',
  );
  final variants = {
    '1-copie-intacte': base,
    '2-sans-bas-droite': base.toggleBlank((3, 1)),
    '3-ecarts-3mm': base.withGapX(3).withGapY(3),
  };

  setUpAll(() => Directory(_out).createSync(recursive: true));

  for (final MapEntry(key: name, value: layout) in variants.entries) {
    test(name, () {
      expect(exportsCutFile(layout), isTrue);
      expect(PrintPlanner.check(layout, Bleed.mm1).isError, isFalse);
      final cards = cutFileCards(layout);
      final bytes = Studio3Writer().write(
        File(studio3TemplateAsset).readAsBytesSync(),
        cards,
      );
      File('$_out/$name.studio3').writeAsBytesSync(bytes);
      // ignore: avoid_print
      print(
        '$name : ${cards.length} cartes, ${bytes.length} octets ; '
        'première ${cards.first.x.toStringAsFixed(3)} × '
        '${cards.first.y.toStringAsFixed(3)} mm',
      );
    });
  }
}
