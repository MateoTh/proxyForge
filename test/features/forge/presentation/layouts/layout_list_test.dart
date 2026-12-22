import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/game/card_format.dart';
import 'package:proxyforge/features/forge/domain/models/custom_layout.dart';
import 'package:proxyforge/features/forge/domain/models/layout_source.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_colors.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/layouts/layout_keys.dart';
import 'package:proxyforge/features/forge/presentation/widgets/layouts/layout_list.dart';
import 'package:proxyforge/l10n/app_strings_en.dart';
import 'package:proxyforge/l10n/app_strings_scope.dart';

/// FT-137 L2 (AC-12, AC-20) : la liste des dispositions des Réglages.
void main() {
  final coin = CustomLayout.copyOf(
    CutLayout.guillotine,
    paper: PaperSize.a4,
    bleed: Bleed.mm1,
    id: 'a1',
    name: 'Massicot sans le coin',
  ).toggleBlank((2, 2));
  final serree = CustomLayout.copyOf(
    CutLayout.silhouette,
    paper: PaperSize.a4,
    bleed: Bleed.mm1,
    id: 'b2',
    name: 'Silhouette serrée',
  );
  final a4 = const PrintSettings(paper: PaperSize.a4)
      .saveLayout(coin)
      .saveLayout(serree);

  final events = <String>[];

  LayoutEditActions actions() => LayoutEditActions(
    onNew: () => events.add('new'),
    onEdit: (id) => events.add('edit $id'),
    onDuplicate: (from) => events.add(switch (from) {
      FixedLayoutSource(:final kind) => 'dup ${kind.name}',
      CustomLayoutSource(:final id) => 'dup $id',
    }),
    onDelete: (id) => events.add('delete $id'),
  );

  Future<void> pump(
    WidgetTester tester,
    PrintSettings print, {
    bool editable = true,
    bool english = false,
    CardFormat format = CardFormat.magic,
  }) async {
    events.clear();
    tester.view.physicalSize = const Size(900, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Widget list = LayoutList(
      print: print,
      format: format,
      gameName: 'Magic',
      rowHeight: editable ? 40 : 48,
      onFixed: (kind) => events.add('fixed ${kind.name}'),
      onCustom: (id) => events.add('custom $id'),
      edit: editable ? actions() : null,
    );
    if (english) {
      list = AppStringsScope(strings: const AppStringsEn(), child: list);
    }
    await tester.pumpWidget(
      MaterialApp(
        theme: forgeTheme(Brightness.dark),
        home: Scaffold(
          body: SizedBox(width: 460, child: SingleChildScrollView(child: list)),
        ),
      ),
    );
  }

  String rowText(WidgetTester tester, Key key) => [
    for (final t in tester.widgetList<Text>(
      find.descendant(of: find.byKey(key), matching: find.byType(Text)),
    ))
      t.data ?? t.textSpan!.toPlainText(),
  ].join(' | ');

  testWidgets('ED1 : fixes, légende, perso, « Nouvelle disposition… »', (
    tester,
  ) async {
    await pump(tester, a4);
    expect(
      rowText(tester, LayoutKeys.fixed(CutLayout.guillotine)),
      'Massicot | A4 portrait · 3 × 3 · 9 cartes',
    );
    expect(
      rowText(tester, LayoutKeys.fixed(CutLayout.press)),
      'Presse | A4 paysage · 4 × 2 · 8 cartes',
    );
    expect(
      rowText(tester, LayoutKeys.fixed(CutLayout.silhouette)),
      'Silhouette | A4 paysage · 4 × 2 · 8 cartes',
    );
    expect(
      rowText(tester, LayoutKeys.custom('a1')),
      'Massicot sans le coin | A4 portrait · 3 × 3 · 8 cartes',
    );
    expect(find.text('Mes dispositions'), findsOneWidget);
    expect(find.text('Nouvelle disposition…'), findsOneWidget);
    // Ordre : fixes, légende, perso, nouvelle.
    double top(Finder f) => tester.getTopLeft(f).dy;
    expect(
      top(find.byKey(LayoutKeys.fixed(CutLayout.silhouette))),
      lessThan(top(find.text('Mes dispositions'))),
    );
    expect(
      top(find.text('Mes dispositions')),
      lessThan(top(find.byKey(LayoutKeys.custom('a1')))),
    );
    expect(
      top(find.byKey(LayoutKeys.custom('b2'))),
      lessThan(top(find.byKey(LayoutKeys.newLayout))),
    );
    expect(
      tester.getSize(find.byKey(LayoutKeys.custom('a1'))).height,
      closeTo(40, 1),
    );
  });

  testWidgets('ligne choisie inversée ; un clic choisit', (tester) async {
    await pump(tester, a4.withLayout('a1'));
    final c = ForgeColors.dark;
    Color? fill(Key key) =>
        (tester
                    .widget<Container>(
                      find
                          .descendant(
                            of: find.byKey(key),
                            matching: find.byType(Container),
                          )
                          .first,
                    )
                    .decoration
                as BoxDecoration?)
            ?.color;
    expect(fill(LayoutKeys.custom('a1')), c.fg1);
    expect(fill(LayoutKeys.fixed(CutLayout.guillotine)), isNot(c.fg1));
    await tester.tap(find.byKey(LayoutKeys.custom('b2')));
    await tester.tap(find.byKey(LayoutKeys.fixed(CutLayout.press)));
    expect(events, ['custom b2', 'fixed press']);
  });

  testWidgets('actions sur la ligne choisie : Modifier, Dupliquer, '
      'Supprimer ; fixe : Dupliquer pour modifier (ED1b, ED6d)', (
    tester,
  ) async {
    await pump(tester, a4.withLayout('a1'));
    expect(find.byKey(LayoutKeys.edit('a1')), findsOneWidget);
    expect(find.byKey(LayoutKeys.delete('a1')), findsOneWidget);
    expect(find.byKey(LayoutKeys.edit('b2')), findsNothing);
    await tester.tap(find.byKey(LayoutKeys.edit('a1')));
    await tester.tap(find.byKey(LayoutKeys.duplicate('a1')));
    await tester.tap(find.byKey(LayoutKeys.delete('a1')));
    expect(events, ['edit a1', 'dup a1', 'delete a1']);

    // Survol d'une fixe : une seule action.
    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: Offset.zero);
    addTearDown(gesture.removePointer);
    await gesture.moveTo(
      tester.getCenter(find.byKey(LayoutKeys.fixed(CutLayout.press))),
    );
    await tester.pump();
    final dup = find.byKey(LayoutKeys.duplicate(CutLayout.press.name));
    expect(dup, findsOneWidget);
    expect(find.byKey(LayoutKeys.edit(CutLayout.press.name)), findsNothing);
    expect(
      find.byWidgetPredicate(
        (w) => w is Tooltip && w.message == 'Dupliquer pour modifier',
      ),
      findsOneWidget,
    );
    events.clear();
    await tester.tap(dup);
    expect(events, ['dup press']);
  });

  testWidgets('« Nouvelle disposition… » ouvre la création', (tester) async {
    await pump(tester, a4);
    await tester.tap(find.byKey(LayoutKeys.newLayout));
    expect(events, ['new']);
  });

  testWidgets('ED11 : sous Letter, perso grisées « pour A4 », Dupliquer '
      'seul, non sélectionnables', (tester) async {
    await pump(tester, a4.withPaper(PaperSize.letter));
    expect(
      rowText(tester, LayoutKeys.custom('a1')),
      'Massicot sans le coin | pour A4',
    );
    expect(
      rowText(tester, LayoutKeys.fixed(CutLayout.guillotine)),
      'Massicot | Letter portrait · 3 × 3 · 9 cartes',
    );
    await tester.tap(find.byKey(LayoutKeys.custom('a1')), warnIfMissed: false);
    expect(events, isEmpty);
    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: Offset.zero);
    addTearDown(gesture.removePointer);
    await gesture.moveTo(tester.getCenter(find.byKey(LayoutKeys.custom('a1'))));
    await tester.pump();
    expect(find.byKey(LayoutKeys.edit('a1')), findsNothing);
    expect(find.byKey(LayoutKeys.delete('a1')), findsNothing);
    await tester.tap(find.byKey(LayoutKeys.duplicate('a1')));
    expect(events, ['dup a1']);
  });

  testWidgets('H4 : jeu aux cartes plus grandes, perso qui ne tient plus', (
    tester,
  ) async {
    final wide = CustomLayout.copyOf(
      CutLayout.guillotine,
      paper: PaperSize.a4,
      bleed: Bleed.mm1,
      id: 'w',
      name: 'Serrée',
    ).withGapX(0).withColumns(3);
    await pump(
      tester,
      const PrintSettings(paper: PaperSize.a4).saveLayout(wide),
      format: const CardFormat(widthMm: 70, heightMm: 95, cornerRadiusMm: 3),
    );
    expect(
      rowText(tester, LayoutKeys.custom('w')),
      'Serrée | trop grande pour Magic',
    );
  });

  testWidgets('ED9 : téléphone, sans actions ni « Nouvelle disposition… », '
      'lignes de 48', (tester) async {
    await pump(tester, a4.withLayout('a1'), editable: false);
    expect(find.byKey(LayoutKeys.newLayout), findsNothing);
    expect(find.byKey(LayoutKeys.edit('a1')), findsNothing);
    expect(find.byKey(LayoutKeys.duplicate('a1')), findsNothing);
    expect(
      tester.getSize(find.byKey(LayoutKeys.custom('b2'))).height,
      closeTo(48, 1),
    );
    await tester.tap(find.byKey(LayoutKeys.custom('b2')));
    expect(events, ['custom b2']);
  });

  testWidgets('en anglais', (tester) async {
    await pump(tester, a4, english: true);
    expect(find.text('My layouts'), findsOneWidget);
    expect(find.text('New layout…'), findsOneWidget);
    expect(
      rowText(tester, LayoutKeys.custom('a1')),
      'Massicot sans le coin | A4 portrait · 3 × 3 · 8 cards',
    );
  });
}
