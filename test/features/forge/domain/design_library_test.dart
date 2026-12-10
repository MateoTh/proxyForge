import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/design_library.dart';
import 'package:proxyforge/features/forge/domain/models/design.dart';

Design design(
  String id,
  String name, {
  String oracle = 'OB',
  String card = 'Lightning Bolt',
  int day = 1,
}) => Design(
  id: id,
  name: name,
  identity: oracle,
  cardName: card,
  createdAt: DateTime.utc(2026, 11, day),
  frontPath: '/designs/$id-front.png',
  size: const ImageSize(645, 900),
);

void main() {
  group('FT-077 AC-2 DesignLibrary', () {
    final alter = design('d1', 'Bolt alter', day: 1);
    final foil = design('d2', 'Bolt foil-look', day: 2);
    final sol = design('d3', 'Ring gold', oracle: 'OS', card: 'Sol Ring');
    final library = DesignLibrary([alter, sol, foil]);

    test('designs are offered for the same card, newest first', () {
      expect(library.forCard('OB'), [foil, alter]);
      expect(library.forCard('OS'), [sol]);
      expect(library.forCard('OX'), isEmpty);
      expect(library.forCard(null), isEmpty);
    });

    test('a design is found by name, ignoring case and spacing', () {
      expect(library.byName('bolt ALTER'), alter);
      expect(library.byName('  Bolt   alter '), alter);
      expect(library.byName('Bolt'), isNull);
    });

    test('a taken name gets 2, 3… ; a free one is kept', () {
      expect(library.uniqueName('Bolt alter'), 'Bolt alter 2');
      expect(
        DesignLibrary([alter, design('d9', 'Bolt alter 2')])
            .uniqueName('bolt alter'),
        'bolt alter 3',
      );
      expect(library.uniqueName('Shock'), 'Shock');
    });

    test('a name is valid when not empty, without ] and not taken', () {
      expect(library.nameError('Shock'), isNull);
      expect(library.nameError('  '), DesignNameError.empty);
      expect(library.nameError('Bolt [v2]'), DesignNameError.bracket);
      expect(library.nameError('BOLT ALTER'), DesignNameError.taken);
      // Renommer un design sous son propre nom n'est pas une collision.
      expect(library.nameError('Bolt Alter', except: alter), isNull);
    });

    test('add, rename and remove return new libraries', () {
      final added = library.withDesign(design('d4', 'Shock'));
      expect(added.designs, hasLength(4));
      expect(library.designs, hasLength(3));
      final renamed = library.withDesign(alter.renamed('Bolt alter v2'));
      expect(renamed.byName('Bolt alter v2')?.id, 'd1');
      expect(renamed.byName('Bolt alter'), isNull);
      expect(renamed.designs, hasLength(3));
      expect(library.without(alter).byName('Bolt alter'), isNull);
    });
  });
}
