import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/forge_failure.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/domain/settings_codec.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/formats.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_formats.dart';

/// FT-095 : le PDF est la seule sortie (maquette `refs/maquette`, page 0).
void main() {
  group('FT-095 AC-2 — réglages sans sortie ni suffixe', () {
    const initial = ForgeSettings(outputDir: '/out');

    test('AC-2 - le fichier écrit ne porte ni output ni backSuffix', () {
      final json = SettingsCodec.encode(initial);
      expect(json.keys, isNot(contains('output')));
      expect(json.keys, isNot(contains('backSuffix')));
    });

    test('AC-2 - un ancien fichier se relit, ses autres réglages gardés', () {
      final s = SettingsCodec.decode({
        'version': 1,
        'outputDir': '/ailleurs',
        'scale': 'x4',
        'output': 'zip',
        'backSuffix': '_b',
        'print': {'paper': 'a3'},
      }, initial: initial)!;
      expect(s.outputDir, '/ailleurs');
      expect(s.scale, Scale.x4);
      expect(s.print.paper, PaperSize.a3);
      final again = SettingsCodec.encode(s);
      expect(again.keys, isNot(contains('output')));
      expect(again.keys, isNot(contains('backSuffix')));
    });
  });

  group('FT-095 AC-4 — étape 5', () {
    test('AC-4 - la dernière étape met le PDF en page', () {
      final last = ForgeStep.values.last;
      expect(last.name, 'pdf');
      expect(stepTitle(last), 'Mise en page du PDF');
      expect(mobileStepTitle(last), 'Mise en page du PDF');
    });
  });

  group('FT-095 AC-6 — plus de ZIP dans les messages', () {
    test('AC-6 - upscale ignoré : le PDF contient les images brutes', () {
      for (final reason in UpscaleSkipReason.values) {
        final lead = upscaleSkippedLead(reason);
        expect(lead, isNot(contains('ZIP')), reason: '$reason');
        expect(
          lead,
          endsWith('le PDF contient les images brutes '),
          reason: '$reason',
        );
      }
    });

    test('AC-6 - échec d\'écriture', () {
      expect(
        failureBody(
          const OutputWriteFailed(path: '/out/deck.pdf', reason: 'Disk full'),
        ),
        'Le fichier /out/deck.pdf n’a pas pu être écrit : Disk full.',
      );
    });

    test('AC-6 - résumé du run : échelle, puis modèle s\'il est connu', () {
      expect(settingsSummary(const ForgeSettings(outputDir: '/o')), '×2');
      expect(
        settingsSummary(
          const ForgeSettings(
            outputDir: '/o',
            scale: Scale.x4,
            model: 'realesrgan-x4plus',
          ),
        ),
        '×4 · realesrgan-x4plus',
      );
    });
  });

  group('FT-095 AC-7 — aucun résidu', () {
    // FT-121 (2026-12-11, accord de Matéo pour `archive`) : le deck complet
    // en ZIP (decklist + designs perso) est un autre besoin. Seuls ses
    // fichiers peuvent parler de ZIP ; la sortie ZIP d'images ne revient pas.
    bool isDeckArchive(String path) {
      final f = path.replaceAll(r'\', '/');
      return f.contains('/domain/deck_archive/') ||
          const [
            '/data/deck_archive_codec.dart',
            '/data/isolate_deck_codec.dart',
            '/data/file_deck_saver.dart',
            '/data/web/browser_deck_saver.dart',
            '/domain/ports/deck_transfer.dart',
            '/presentation/cubit/deck_transfer_state.dart',
            '/presentation/deck_transfer_formats.dart',
            '/presentation/widgets/export_menu.dart',
            '/presentation/widgets/deck_conflict_dialog.dart',
            // FT-130 : les mêmes textes, déplacés en français et traduits.
            '/l10n/fr/deck_transfer_formats_fr.dart',
            '/l10n/en/deck_transfer_strings_en.dart',
          ].any(f.endsWith);
    }

    // Ailleurs, une ligne qui parle de ZIP parle du deck (FT-121) : jamais
    // d'une sortie d'images.
    final aboutDeck = RegExp('deck|archive|export', caseSensitive: false);

    test('AC-7 - aucun fichier Dart de lib ne contient « zip »', () {
      final hits = [
        for (final f in Directory('lib').listSync(recursive: true))
          if (f is File &&
              f.path.endsWith('.dart') &&
              !isDeckArchive(f.path) &&
              (f.path.toLowerCase().contains('zip') ||
                  f.readAsLinesSync().any(
                    (l) =>
                        l.toLowerCase().contains('zip') &&
                        !aboutDeck.hasMatch(l),
                  )))
            f.path,
      ]..sort();
      expect(hits, isEmpty);
    });

    test('AC-7 - archive n\'est importé que par le deck en ZIP (FT-121)', () {
      final hits = [
        for (final f in Directory('lib').listSync(recursive: true))
          if (f is File &&
              f.path.endsWith('.dart') &&
              !isDeckArchive(f.path) &&
              f.readAsStringSync().contains('package:archive/'))
            f.path,
      ]..sort();
      expect(hits, isEmpty);
    });
  });
}
