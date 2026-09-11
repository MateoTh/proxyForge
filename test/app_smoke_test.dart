import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/app/app.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';

import 'support/forge_fakes.dart';

void main() {
  testWidgets('the app boots to the forge page', (tester) async {
    tester.view.physicalSize = const Size(960, 680);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(ProxyforgeApp(cubit: ForgeHarness().build()));

    expect(find.byType(ForgePage), findsOneWidget);
    expect(find.text('Forger'), findsOneWidget);
  });

  // EN-001 AC-5 : la racine mobile monte sa propre page ; le défaut reste la
  // page desktop.
  testWidgets('the app mounts the injected home (mobile shell)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProxyforgeApp(
        cubit: ForgeHarness().build(),
        home: const Scaffold(body: Text('mobile-shell')),
      ),
    );

    expect(find.text('mobile-shell'), findsOneWidget);
    expect(find.byType(ForgePage), findsNothing);
  });
}
