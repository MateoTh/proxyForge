// FT-132 R0 (AC-2, AC-3) : le codec écrit et relit les valeurs nouvelles ;
// un fichier d'avant FT-132 est relu sans perte.
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/settings_codec.dart';

const initial = ForgeSettings(outputDir: '/docs/proxyforge');

/// Fichier tel qu'une version d'avant FT-132 l'écrivait (sans les clés
/// nouvelles).
Map<String, Object?> legacy({
  String cutMarks = 'front',
  String cardMarks = 'straight',
}) => {
  'version': 1,
  'outputDir': '/Users/me/Proxys',
  'print': {
    'paper': 'a4',
    'bleed': 'mm1',
    'duplex': 'longEdge',
    'cutMarks': cutMarks,
    'cutLayout': 'guillotine',
    'cardMarks': cardMarks,
    'colorPreset': 'neutral',
    'customMidtones': 0,
    'customVibrance': 0,
  },
};

PrintSettings decodePrint(Map<String, Object?> json) =>
    SettingsCodec.decode(json, initial: initial)!.print;

void main() {
  group('FT-132 AC-2 aller-retour', () {
    test('les cinq valeurs sont écrites sous print et relues', () {
      const s = ForgeSettings(
        outputDir: '/Users/me/Proxys',
        print: PrintSettings(
          cutMarks: CutMarks.none,
          cardMarks: CardMarks.rounded,
          cardMarkPlacement: CardMarkPlacement.both,
          cardMarkLength: 4,
          cardMarkWidth: 0.3,
          cardMarkColor: CardMarkColor.gray,
          twoSided: TwoSidedPrint.back,
        ),
      );
      final json = SettingsCodec.encode(s);
      expect(json['version'], 1);
      final p = json['print']! as Map<String, Object?>;
      expect(p['cardMarkPlacement'], 'both');
      expect(p['cardMarkLength'], 4);
      expect(p['cardMarkWidth'], 0.3);
      expect(p['cardMarkColor'], 'gray');
      expect(p['twoSided'], 'back');
      // Un fichier FT-132 n'est pas « d'avant » : cardMarks reste arrondi
      // malgré les traits de coupe sur « Aucun ».
      expect(SettingsCodec.decode(json, initial: initial), s);
    });

    test('les défauts font aussi l’aller-retour', () {
      expect(
        SettingsCodec.decode(SettingsCodec.encode(initial), initial: initial),
        initial,
      );
    });
  });

  group('FT-132 AC-3 fichier d’avant FT-132', () {
    test('clés absentes : défauts', () {
      final p = decodePrint(legacy());
      expect(p.cardMarks, CardMarks.straight);
      expect(p.cardMarkPlacement, CardMarkPlacement.outside);
      expect(p.cardMarkLength, 2.5);
      expect(p.cardMarkWidth, 0.1);
      expect(p.cardMarkColor, CardMarkColor.black);
      expect(p.twoSided, TwoSidedPrint.both);
    });

    test('traits de coupe sur « Aucun » : traits aux cartes sur « Aucun »', () {
      final p = decodePrint(legacy(cutMarks: 'none', cardMarks: 'straight'));
      expect(p.cutMarks, CutMarks.none);
      expect(p.cardMarks, CardMarks.none);
      expect(p.cardMarkLength, 2.5);
    });

    test('traits arrondis : longueur relue à 1,5 mm', () {
      final p = decodePrint(legacy(cardMarks: 'rounded'));
      expect(p.cardMarks, CardMarks.rounded);
      expect(p.cardMarkLength, 1.5);
    });

    test('arrondis sans traits de coupe : « Aucun », longueur 2,5 mm', () {
      final p = decodePrint(legacy(cutMarks: 'none', cardMarks: 'rounded'));
      expect(p.cardMarks, CardMarks.none);
      expect(p.cardMarkLength, 2.5);
    });

    test('le reste du fichier est relu tel quel', () {
      final p = decodePrint(legacy());
      expect(p.paper, PaperSize.a4);
      expect(p.bleed, Bleed.mm1);
      expect(p.duplex, Duplex.longEdge);
      expect(p.cutLayout, CutLayout.guillotine);
    });
  });

  group('FT-132 AC-3 valeurs inconnues ou hors bornes', () {
    test('enum inconnue → défaut ; nombres bornés et arrondis', () {
      final json = SettingsCodec.encode(initial);
      json['print'] = {
        ...(json['print']! as Map<String, Object?>),
        'cardMarkPlacement': 'diagonal',
        'cardMarkLength': 40,
        'cardMarkWidth': -1,
        'cardMarkColor': 'pink',
        'twoSided': 'sideways',
      };
      final p = decodePrint(json);
      expect(p.cardMarkPlacement, CardMarkPlacement.outside);
      expect(p.cardMarkLength, 6);
      expect(p.cardMarkWidth, 0.05);
      expect(p.cardMarkColor, CardMarkColor.black);
      expect(p.twoSided, TwoSidedPrint.both);
    });

    test('longueur non numérique dans un fichier FT-132 → défaut', () {
      final json = SettingsCodec.encode(initial);
      json['print'] = {
        ...(json['print']! as Map<String, Object?>),
        'cardMarkLength': 'long',
        'cardMarkWidth': 0.27,
      };
      final p = decodePrint(json);
      expect(p.cardMarkLength, 2.5);
      expect(p.cardMarkWidth, 0.25);
    });
  });
}
