import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// FT-130 Q2 : l'aperçu d'un lien collé (Discord…) est lu avant que l'app
/// démarre et ne peut pas suivre la langue : il est en anglais.
void main() {
  test('FT-130 Q2 the web page description is in English', () {
    final html = File('web/index.html').readAsStringSync();
    expect(
      html,
      contains(
        '<meta name="description" content="Printable proxies from a '
        'decklist — Magic, Pokémon, Lorcana, Yu-Gi-Oh!, Riftbound">',
      ),
    );
  });

  test('FT-130 the web app manifest description is in English, like the '
      'page description', () {
    final manifest = jsonDecode(
      File('web/manifest.json').readAsStringSync(),
    ) as Map<String, Object?>;
    expect(
      manifest['description'],
      'Printable proxies from a decklist — Magic, Pokémon, Lorcana, '
      'Yu-Gi-Oh!, Riftbound',
    );
  });
}
