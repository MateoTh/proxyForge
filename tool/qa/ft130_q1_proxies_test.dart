// FT-130 (pivot Q1) : une planche de proxies en Silhouette, recto-verso,
// écrite en PDF en français et en anglais, pour relire « Verso » / « Back »
// et la ligne de gabarit. Hors suite : lancé à la main
// (`flutter test tool/qa/ft130_q1_proxies_test.dart`), il écrit dans
// refs/langue-affichage/qa/l3/planches/.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/pdf/native_pdf_writer.dart';
import 'package:proxyforge/features/forge/domain/models/border_color.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';
import 'package:proxyforge/features/forge/domain/sheet_texts.dart';
import 'package:proxyforge/l10n/en/sheet_texts_en.dart';
import 'package:proxyforge/l10n/fr/sheet_texts_fr.dart';

const _out = 'refs/langue-affichage/qa/l3/planches';
final _image = File('refs/maquette/agrandir-img/otj_211.jpg').absolute.path;

void main() {
  setUpAll(() => Directory(_out).createSync(recursive: true));

  final card = ResolvedCard(
    key: const CardKey('otj-211'),
    name: 'Kambal, Profiteering Mayor',
    faces: [
      CardFace(side: FaceSide.front, imageUrl: Uri.parse('https://c/f.png')),
      CardFace(side: FaceSide.back, imageUrl: Uri.parse('https://c/b.png')),
    ],
    borderColor: BorderColor.black,
  );

  for (final (lang, SheetTexts texts) in [
    ('fr', const SheetTextsFr()),
    ('en', const SheetTextsEn()),
  ]) {
    test('proxy sheet $lang', () async {
      await const NativePdfWriter().write(
        pdfPath: '$_out/planche-proxies-$lang.pdf',
        plan: PrintPlanner(texts: texts).plan(
          entries: const [
            DeckEntry(
              qty: 4,
              name: 'Kambal, Profiteering Mayor',
              setCode: 'otj',
              number: '211',
            ),
          ],
          resolved: {card.key: card},
          images: {
            (card.key, FaceSide.front): _image,
            (card.key, FaceSide.back): _image,
          },
          settings: const PrintSettings(
            paper: PaperSize.a4,
            cutLayout: CutLayout.silhouette,
            duplex: Duplex.longEdge,
          ),
        ),
      );
    });
  }
}
