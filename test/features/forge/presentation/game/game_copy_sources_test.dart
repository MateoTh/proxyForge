import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/presentation/game_copy.dart';

/// EN-007 lot 2 : un jeu peut prendre ses données et ses images à deux
/// endroits, et accepter un autre fichier que `.txt`.
void main() {
  const two = GameCopy(
    name: 'Jeu',
    source: 'Données',
    imageSource: 'Images',
    languageNote: 'En anglais seulement.',
    dropExtension: '.ydk',
    exampleLines: '',
    formatHelp: '',
    formatHelpShort: '',
    lineExample: '',
    trademark: 'Marque.',
    exampleDecklist: '',
  );

  test('one source: texts unchanged', () {
    const m = GameCopy.magic;
    expect(m.onlySource, 'seul Scryfall est contacté.');
    expect(m.credit, 'Images et données : Scryfall.');
    expect(m.mentionShort, contains('Images et données : Scryfall. Magic'));
    expect(m.dropExtension, '.txt');
    expect(m.languageNote, isNull);
    expect(GameCopy.pokemon.onlySource, 'seul TCGdex est contacté.');
  });

  test('two sources are both named', () {
    expect(two.onlySource, 'seuls Données et Images sont contactés.');
    expect(two.credit, 'Données : Données. Images : Images.');
    expect(
      two.mentionLong,
      endsWith('Données : Données. Images : Images. Marque.'),
    );
    expect(two.mentionShort, contains('Données : Données. Images : Images.'));
    expect(two.dropExtension, '.ydk');
    expect(two.languageNote, 'En anglais seulement.');
  });
}
