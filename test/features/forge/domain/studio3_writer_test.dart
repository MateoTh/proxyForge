// FT-137 L3 : fichier de coupe `.studio3` écrit depuis le gabarit SCM
// embarqué (AC-23, AC-24), relu par le lecteur des tests
// (`test/support/studio3_reader.dart`).
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/game/card_format.dart';
import 'package:proxyforge/features/forge/domain/models/custom_layout.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/studio3_writer.dart';

import '../../../support/studio3_reader.dart';

final Uint8List _template = File(studio3TemplateAsset).readAsBytesSync();

CustomLayout _silhouette({String name = 'Silhouette serrée'}) =>
    CustomLayout.copyOf(
      CutLayout.silhouette,
      paper: PaperSize.a4,
      bleed: Bleed.mm1,
      id: 's',
      name: name,
    );

Uint8List _write(List<RectMm> cards, {int seed = 1}) =>
    Studio3Writer(random: math.Random(seed)).write(_template, cards);

/// La forme de [f] la plus proche de [card] (coin haut gauche).
Studio3Shape _near(Studio3File f, RectMm card) => f.shapes.reduce(
  (a, b) =>
      ((a.left - card.x).abs() + (a.top - card.y).abs()) <=
          ((b.left - card.x).abs() + (b.top - card.y).abs())
      ? a
      : b,
);

/// Origine de la coupe GPGL dans le gabarit (mm) : écart entre la forme en
/// haut à gauche de la section 0 et sa coupe.
(double, double) _gpglOrigin(Studio3File f, int section) {
  final shape = f.shapes.reduce(
    (a, b) => a.left + a.top <= b.left + b.top ? a : b,
  );
  final cut = f
      .cutShapes(section)
      .reduce((a, b) => a.minX + a.minY <= b.minX + b.minY ? a : b);
  return (shape.left - cut.minX / 20, shape.top - cut.minY / 20);
}

