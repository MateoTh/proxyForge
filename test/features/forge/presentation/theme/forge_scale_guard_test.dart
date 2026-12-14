import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_text.dart';

/// FT-092 AC-10 : l'échelle typographique de la charte
/// (`refs/maquette/forge-1-charte.dc.html`, TY et bloc « Tokens ») et son
/// garde-fou. La liste grandit à chaque lot de recomposition.
const _recomposed = [
  // FT-105 : accueils web.
  'lib/features/forge/presentation/web/web_app_bar.dart',
  'lib/features/forge/presentation/web/web_home_view.dart',
  'lib/features/forge/presentation/web/web_sheet.dart',
  'lib/features/forge/presentation/web/web_decklist_field.dart',
  'lib/features/forge/presentation/web/web_mention.dart',
  'lib/features/forge/presentation/mobile/screens/mobile_home_screen.dart',
  'lib/features/forge/presentation/widgets/scale_segmented.dart',
  'lib/features/forge/presentation/widgets/sheet_view.dart',
  'lib/features/forge/presentation/widgets/inline_notice.dart',
  // FT-096 : écran En cours desktop.
  'lib/features/forge/presentation/widgets/running_view.dart',
  // FT-097 : écran Terminé desktop.
  'lib/features/forge/presentation/widgets/done_view.dart',
  // FT-098 : Aperçu desktop (grille, panneau, grande carte).
  'lib/features/forge/presentation/widgets/preview_view.dart',
  'lib/features/forge/presentation/widgets/card_tile.dart',
  // FT-122 : l'éventail remplace le cadre de carte répartie.
  'lib/features/forge/presentation/widgets/card_fan.dart',
  'lib/features/forge/presentation/widgets/printings_panel.dart',
  'lib/features/forge/presentation/widgets/printing_tile.dart',
  'lib/features/forge/presentation/widgets/card_zoom_view.dart',
  // FT-099 : jetons, « Au dos de », puce de la charte.
  'lib/features/forge/presentation/widgets/token_section.dart',
  'lib/features/forge/presentation/widgets/back_picker_panel.dart',
  'lib/features/forge/presentation/widgets/forge_chip.dart',
  // FT-100 : panneau Réglages desktop (le curseur n'a plus de texte).
  'lib/features/forge/presentation/widgets/settings_panel.dart',
  // FT-101 : flux mobile (le Repos mobile porte encore les branches web).
  'lib/features/forge/presentation/mobile/widgets/mobile_top_bar.dart',
  'lib/features/token_print/presentation/mobile/screens/mobile_welcome_screen.dart',
  'lib/features/token_print/presentation/mobile/widgets/mobile_home_entry.dart',
  'lib/features/forge/presentation/mobile/screens/mobile_running_screen.dart',
  'lib/features/forge/presentation/mobile/screens/mobile_done_screen.dart',
  // FT-102 : Aperçu mobile.
  'lib/features/forge/presentation/mobile/screens/mobile_preview_screen.dart',
  'lib/features/forge/presentation/mobile/widgets/mobile_card_tile.dart',
  'lib/features/forge/presentation/mobile/widgets/printings_sheet.dart',
  // FT-103 : jetons du deck et Réglages mobiles.
  'lib/features/forge/presentation/mobile/screens/mobile_settings_screen.dart',
  'lib/features/forge/presentation/mobile/widgets/mobile_token_section.dart',
  // FT-104 : jetons thermiques.
  'lib/features/token_print/presentation/mobile/screens/mobile_token_print_screen.dart',
  'lib/features/token_print/presentation/mobile/widgets/printer_band.dart',
  'lib/features/token_print/presentation/mobile/widgets/series_row.dart',
  'lib/features/token_print/presentation/mobile/widgets/token_search_field.dart',
  'lib/features/token_print/presentation/mobile/widgets/ticket_preview_sheet.dart',
  'lib/features/token_print/presentation/mobile/widgets/printer_picker_sheet.dart',
  'lib/features/token_print/presentation/mobile/screens/mobile_print_screen.dart',
  'lib/features/forge/presentation/mobile/widgets/mobile_token_row.dart',
  'lib/features/forge/presentation/mobile/widgets/mobile_import_sheet.dart',
];

void main() {
  test('FT-092 AC-10 - ForgeSize expose 12 / 14 / 20 / 44 / 96', () {
    expect(ForgeSize.caption, 12);
    expect(ForgeSize.body, 14);
    expect(ForgeSize.title, 20);
    expect(ForgeSize.screen, 44);
    expect(ForgeSize.hero, 96);
    expect(ForgeSize.lineHeight, 1.45);
    expect(ForgeSize.fieldLineHeight, 1.7);
  });

  test('FT-092 AC-10 - les écrans recomposés ne prennent que ForgeSize', () {
    final call = RegExp(r'ForgeText\.(ui|mono|display)\(\s*([^,)\s]+)');
    final literal = RegExp(r'fontSize\s*:');
    for (final path in _recomposed) {
      final file = File(path);
      expect(file.existsSync(), isTrue, reason: '$path manque');
      final source = file.readAsStringSync();
      final calls = call.allMatches(source).toList();
      expect(calls, isNotEmpty, reason: '$path : aucun texte ?');
      for (final m in calls) {
        expect(
          m.group(2),
          startsWith('ForgeSize.'),
          reason: '$path : ${m.group(0)} hors échelle',
        );
      }
      expect(
        literal.hasMatch(source),
        isFalse,
        reason: '$path : fontSize posé à la main',
      );
    }
  });
}
