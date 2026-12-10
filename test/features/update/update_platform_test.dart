import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/web/web_formats.dart';
import 'package:proxyforge/features/update/domain/update_checker.dart';
import 'package:proxyforge/features/update/presentation/update_cubit.dart';
import 'package:proxyforge/features/update/presentation/update_keys.dart';
import 'package:proxyforge/features/update/update_root.dart';

import '../../support/update_fakes.dart';

/// FT-115 AC-6, AC-8, AC-9 : plateformes, lien, démarrage.
void main() {
  group('AC-8 - plateformes', () {
    test('Windows desktop : recherche active', () {
      expect(
        updateCheckEnabled(
          isWeb: false,
          platform: TargetPlatform.windows,
          force: false,
        ),
        isTrue,
      );
    });

    for (final platform in [
      TargetPlatform.macOS,
      TargetPlatform.linux,
      TargetPlatform.iOS,
      TargetPlatform.android,
    ]) {
      test('$platform : inactive', () {
        expect(
          updateCheckEnabled(isWeb: false, platform: platform, force: false),
          isFalse,
        );
      });
    }

    for (final platform in TargetPlatform.values) {
      test('web ($platform) : inactive, même forcée', () {
        expect(
          updateCheckEnabled(isWeb: true, platform: platform, force: true),
          isFalse,
        );
      });
    }

    test('option d’essai : macOS et Linux desktop, jamais le mobile', () {
      for (final platform in [TargetPlatform.macOS, TargetPlatform.linux]) {
        expect(
          updateCheckEnabled(isWeb: false, platform: platform, force: true),
          isTrue,
        );
      }
      for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
        expect(
          updateCheckEnabled(isWeb: false, platform: platform, force: true),
          isFalse,
        );
      }
    });

    test('option d’essai éteinte par défaut', () {
      expect(forceUpdateCheck, isFalse);
    });

    testWidgets('inactive : la page est rendue seule, sans cubit', (
      tester,
    ) async {
      var created = 0;
      const child = SizedBox(key: Key('page'));
      final home = updateHome(
        child: child,
        enabled: false,
        create: () {
          created++;
          throw StateError('no cubit');
        },
      );
      expect(home, same(child));
      await tester.pumpWidget(home);
      expect(created, 0);
    });
  });

  test('AC-6 - le lien est celui de la version Windows (FT-110)', () {
    expect(updateDownloadUrl, windowsDownloadUrl);
  });

  testWidgets('AC-9 - source muette : la page s’affiche, sans bandeau', (
    tester,
  ) async {
    final source = FakeReleaseSource(const [], never: true);
    await tester.pumpWidget(
      MaterialApp(
        theme: forgeTheme(Brightness.light),
        home: updateHome(
          child: const Scaffold(body: Text('page')),
          enabled: true,
          create: () => UpdateCubit(
            checker: UpdateChecker(source: source, currentVersion: '0.1.2'),
            store: FakeDismissedVersionStore(),
            opener: FakeUrlOpener(),
            downloadUrl: updateDownloadUrl,
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('page'), findsOneWidget);
    expect(find.byKey(UpdateKeys.banner), findsNothing);
    expect(source.calls, 1, reason: 'recherche lancée au montage');
    // Démontage : le cubit est fermé, sa minuterie de 24 h annulée.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('active : une version plus récente fait le bandeau', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: forgeTheme(Brightness.light),
        home: updateHome(
          child: const Scaffold(body: Text('page')),
          enabled: true,
          create: () => UpdateCubit(
            checker: UpdateChecker(
              source: FakeReleaseSource(['v0.1.3']),
              currentVersion: '0.1.2',
            ),
            store: FakeDismissedVersionStore(),
            opener: FakeUrlOpener(),
            downloadUrl: updateDownloadUrl,
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('proxyforge 0.1.3 est disponible'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  test('AC-8, AC-9 - main branche la recherche sur la seule racine desktop, '
      'sans l’attendre', () {
    final main = File('lib/main.dart').readAsStringSync();
    expect('updateHome('.allMatches(main), hasLength(1));
    final desktop = main.substring(main.lastIndexOf('buildForgeCubit()'));
    expect(desktop, contains('updateHome(child: const ForgePage())'));
    expect(main, isNot(contains('await updateHome')));
  });
}
