import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/pdf_document.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';

final grid = PrintPlanner.grid(PaperSize.a4, Bleed.mm1);

/// FT-131 : [bleed] faux → la tuile est la carte (part de fond perdu 0).
PrintSlot slotAt(int index, String? path, {bool bleed = true}) => PrintSlot(
  column: index,
  row: 0,
  tile: bleed ? grid.tile(index, 0) : grid.card(index, 0),
  card: grid.card(index, 0),
  imagePath: path,
);

/// Une page dont les emplacements portent [paths] (`null` = vide), tous en
/// fond perdu de 1 mm sauf ceux listés dans [noBleed].
PrintPage pageOf(
  PageSide side,
  List<String?> paths, {
  Set<int> noBleed = const {},
}) => PrintPage(
  side: side,
  slots: [
    for (var i = 0; i < paths.length; i++)
      slotAt(i, paths[i], bleed: !noBleed.contains(i)),
  ],
  cutMarks: const [],
);

PrintPlan planOf(
  List<PrintPage> pages, {
  required int cardCount,
  int duplexPageCount = 0,
}) => PrintPlan(
  grid: grid,
  pages: pages,
  cardCount: cardCount,
  duplexPageCount: duplexPageCount,
);

/// Plan mixte : une planche recto-verso (3 exemplaires, un seul verso) puis
/// une planche en simple face (2 exemplaires).
PrintPlan mixedPlan() => planOf(
  [
    pageOf(PageSide.front, ['/dfc.png', '/a.png', '/b.png']),
    pageOf(PageSide.back, ['/dfc-back.png', null, null]),
    pageOf(PageSide.front, ['/c.png', '/d.png']),
  ],
  cardCount: 5,
  duplexPageCount: 2,
);

void main() {
  group('Scission du plan en documents (FT-054)', () {
    test('AC-1 - Un plan mixte donne un document recto-verso et un recto', () {
      final plan = mixedPlan();

      final documents = plan.documents;

      expect(documents, hasLength(2));
      final duplex = documents.first;
      final simplex = documents.last;
      expect(duplex.kind, PdfDocumentKind.duplex);
      expect(duplex.plan.pages, plan.pages.sublist(0, 2));
      expect(duplex.plan.duplexPageCount, 2);
      expect(duplex.plan.cardCount, 3, reason: 'emplacements de sa page recto');
      expect(simplex.kind, PdfDocumentKind.simplex);
      expect(simplex.plan.pages, plan.pages.sublist(2));
      expect(simplex.plan.duplexPageCount, 0);
      expect(simplex.plan.cardCount, 2);
      // Rien n'est dupliqué ni perdu : la concaténation redonne le plan.
      expect([...duplex.plan.pages, ...simplex.plan.pages], plan.pages);
      expect(duplex.plan.cardCount + simplex.plan.cardCount, plan.cardCount);
      expect(duplex.plan.grid, plan.grid);
      expect(simplex.plan.grid, plan.grid);
    });

    test('AC-1 - Un plan entièrement recto-verso reste un seul document', () {
      final plan = planOf(
        [
          pageOf(PageSide.front, ['/dfc.png', '/e.png']),
          pageOf(PageSide.back, ['/dfc-back.png', '/e-back.png']),
        ],
        cardCount: 2,
        duplexPageCount: 2,
      );

      final documents = plan.documents;

      expect(documents, hasLength(1));
      expect(documents.single.kind, PdfDocumentKind.single);
      expect(documents.single.plan, same(plan));
    });

    test('AC-1 - Un plan sans section recto-verso reste un seul document', () {
      final plan = planOf([
        pageOf(PageSide.front, ['/a.png', '/b.png']),
      ], cardCount: 2);

      final documents = plan.documents;

      expect(documents, hasLength(1));
      expect(documents.single.kind, PdfDocumentKind.single);
      expect(documents.single.plan, same(plan));
    });

    test('AC-1 - Un plan vide donne un document unique sans page', () {
      final plan = planOf(const [], cardCount: 0);

      expect(plan.documents, hasLength(1));
      expect(plan.documents.single.kind, PdfDocumentKind.single);
      expect(plan.documents.single.plan.pages, isEmpty);
    });

    test('AC-2 - Chaque nature porte le suffixe de son fichier', () {
      expect(PdfDocumentKind.single.fileSuffix, '');
      expect(PdfDocumentKind.duplex.fileSuffix, '-recto-verso');
      expect(PdfDocumentKind.simplex.fileSuffix, '-recto');
    });

    test('AC-3 - uniqueImageCount compte les couples (image, fond perdu)', () {
      // FT-131 : le fond perdu est une part de la carte, plus une couleur.
      final plan = planOf([
        // `/a.png` deux fois à 1 mm : une seule image ; sans fond perdu :
        // une autre.
        pageOf(PageSide.front, ['/a.png', '/a.png', '/b.png', null]),
        pageOf(PageSide.front, ['/a.png'], noBleed: {0}),
      ], cardCount: 4);

      expect(plan.uniqueImageCount, 3);
      expect(planOf(const [], cardCount: 0).uniqueImageCount, 0);
    });

    test('AC-3 - Les documents comptent leurs images séparément', () {
      final documents = mixedPlan().documents;

      expect(documents.first.plan.uniqueImageCount, 4);
      expect(documents.last.plan.uniqueImageCount, 2);
    });
  });
}
