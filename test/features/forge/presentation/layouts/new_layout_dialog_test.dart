import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/custom_layout.dart';
import 'package:proxyforge/features/forge/domain/models/layout_source.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/layouts/layout_keys.dart';
import 'package:proxyforge/features/forge/presentation/widgets/layouts/new_layout_dialog.dart';

/// FT-137 L2 (AC-13, ED2) : le dialogue « Nouvelle disposition ».
void main() {
  final coin = CustomLayout.copyOf(
    CutLayout.guillotine,
    paper: PaperSize.a4,
    bleed: Bleed.mm1,
    id: 'a1',
    name: 'Massicot sans le coin',
  ).toggleBlank((2, 2));
  final letter = CustomLayout.copyOf(
    CutLayout.guillotine,
    paper: PaperSize.letter,
    bleed: Bleed.mm1,
    id: 'l1',
    name: 'Massicot US',
  );
  final print = const PrintSettings(paper: PaperSize.a4)
      .saveLayout(coin)
      .saveLayout(letter);

  late List<(LayoutSource, String)> created;
  late int cancelled;

  Future<void> pump(WidgetTester tester, {LayoutSource? from}) async {
    created = [];
    cancelled = 0;
    tester.view.physicalSize = const Size(1000, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: forgeTheme(Brightness.dark),
        home: Scaffold(
          body: Center(
            child: NewLayoutDialog(
              print: print,
              from: from ?? const FixedLayoutSource(CutLayout.guillotine),
              onCreate: (from, name) => created.add((from, name)),
              onCancel: () => cancelled++,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  TextField nameField(WidgetTester tester) =>
      tester.widget<TextField>(find.byKey(LayoutKeys.newName));

  testWidgets('nom prérempli et sélectionné, résumé, papier et sa note', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text('Nouvelle disposition'), findsOneWidget);
    final controller = nameField(tester).controller!;
    expect(controller.text, 'Massicot — copie');
    expect(controller.selection.start, 0);
    expect(controller.selection.end, controller.text.length);
    expect(find.text('A4 portrait · 3 × 3 · 9 cartes'), findsOneWidget);
    expect(find.text('A4 · 210 × 297 mm'), findsOneWidget);
    expect(find.text('celui choisi dans Impression'), findsOneWidget);
    expect(
      find.text(
        'La disposition est créée pour ce papier et le garde. L’origine '
        'n’est pas modifiée.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('menu d’origine : fixes et perso du papier, le nom suit', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.byKey(LayoutKeys.originMenu));
    await tester.pumpAndSettle();
    expect(find.text('Presse').last, findsOneWidget);
    expect(find.text('Massicot sans le coin').last, findsOneWidget);
    expect(find.text('Massicot US'), findsNothing);
    await tester.tap(find.text('Massicot sans le coin').last);
    await tester.pumpAndSettle();
    expect(nameField(tester).controller!.text, 'Massicot sans le coin — copie');
    expect(find.text('A4 portrait · 3 × 3 · 8 cartes'), findsOneWidget);
  });

  testWidgets('« Créer et modifier » rend l’origine et le nom', (tester) async {
    await pump(tester, from: const FixedLayoutSource(CutLayout.press));
    expect(nameField(tester).controller!.text, 'Presse — copie');
    await tester.enterText(find.byKey(LayoutKeys.newName), 'Ma presse');
    await tester.tap(find.byKey(LayoutKeys.createAndEdit));
    expect(created, [(const FixedLayoutSource(CutLayout.press), 'Ma presse')]);
  });

  testWidgets('nom vide : « Créer et modifier » inerte ; « Annuler » ne crée '
      'rien', (tester) async {
    await pump(tester);
    await tester.enterText(find.byKey(LayoutKeys.newName), '   ');
    await tester.pump();
    await tester.tap(find.byKey(LayoutKeys.createAndEdit));
    expect(created, isEmpty);
    await tester.tap(find.text('Annuler'));
    expect(cancelled, 1);
    expect(created, isEmpty);
  });
}