void main() {
  group('gabarit embarqué', () {
    test('SCM a4-standard-v5 : 8 formes de 63 × 88, compteur 9, tailles '
        'cohérentes', () {
      final f = Studio3File.parse(_template);
      expect(f.sectionsTotal + 1024, _template.length);
      expect(f.shapes, hasLength(8));
      for (final s in f.shapes) {
        expect(s.width, closeTo(63, 0.01));
        expect(s.height, closeTo(88, 0.01));
      }
      expect(f.layerCounter, 9);
      expect(f.cutShapes(5), hasLength(8));
      expect(f.cutShapes(6), hasLength(8));
    });

    test('la licence MIT de SCM est embarquée', () {
      final licence = File('assets/licenses/silhouette-card-maker-MIT.txt')
          .readAsStringSync();
      expect(licence, contains('MIT License'));
      expect(licence, contains('Alan Cha'));
      expect(
        File('assets/licenses/NOTICE.txt').readAsStringSync(),
        contains('Silhouette Card Maker'),
      );
    });
  });

  group('AC-23 écriture', () {
    // Scénario de la spec : « Silhouette serrée » en A4, emplacement 8 vide.
    final layout = _silhouette().toggleBlank((3, 1));
    final cards = cutFileCards(layout);
    late Studio3File f;
    setUpAll(() => f = Studio3File.parse(_write(cards)));

    test('7 formes aux traits de coupe des emplacements 1 à 7, à 0,01 mm', () {
      expect(cards, hasLength(7));
      expect(f.shapes, hasLength(7));
      for (final card in cards) {
        final s = _near(f, card);
        expect(s.left, closeTo(card.x, 0.01));
        expect(s.top, closeTo(card.y, 0.01));
        expect(s.right, closeTo(card.right, 0.01));
        expect(s.bottom, closeTo(card.bottom, 0.01));
        expect(s.points, 12);
      }
    });

    test('compteur du calque = formes + 1 ; sections + 1 024 = taille', () {
      expect(f.layerCounter, 8);
      expect(f.sectionsTotal + 1024, f.bytes.length);
      expect(f.section4Head, f.sectionSizes[5]);
    });

    test('matrice et centre suivent le contour (comme les essais 1 et 3) ; '
        'chaque carte reprend la fiche la plus proche', () {
      // Les 8 fiches du gabarit ont la même matrice : une fiche gardée la
      // déplace d'autant que son contour, ici de moins de 0,1 mm.
      final template = {
        for (final t in Studio3File.parse(_template).shapes) t.id: t,
      };
      for (final s in f.shapes) {
        final t = template[s.id]!;
        expect(s.tx - t.tx, closeTo(s.left - t.left, 0.001));
        expect(s.ty - t.ty, closeTo(s.top - t.top, 0.001));
        expect((s.left - t.left).abs(), lessThan(0.1));
        expect((s.top - t.top).abs(), lessThan(0.1));
        expect(s.cx, closeTo((s.left + s.right) / 2, 0.01));
        expect(s.cy, closeTo((s.top + s.bottom) / 2, 0.01));
      }
    });

    for (final section in [5, 6]) {
      test('coupe de la section $section réécrite : 7 contours à leur place, '
          'à 0,05 mm', () {
        final (ox, oy) = _gpglOrigin(Studio3File.parse(_template), section);
        final cuts = f.cutShapes(section);
        expect(cuts, hasLength(7));
        for (final card in cards) {
          final c = cuts.reduce(
            (a, b) =>
                ((a.minX / 20 + ox - card.x).abs() +
                        (a.minY / 20 + oy - card.y).abs()) <=
                    ((b.minX / 20 + ox - card.x).abs() +
                        (b.minY / 20 + oy - card.y).abs())
                ? a
                : b,
          );
          expect(c.minX / 20 + ox, closeTo(card.x, 0.051));
          expect(c.minY / 20 + oy, closeTo(card.y, 0.051));
          expect(c.maxX / 20 + ox, closeTo(card.right, 0.051));
          expect(c.maxY / 20 + oy, closeTo(card.bottom, 0.051));
        }
        // Le préambule (recherche des repères) et la fin restent ceux du
        // gabarit.
        final before = Studio3File.parse(_template).commands(section);
        final after = f.commands(section);
        final head = before.indexWhere((c) => c.startsWith('BZ0,'));
        expect(after.take(head), before.take(head));
        expect(after.last, before.last);
        expect(after.where((c) => c.startsWith('TB123,')), [
          before.firstWhere((c) => c.startsWith('TB123,')),
        ]);
      });
    }

    test('les fiches gardées conservent série et identifiant ; aucune '
        'série ni aucun identifiant en double', () {
      final ids = f.shapes.map((s) => s.id).toSet();
      final serials = f.shapes.map((s) => s.serial).toSet();
      expect(ids, hasLength(7));
      expect(serials, hasLength(7));
      final original = Studio3File.parse(_template).shapes.map((s) => s.id);
      expect(ids.every(original.contains), isTrue);
    });

    test('Q11 : le décalage (calage de l\'impression) ne déplace pas la '
        'coupe', () {
      final shifted = layout.withOffsetX(-0.05).withOffsetY(0.15);
      expect(cutFileCards(shifted), cards);
    });

    test('même graine, mêmes octets', () {
      expect(_write(cards, seed: 7), _write(cards, seed: 7));
    });
  });

  test('AC-24 copie de Silhouette non modifiée : les formes tombent aux '
      'positions du gabarit SCM à 0,1 mm près', () {
    final template = Studio3File.parse(_template).shapes;
    final f = Studio3File.parse(_write(cutFileCards(_silhouette())));
    expect(f.shapes, hasLength(8));
    for (final t in template) {
      final s = f.shapes.reduce(
        (a, b) =>
            ((a.left - t.left).abs() + (a.top - t.top).abs()) <=
                ((b.left - t.left).abs() + (b.top - t.top).abs())
            ? a
            : b,
      );
      expect(s.left, closeTo(t.left, 0.1));
      expect(s.top, closeTo(t.top, 0.1));
    }
  });

  test('plus de formes que le gabarit : fiches neuves avec série et '
      'identifiant neufs (essai 3)', () {
    final cards = [
      for (var i = 0; i < 9; i++) RectMm(20 + i * 5.0, 16 + i * 2.0, 63, 88),
    ];
    final f = Studio3File.parse(_write(cards));
    expect(f.shapes, hasLength(9));
    expect(f.layerCounter, 10);
    expect(f.sectionsTotal + 1024, f.bytes.length);
    expect(f.shapes.map((s) => s.serial).toSet(), hasLength(9));
    final ids = f.shapes.map((s) => s.id).toSet();
    expect(ids, hasLength(9));
    for (final id in ids) {
      expect(id, matches(RegExp(r'^[0-9a-f]{32}$')));
    }
    expect(f.cutShapes(5), hasLength(9));
    expect(f.cutShapes(6), hasLength(9));
  });

  test(
    'refus : aucune carte, carte d\'une autre taille, gabarit illisible',
    () {
      final w = Studio3Writer(random: math.Random(1));
      expect(() => w.write(_template, const []), throwsArgumentError);
      expect(
        () => w.write(_template, const [RectMm(20, 16, 59, 86)]),
        throwsArgumentError,
      );
      expect(
        () => w.write(Uint8List(2048), const [RectMm(20, 16, 63, 88)]),
        throwsA(isA<Studio3FormatException>()),
      );
    },
  );

  group('M7 : export seulement pour une copie de Silhouette en A4, cartes '
      'de 63 × 88', () {
    test('copie de Silhouette A4, cartes Magic : oui', () {
      expect(exportsCutFile(_silhouette()), isTrue);
    });
    test('cartes Pokémon et Lorcana (63 × 88, autre arrondi) : oui', () {
      expect(exportsCutFile(_silhouette(), format: CardFormat.pokemon), isTrue);
      expect(exportsCutFile(_silhouette(), format: CardFormat.lorcana), isTrue);
    });
    test('Letter : non', () {
      final letter = CustomLayout.copyOf(
        CutLayout.silhouette,
        paper: PaperSize.letter,
        bleed: Bleed.mm1,
        id: 'l',
        name: 'L',
      );
      expect(exportsCutFile(letter), isFalse);
    });
    test('copie de Massicot : non', () {
      final m = CustomLayout.copyOf(
        CutLayout.guillotine,
        paper: PaperSize.a4,
        bleed: Bleed.mm1,
        id: 'm',
        name: 'M',
      );
      expect(exportsCutFile(m), isFalse);
    });
    test('cartes de 59 × 86 : non', () {
      expect(
        exportsCutFile(
          _silhouette(),
          format: const CardFormat(
            widthMm: 59,
            heightMm: 86,
            cornerRadiusMm: 2,
          ),
        ),
        isFalse,
      );
    });
  });

  test('nom proposé : le nom de la disposition, sans caractère interdit', () {
    expect(cutFileName(_silhouette()), 'Silhouette serrée.studio3');
    expect(cutFileName(_silhouette(name: 'A/B : 1')), 'AB 1.studio3');
  });
}
