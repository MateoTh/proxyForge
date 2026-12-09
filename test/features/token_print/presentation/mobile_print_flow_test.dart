import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_keys.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/token_print/domain/models/print_event.dart';
import 'package:proxyforge/features/token_print/domain/models/thermal_settings.dart';
import 'package:proxyforge/features/token_print/domain/models/token_print_prefs.dart';
import 'package:proxyforge/features/token_print/domain/ports/bluetooth_access.dart';
import 'package:proxyforge/features/token_print/presentation/cubit/token_print_cubit.dart';
import 'package:proxyforge/features/token_print/presentation/mobile/token_print_keys.dart';
import 'package:proxyforge/features/token_print/presentation/mobile/token_print_page.dart';

import '../../../support/images.dart';
import '../../../support/token_print_fakes.dart';

const _phone = Size(402, 874);
const _gb03 = SavedPrinter(id: 'aa', name: 'GB03');
const _pause = [0x51, 0x78, 0xAE, 0x01, 0x01, 0x00, 0x10, 0x70, 0xFF];

/// FT-072 AC-6 : bandeau connectée, feuille Imprimante, impression,
/// réglages d'impression (maquette rangées 2, 6, 7, 8).
void main() {
  late TokenPrintHarness h;
  late TokenPrintCubit cubit;

  Future<void> pump(
    WidgetTester tester, {
    TokenPrintPrefs prefs = const TokenPrintPrefs(),
    int treasures = 0,
    bool connect = true,
    Brightness brightness = Brightness.light,
  }) async {
    tester.view.physicalSize = _phone;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    h = TokenPrintHarness(prefs: prefs);
    cubit = h.build();
    addTearDown(cubit.close);
    await tester.runAsync(() async {
      await cubit.start();
      if (treasures > 0) {
        await cubit.search('treasure');
        await cubit.openPreview(cubit.state.results.first);
        cubit.setPreviewQuantity(treasures);
        cubit.addPreviewToSeries();
      }
      if (connect) await cubit.enterTokens();
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: forgeTheme(brightness),
        home: BlocProvider<TokenPrintCubit>.value(
          value: cubit,
          child: TokenPrintPage(thumbnailImage: fakeThumbnail, onHome: () {}),
        ),
      ),
    );
    await tester.pump();
  }

  /// Laisse le Cubit et l'envoi (minuteries à zéro) avancer.
  Future<void> run(WidgetTester tester, [int times = 40]) async {
    for (var i = 0; i < times; i++) {
      await tester.pump(const Duration(milliseconds: 1));
    }
  }

  group('FT-072 AC-6 — bandeau', () {
    testWidgets('AC-6 - saved printer reconnected: “GB03 connectée”', (
      tester,
    ) async {
      await pump(tester, prefs: const TokenPrintPrefs(printer: _gb03));

      expect(find.text('GB03'), findsOneWidget);
      expect(find.text('connectée'), findsOneWidget);
      expect(find.text('Choisir'), findsNothing);
    });

    testWidgets('AC-6 - unreachable saved printer: “Aucune imprimante”', (
      tester,
    ) async {
      tester.view.physicalSize = _phone;
      await pump(tester, connect: false);

      expect(find.text('Aucune imprimante'), findsOneWidget);
    });
  });

  group('FT-072 AC-6 — feuille Imprimante', () {
    Future<void> openPicker(WidgetTester tester) async {
      await tester.tap(find.byKey(TokenPrintKeys.printerBand));
      await run(tester);
    }

    testWidgets('AC-6 - devices: compatible, unsupported, others', (
      tester,
    ) async {
      await pump(tester);

      await openPicker(tester);

      expect(find.byKey(TokenPrintKeys.pickerSheet), findsOneWidget);
      expect(find.text('Imprimante'), findsOneWidget);
      expect(find.text('GB03'), findsOneWidget);
      expect(find.text('Compatible'), findsOneWidget);
      expect(find.text('MXW01'), findsOneWidget);
      expect(find.text('Modèle non pris en charge'), findsOneWidget);
      expect(find.text('Autres appareils'), findsOneWidget);
      // FT-104 (TH3) : « 1 appareil Bluetooth à proximité ».
      expect(find.text('1 appareil Bluetooth à proximité'), findsOneWidget);
      expect(find.text('JBL Flip 5'), findsNothing);
      final row = tester.getSize(find.byKey(TokenPrintKeys.deviceRow('aa')));
      expect(row.height, greaterThanOrEqualTo(60));

      await tester.tap(find.byKey(TokenPrintKeys.otherDevices));
      await tester.pump();
      expect(find.text('JBL Flip 5'), findsOneWidget);
    });

    testWidgets('AC-6 - scanning label while the scan runs', (tester) async {
      await pump(tester);
      h.link.holdScan = true;

      await openPicker(tester);

      expect(find.text('Recherche en cours...'), findsOneWidget);
    });

    testWidgets('AC-6 - choose GB03: sheet closes, band connected', (
      tester,
    ) async {
      await pump(tester);
      await openPicker(tester);

      await tester.tap(find.byKey(TokenPrintKeys.deviceRow('aa')));
      await run(tester);

      expect(find.byKey(TokenPrintKeys.pickerSheet), findsNothing);
      expect(find.text('connectée'), findsOneWidget);
      expect(h.prefsStore.prefs.printer, _gb03);
    });

    testWidgets('AC-6 - unsupported device is inert', (tester) async {
      await pump(tester);
      await openPicker(tester);

      await tester.tap(find.byKey(TokenPrintKeys.deviceRow('bb')));
      await run(tester);

      expect(find.byKey(TokenPrintKeys.pickerSheet), findsOneWidget);
    });

    testWidgets('AC-6 - Bluetooth off', (tester) async {
      await pump(tester);
      h.access.availability = BluetoothAvailability.off;

      await openPicker(tester);

      expect(
        find.text('Active le Bluetooth pour trouver l’imprimante'),
        findsOneWidget,
      );
      expect(
        find.text('La recherche reprend dès que le Bluetooth est activé.'),
        findsOneWidget,
      );
    });

    testWidgets('AC-6 - permission denied, open settings', (tester) async {
      await pump(tester);
      h.access.availability = BluetoothAvailability.denied;
      await openPicker(tester);

      expect(
        find.text('proxyforge n’a pas accès au Bluetooth'),
        findsOneWidget,
      );
      expect(
        find.text(
          'Autorise l’accès au Bluetooth dans les réglages du téléphone.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(TokenPrintKeys.pickerAction));
      await run(tester);
      expect(h.access.settingsOpened, 1);
    });

    testWidgets('AC-6 - no Bluetooth: denied copy without button', (
      tester,
    ) async {
      await pump(tester);
      h.access.availability = BluetoothAvailability.unsupported;

      await openPicker(tester);

      expect(
        find.text('proxyforge n’a pas accès au Bluetooth'),
        findsOneWidget,
      );
      expect(find.byKey(TokenPrintKeys.pickerAction), findsNothing);
    });

    testWidgets('AC-6 - nothing found, relaunch', (tester) async {
      await pump(tester);
      h.link.devices = const [];
      await openPicker(tester);

      expect(find.text('Aucune imprimante trouvée'), findsOneWidget);
      expect(find.text('Allume l’imprimante et rapproche-la.'), findsOneWidget);
      await tester.tap(find.byKey(TokenPrintKeys.pickerAction));
      await run(tester);
      expect(h.link.scans, 2);
    });

    testWidgets('AC-6 - close button and system back close the sheet', (
      tester,
    ) async {
      await pump(tester);
      await openPicker(tester);

      await tester.tap(find.byKey(TokenPrintKeys.pickerClose));
      await tester.pump();
      expect(find.byKey(TokenPrintKeys.pickerSheet), findsNothing);
    });
  });

  group('FT-072 AC-6 — impression', () {
    testWidgets('AC-6 - running: ticket, “jeton 1 / 2”, copy, printer, note', (
      tester,
    ) async {
      await pump(
        tester,
        prefs: const TokenPrintPrefs(printer: _gb03),
        treasures: 2,
      );

      final gate = h.link.last.gate = Completer<void>();
      await tester.tap(find.byKey(TokenPrintKeys.printSeries));
      await run(tester, 4);
      h.link.last.notify.add(_pause);
      await run(tester, 2);
      gate.complete();
      await run(tester, 4);

      expect(find.text('Impression'), findsOneWidget);
      // FT-104 (TH4) : compteur géant, sans ticket ni nom d'imprimante.
      expect(
        find.descendant(
          of: find.byKey(TokenPrintKeys.printCounter),
          matching: find.text('1 / 2'),
        ),
        findsOneWidget,
      );
      expect(find.text('Treasure · 1 sur 2'), findsOneWidget);
      expect(
        find.text('Garde l\'application ouverte pendant l\'impression.'),
        findsOneWidget,
      );
      expect(
        find.text(
          'L\'imprimante a demandé une pause... L\'impression reprend '
          'automatiquement.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.byKey(TokenPrintKeys.printCancel));
      await run(tester);
      expect(find.byKey(TokenPrintKeys.seriesCount), findsOneWidget);
    });

    testWidgets('AC-6 - done: count, distinct, paper, printer, actions', (
      tester,
    ) async {
      await pump(
        tester,
        prefs: const TokenPrintPrefs(printer: _gb03),
        treasures: 2,
      );

      await tester.tap(find.byKey(TokenPrintKeys.printSeries));
      await run(tester, 120);

      expect(find.text('2 jetons imprimés'), findsOneWidget);
      expect(
        find.textContaining(
          '1 jeton distinct · ≈ 14 cm · ',
          findRichText: true,
        ),
        findsOneWidget,
      );
      expect(find.text('Imprimer à nouveau'), findsOneWidget);
      expect(find.text('Nouvelle série'), findsOneWidget);

      await tester.tap(find.byKey(TokenPrintKeys.printNewSeries));
      await tester.pump();
      expect(
        find.text('Cherche un jeton pour commencer une série.'),
        findsOneWidget,
      );
    });

    testWidgets('AC-6 - connection failure message, back to series', (
      tester,
    ) async {
      await pump(
        tester,
        prefs: const TokenPrintPrefs(printer: _gb03),
        treasures: 1,
        connect: false,
      );
      h.link.connectError = const PrinterFailure(
        PrinterFailureReason.connectFailed,
      );

      await tester.tap(find.byKey(TokenPrintKeys.printSeries));
      await run(tester);

      expect(find.text('Impossible de se connecter à GB03'), findsOneWidget);
      expect(
        find.text(
          'L’imprimante est peut-être éteinte ou déjà connectée à un autre '
          'téléphone.',
        ),
        findsOneWidget,
      );
      expect(find.text('Réessayer'), findsOneWidget);

      await tester.tap(find.byKey(TokenPrintKeys.printBack));
      await tester.pump();
      expect(find.byKey(TokenPrintKeys.seriesCount), findsOneWidget);
    });

    testWidgets('AC-6 - print now from the preview', (tester) async {
      await pump(tester, prefs: const TokenPrintPrefs(printer: _gb03));
      await tester.runAsync(() async {
        await cubit.search('treasure');
        await cubit.openPreview(cubit.state.results.first);
      });
      await tester.pump();

      await tester.tap(find.byKey(TokenPrintKeys.previewPrintNow));
      await run(tester, 120);

      expect(find.text('1 jeton imprimé'), findsOneWidget);
      expect(cubit.state.series, isEmpty);
    });
  });

  group('FT-072 AC-6 — réglages d\'impression', () {
    testWidgets('AC-6 - density, associated printer, paper, forget', (
      tester,
    ) async {
      await pump(tester, prefs: const TokenPrintPrefs(printer: _gb03));

      await tester.tap(find.byKey(MobileKeys.settingsButton));
      await tester.pump();

      expect(find.text('Réglages d\'impression'), findsOneWidget);
      expect(find.text('NOIRCEUR'), findsOneWidget);
      expect(find.text('Léger'), findsOneWidget);
      expect(find.text('Normal'), findsOneWidget);
      expect(find.text('Foncé'), findsOneWidget);
      expect(find.text('À ajuster selon le papier.'), findsOneWidget);
      expect(find.text('IMPRIMANTE ASSOCIÉE'), findsOneWidget);
      expect(find.text('GB03'), findsOneWidget);
      expect(find.text('Dernière utilisée'), findsOneWidget);
      expect(find.text('Connectée'), findsOneWidget);
      expect(find.text('PAPIER'), findsOneWidget);
      expect(
        find.textContaining('48 × 67 mm', findRichText: true),
        findsOneWidget,
      );

      await tester.tap(find.text('Foncé'));
      await run(tester);
      expect(h.prefsStore.prefs.density, ThermalDensity.dark);

      await tester.tap(find.byKey(TokenPrintKeys.forgetPrinter));
      await run(tester);
      expect(find.text('Aucune imprimante associée'), findsOneWidget);
      expect(h.prefsStore.prefs.printer, isNull);

      await tester.tap(find.byKey(TokenPrintKeys.settingsBack));
      await tester.pump();
      expect(find.text('Aucune imprimante'), findsOneWidget);
    });

    testWidgets('AC-6 - dark theme renders settings', (tester) async {
      await pump(
        tester,
        prefs: const TokenPrintPrefs(printer: _gb03),
        brightness: Brightness.dark,
      );
      await tester.tap(find.byKey(MobileKeys.settingsButton));
      await tester.pump();

      expect(tester.takeException(), isNull);
    });
  });
}
