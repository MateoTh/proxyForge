// FT-137 L1 (AC-7) : les dispositions perso s'écrivent dans settings.json
// (`layouts` à la racine, `print.layoutId`) ; un fichier d'avant est relu
// sans perte ; une perso illisible est ignorée (Q8).
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/custom_layout.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/settings_codec.dart';

const initial = ForgeSettings(outputDir: '/docs/proxyforge');

/// Fichier tel que la v0.1.9 l'écrivait.
Map<String, Object?> legacy() => {
  'version': 1,
  'outputDir': '/Users/me/Proxys',
  'print': {
    'paper': 'a4',
    'bleed': 'mm1',
    'duplex': 'longEdge',
    'cutMarks': 'front',
    'cutLayout': 'press',
    'cardMarks': 'straight',
    'colorPreset': 'neutral',
    'customMidtones': 0,
    'customVibrance': 0,
    'cardMarkPlacement': 'outside',
    'cardMarkLength': 2.5,
    'cardMarkWidth': 0.1,
    'cardMarkColor': 'black',
    'twoSided': 'both',
  },
};

ForgeSettings? roundTrip(ForgeSettings s) => SettingsCodec.decode(
  jsonDecode(jsonEncode(SettingsCodec.encode(s))),
  initial: initial,
);

void main() {
  final sansCoin = CustomLayout.copyOf(
    CutLayout.guillotine,
    paper: PaperSize.a4,
    bleed: Bleed.mm1,
    id: 'a1',
    name: 'Massicot sans le coin',
  ).toggleBlank((2, 2));
  final serree = CustomLayout.copyOf(
    CutLayout.silhouette,
    paper: PaperSize.a4,
    bleed: Bleed.mm1,
    id: 'b2',
    name: 'Silhouette serrée',
  ).withOffsetX(-0.05).withOffsetY(0.15);
  final grande = CustomLayout.copyOf(
    CutLayout.guillotine,
    paper: PaperSize.a3,
    bleed: Bleed.mm1,
    id: 'c3',
    name: 'Grande planche',
  ).withOrientation(PageOrientation.portrait).withGapX(3.35);

  group('AC-7 - Aller-retour', () {
    test('liste et disposition choisie relues à l\'identique', () {
      final s = ForgeSettings(
        outputDir: '/Users/me/Proxys',
        print: const PrintSettings(paper: PaperSize.a4)
            .saveLayout(sansCoin)
            .saveLayout(serree)
            .saveLayout(grande)
            .withLayout('b2'),
      );
      final back = roundTrip(s)!;
      expect(back, s);
      expect(back.print.layouts, [sansCoin, serree, grande]);
      expect(back.print.activeLayout, serree);
    });

    test('clés du fichier : layouts à la racine, print.layoutId, cutLayout '
        '= type de la perso (Q8)', () {
      final s = ForgeSettings(
        outputDir: '/x',
        print: const PrintSettings(paper: PaperSize.a4)
            .saveLayout(serree)
            .withLayout('b2'),
      );
      final json = SettingsCodec.encode(s);
      expect(json['version'], 1);
      expect(json['layouts'], isA<List<Object?>>());
      final p = json['print']! as Map<String, Object?>;
      expect(p['layoutId'], 'b2');
      expect(p['cutLayout'], 'silhouette');
      final l = (json['layouts']! as List<Object?>).single! as Map;
      expect(l['id'], 'b2');
      expect(l['name'], 'Silhouette serrée');
      expect(l['kind'], 'silhouette');
      expect(l['paper'], 'a4');
      expect(l['orientation'], 'landscape');
      expect(l['columns'], 4);
      expect(l['rows'], 2);
      expect(l['gapX'], 1.25);
      expect(l['offsetX'], -0.05);
      expect(l['offsetY'], 0.15);
      expect(l['blanks'], isEmpty);
    });

    test('emplacements vides écrits en (colonne, ligne)', () {
      final json = SettingsCodec.encode(
        ForgeSettings(
          outputDir: '/x',
          print: const PrintSettings().saveLayout(sansCoin),
        ),
      );
      final l = (json['layouts']! as List<Object?>).single! as Map;
      expect(l['blanks'], [
        [2, 2],
      ]);
    });
  });

  group('AC-7 - Lecture sans perte', () {
    test('un fichier de la v0.1.9 : mêmes réglages, aucune perso', () {
      final s = SettingsCodec.decode(legacy(), initial: initial)!;
      expect(s.print.layouts, isEmpty);
      expect(s.print.layoutId, isNull);
      expect(s.print.cutLayout, CutLayout.press);
      expect(s.print.paper, PaperSize.a4);
    });

    test('une perso illisible est ignorée, les autres restent', () {
      final json = SettingsCodec.encode(
        ForgeSettings(
          outputDir: '/x',
          print: const PrintSettings(paper: PaperSize.a4)
              .saveLayout(sansCoin)
              .saveLayout(serree),
        ),
      );
      final layouts = [
        ...(json['layouts']! as List<Object?>),
        'pas un objet',
        {'id': 'z', 'name': 'Sans papier', 'kind': 'guillotine'},
        {
          ...((json['layouts']! as List<Object?>).first! as Map),
          'id': 'd4',
          'columns': 'trois',
        },
      ];
      final s = SettingsCodec.decode({
        ...json,
        'layouts': layouts,
      }, initial: initial)!;
      expect([for (final l in s.print.layouts) l.id], ['a1', 'b2']);
    });

    test('valeurs bornées et arrondies comme à la saisie (D1, D2)', () {
      final json = SettingsCodec.encode(
        ForgeSettings(
          outputDir: '/x',
          print: const PrintSettings().saveLayout(sansCoin),
        ),
      );
      final l = {
        ...((json['layouts']! as List<Object?>).single! as Map),
        'columns': 40,
        'gapX': 1.234,
        'offsetY': -80,
        'blanks': [
          [2, 2],
          [9, 9],
          'x',
        ],
      };
      final s = SettingsCodec.decode({
        ...json,
        'layouts': [l],
      }, initial: initial)!;
      final back = s.print.layouts.single;
      expect(back.columns, 12);
      expect(back.gapX, 1.25);
      expect(back.offsetY, -50);
      expect(back.blanks, {(2, 2)});
    });

    test(
      'layoutId d\'une perso d\'un autre papier ou absente : oublié (Q13)',
      () {
        final json = SettingsCodec.encode(
          ForgeSettings(
            outputDir: '/x',
            print: const PrintSettings(paper: PaperSize.a4)
                .saveLayout(serree)
                .withLayout('b2'),
          ),
        );
        final print = {...(json['print']! as Map), 'paper': 'letter'};
        final s = SettingsCodec.decode({
          ...json,
          'print': print,
        }, initial: initial)!;
        expect(s.print.layoutId, isNull);
        expect(s.print.cutLayout, CutLayout.silhouette);
        expect(s.print.layouts, [serree]);

        final gone = {...(json['print']! as Map), 'layoutId': 'inconnue'};
        expect(
          SettingsCodec.decode({
            ...json,
            'print': gone,
          }, initial: initial)!.print.layoutId,
          isNull,
        );
      },
    );

    test('identifiants en double : la première perso gagne', () {
      final json = SettingsCodec.encode(
        ForgeSettings(
          outputDir: '/x',
          print: const PrintSettings().saveLayout(sansCoin),
        ),
      );
      final first = (json['layouts']! as List<Object?>).single! as Map;
      final s = SettingsCodec.decode({
        ...json,
        'layouts': [
          first,
          {...first, 'name': 'Doublon'},
        ],
      }, initial: initial)!;
      expect(
        [for (final l in s.print.layouts) l.name],
        ['Massicot sans le coin'],
      );
    });
  });
}
