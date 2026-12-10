import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/web/web_app_bar.dart';
import 'package:proxyforge/features/forge/presentation/web/web_formats.dart';

import '../../../../support/forge_fakes.dart';
import '../../../../support/images.dart';
import '../../../../support/web_fakes.dart';

/// FT-110 : lien « Version Windows » dans la barre web large.
void main() {
  late List<String> opened;

  Future<ForgeCubit> pump(
    WidgetTester tester, {
    Size size = const Size(1280, 800),
    bool isWeb = true,
    bool narrow = false,
    ForgeState Function(ForgeState)? state,
  }) async {
    opened = [];
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = ForgeHarness();
    final cubit = h.build();
    addTearDown(cubit.close);
    await cubit.start();
    cubit.setPaper(PaperSize.a4);
    await tester.pumpWidget(
      MaterialApp(
        theme: forgeTheme(Brightness.light),
        home: BlocProvider<ForgeCubit>.value(
          value: cubit,
          child: narrow
              ? const MobileForgePage(
                  isWeb: true,
                  thumbnailImage: fakeThumbnail,
                )
              : ForgePage(
                  isWeb: isWeb,
                  thumbnailImage: fakeThumbnail,
                  onWindowsDownload: () => opened.add(windowsDownloadUrl),
                ),
        ),
      ),
    );
    if (state != null) cubit.emit(state(cubit.state));
    await tester.pump(Duration.zero);
    return cubit;
  }

  Finder button() => find.byKey(ForgeKeys.webWindowsDownload);

  group('FT-110 — copy et lien', () {
    test('copy', () {
      expect(windowsDownloadLabel, 'Version Windows');
      expect(
        windowsDownloadTooltip,
        'Télécharger proxyforge pour Windows — upscale ×2 à ×4',
      );
      expect(
        windowsDownloadUrl,
        'https://github.com/MateoTh/proxyForge/releases/latest/download/'
        'proxyforge-windows-setup.exe',
      );
    });

    test('The browser opens the link in a new tab', () {
      final files = FakeBrowserFiles();
      expect(files.openUrl(windowsDownloadUrl), isTrue);
      expect(files.urls, [windowsDownloadUrl]);
      files.allowTabs = false;
      expect(files.openUrl(windowsDownloadUrl), isFalse);
    });
  });

  group('FT-110 AC-1 / AC-2 — web large', () {
    testWidgets('AC-1 - Before Réglages, same height, tooltip', (tester) async {
      await pump(tester);

      expect(
        find.descendant(of: find.byType(WebAppBar), matching: button()),
        findsOneWidget,
      );
      expect(find.text(windowsDownloadLabel), findsOneWidget);
      final windows = tester.getRect(button());
      final settings = tester.getRect(find.byKey(ForgeKeys.webSettings));
      expect(windows.right, lessThanOrEqualTo(settings.left - 8));
      expect(windows.height, settings.height);
      expect(windows.center.dy, settings.center.dy);
      expect(find.byTooltip(windowsDownloadTooltip), findsOneWidget);
    });

    testWidgets('AC-2 - The tap opens the link', (tester) async {
      await pump(tester);

      await tester.tap(button());
      expect(opened, [windowsDownloadUrl]);
    });

    testWidgets('AC-3 - Active during a run, Réglages disabled', (
      tester,
    ) async {
      await pump(
        tester,
        state: (s) => s.copyWith(
          phase: ForgePhase.running,
          input: const PastedDecklist('1 Sol Ring'),
          summary: const RunSummary(lineCount: 1, cardCount: 1),
          steps: const [
            StepProgress(step: ForgeStep.parse, status: StepStatus.done),
            StepProgress(step: ForgeStep.resolve, status: StepStatus.active),
            StepProgress(step: ForgeStep.download, status: StepStatus.todo),
            StepProgress(step: ForgeStep.upscale, status: StepStatus.todo),
            StepProgress(step: ForgeStep.pdf, status: StepStatus.todo),
          ],
        ),
      );

      await tester.tap(button());
      expect(opened, [windowsDownloadUrl]);
      final settings = tester.widget<ButtonStyleButton>(
        find
            .descendant(
              of: find.byKey(ForgeKeys.webSettings),
              matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
            )
            .first,
      );
      expect(settings.enabled, isFalse);
    });
  });

  group('FT-110 AC-4 / AC-5 — ailleurs', () {
    testWidgets('AC-4 - Not in the desktop app', (tester) async {
      await pump(tester, isWeb: false);
      expect(find.byType(WebAppBar), findsOneWidget);
      expect(button(), findsNothing);
    });

    testWidgets('AC-4 - Not on the narrow web', (tester) async {
      await pump(tester, size: const Size(390, 844), narrow: true);
      expect(button(), findsNothing);
      expect(find.text(windowsDownloadLabel), findsNothing);
    });

    for (final size in const [Size(960, 680), Size(900, 680)]) {
      testWidgets('AC-5 - ${size.width.round()} × 680: no overflow', (
        tester,
      ) async {
        await pump(tester, size: size);
        expect(tester.takeException(), isNull);
        expect(button(), findsOneWidget);
      });
    }
  });

  group('FT-110 AC-6 — workflow Windows', () {
    final yaml = File('.github/workflows/windows-release.yml')
        .readAsStringSync();

    test('AC-6 - A normal release, marked latest', () {
      expect(yaml, isNot(contains('--prerelease')));
      expect(yaml, contains('--latest'));
    });

    test('AC-6 - The installer under a fixed name', () {
      expect(yaml, contains('dist/proxyforge-windows-setup.exe'));
      expect(yaml, contains('proxyforge-windows-setup.exe'));
    });
  });
}
