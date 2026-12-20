import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'copy_scan.dart';

/// FT-129 AC-7 : aucun texte d'interface français hors de `lib/l10n/`.
///
/// [pending] : fichiers encore à traduire. La liste se vide lot après lot
/// (L1 à L4) ; un fichier traduit doit en sortir (le second test le
/// rappelle). [exceptions] : fichiers dont le français n'est pas un texte
/// d'interface (expressions régulières des analyseurs, tables de
/// translittération, noms de fichiers, `// Jetons`, messages techniques
/// jamais affichés), justifiés un par un ; vide jusqu'à L4.
const Set<String> pending = {
  'lib/features/forge/data/lorcana/dreamborn_gateway.dart',
  'lib/features/forge/data/lorcana/lorcanajson_gateway.dart',
  'lib/features/forge/data/magic/http_scryfall_gateway.dart',
  'lib/features/forge/data/pdf/pdf_file.dart',
  'lib/features/forge/data/pokemon/http_tcgdex_gateway.dart',
  'lib/features/forge/data/pokemon/pokemon_decklist_parser.dart',
  'lib/features/forge/data/process_upscale_runner.dart',
  'lib/features/forge/data/unsupported_upscale.dart',
  'lib/features/forge/data/web/browser_bindings_web.dart',
  'lib/features/forge/data/web/web_page_renderer.dart',
  'lib/features/forge/domain/deck_archive/deck_import.dart',
  'lib/features/forge/domain/decklist_export.dart',
  'lib/features/forge/domain/decklist_parser.dart',
  'lib/features/forge/domain/models/card_language.dart',
  'lib/features/forge/domain/models/print_settings.dart',
  'lib/features/forge/domain/print_planner.dart',
  'lib/features/forge/presentation/cubit/forge_cubit.dart',
  'lib/features/forge/presentation/deck_transfer_formats.dart',
  'lib/features/forge/presentation/formats.dart',
  'lib/features/forge/presentation/game_copy.dart',
  'lib/features/forge/presentation/games/lorcana.dart',
  'lib/features/forge/presentation/games/one_piece.dart',
  'lib/features/forge/presentation/games/riftbound.dart',
  'lib/features/forge/presentation/games/yugioh.dart',
  'lib/features/forge/presentation/mobile/mobile_formats.dart',
  'lib/features/forge/presentation/mobile/widgets/printings_sheet.dart',
  'lib/features/forge/presentation/theme/forge_text.dart',
  'lib/features/forge/presentation/web/web_app_bar.dart',
  'lib/features/forge/presentation/web/web_formats.dart',
  'lib/features/forge/presentation/web/web_home_view.dart',
  'lib/features/forge/presentation/widgets/card_fan.dart',
  'lib/features/forge/presentation/widgets/card_tile.dart',
  'lib/features/forge/presentation/widgets/design_tiles.dart',
  'lib/features/forge/presentation/widgets/done_view.dart',
  'lib/features/forge/presentation/widgets/error_card.dart',
  'lib/features/forge/presentation/widgets/export_menu.dart',
  'lib/features/forge/presentation/widgets/local_file_image_web.dart',
  'lib/features/forge/presentation/widgets/preview_view.dart',
  'lib/features/forge/presentation/widgets/printings_panel.dart',
  'lib/features/forge/presentation/widgets/running_view.dart',
  'lib/features/forge/presentation/widgets/settings_panel.dart',
  'lib/features/forge/presentation/widgets/warnings_panel.dart',
  'lib/features/token_print/domain/ticket_text.dart',
  'lib/features/token_print/presentation/mobile/token_print_formats.dart',
  'lib/features/update/presentation/update_keys.dart',
};

const Map<String, String> exceptions = {};

List<File> _sources() =>
    Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .where((f) => !f.path.startsWith('lib/l10n/'))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));

List<String> _french(File f) =>
    frenchLiterals(f.readAsStringSync())
        .where((s) => !englishAllowed.any(s.contains))
        .toList();

void main() {
  test('FT-129 AC-7 no French UI text outside lib/l10n/', () {
    final offenders = <String, List<String>>{};
    for (final f in _sources()) {
      if (pending.contains(f.path) || exceptions.containsKey(f.path)) {
        continue;
      }
      final french = _french(f);
      if (french.isNotEmpty) offenders[f.path] = french;
    }
    expect(offenders, isEmpty);
  });

  test('FT-129 AC-7 the pending list only holds files still in French', () {
    final translated = [
      for (final path in pending)
        if (!File(path).existsSync() || _french(File(path)).isEmpty) path,
    ];
    expect(translated, isEmpty, reason: 'remove them from pending');
  });

  test('FT-129 AC-7 lib/l10n/ exists', () {
    expect(File('lib/l10n/app_strings_fr.dart').existsSync(), isTrue);
    expect(File('lib/l10n/app_strings_en.dart').existsSync(), isTrue);
  });
}
