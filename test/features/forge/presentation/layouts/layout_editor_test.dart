import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/custom_layout.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/layouts/layout_editor.dart';
import 'package:proxyforge/features/forge/presentation/widgets/layouts/layout_keys.dart';
import 'package:proxyforge/features/forge/presentation/widgets/layouts/layout_sheet.dart';

/// FT-137 L2 (AC-14 à AC-16, AC-18) : l'éditeur plein écran.
void main() {
  CustomLayout copy(CutLayout kind, {PaperSize paper = PaperSize.a4}) =>
      CustomLayout.copyOf(
        kind,
        paper: paper,
        bleed: Bleed.mm1,
        id: 'x',
        name: '${kind.name} — copie',
      );

  late List<CustomLayout> saved;
  late List<String> events;

  Future<void> pump(WidgetTester tester, CustomLayout layout) async {
    saved = [];
    events = [];
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var current = layout;
    await tester.pumpWidget(
      MaterialApp(
        theme: forgeTheme(Brightness.dark),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => LayoutEditor(
              layout: current,
              bleed: Bleed.mm1,
              takenNames: const {'Massicot', 'Presse', 'Silhouette', 'Autre'},
              onSave: (l) {
                saved.add(l);
                setState(() => current = l);
              },
              onClose: () => events.add('close'),
              onDuplicate: () => events.add('duplicate'),
              onDelete: () => events.add('delete'),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  String text(WidgetTester tester, Key key) {
    final w = tester.widget(find.byKey(key));
    if (w is Text) return w.data ?? w.textSpan!.toPlainText();
    if (w is TextField) return w.controller!.text;
    throw StateError('$w');
  }

  Future<void> type(
    WidgetTester tester,
    LayoutField field,
    String value,
  ) async {
    await tester.enterText(find.byKey(LayoutKeys.field(field)), value);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
  }

  Future<void> tapKey(WidgetTester tester, Key key) async {
    await tester.tap(find.byKey(key));
    await tester.pump();
  }

  bool saveEnabled(WidgetTester tester) =>
      tester.widget<LayoutSaveButton>(find.byKey(LayoutKeys.save)).enabled;

  LayoutSlotView slot(WidgetTester tester, int n) =>
      tester.widget<LayoutSlotView>(find.byKey(LayoutKeys.slot(n)));

  testWidgets('ED3 : barre, feuille, colonne, pied', (tester) async {
    await pump(tester, copy(CutLayout.guillotine).withName('Massicot — copie'));
    expect(text(tester, LayoutKeys.editorName), 'Massicot — copie');
    expect(find.text('Disposition'), findsOneWidget);
    expect(find.text('copie de Massicot'), findsOneWidget);
    expect(find.text('A4 · 210 × 297 mm'), findsOneWidget);
    expect(find.text('Dupliquer'), findsOneWidget);
    expect(find.text('Supprimer'), findsOneWidget);
    expect(text(tester, LayoutKeys.count), '9 cartes par planche');
    expect(
      find.text(
        'Cartes de 63 × 88 mm. Fond perdu : 1 mm, réglé dans Impression.',
      ),
      findsOneWidget,
    );
    expect(
      text(tester, LayoutKeys.legend),
      'A4 portrait · grille 195 × 270 mm, fond perdu compris',
    );
    for (var n = 1; n <= 9; n++) {
      expect(slot(tester, n).blank, isFalse);
    }
    expect(text(tester, LayoutKeys.field(LayoutField.columns)), '3');
    expect(text(tester, LayoutKeys.field(LayoutField.rows)), '3');
    expect(text(tester, LayoutKeys.field(LayoutField.gapX)), '2 mm');
    expect(text(tester, LayoutKeys.field(LayoutField.gapY)), '2 mm');
    expect(text(tester, LayoutKeys.field(LayoutField.offsetX)), '0 mm');
    expect(find.text('Centrée sur la feuille.'), findsOneWidget);
    expect(find.byKey(LayoutKeys.recentre), findsNothing);
    expect(
      find.text('Au clavier, au 0,05 mm près ; − et + par pas de 0,5 mm.'),
      findsOneWidget,
    );
    expect(find.text('Aucun'), findsOneWidget);
    expect(
      find.text('Cliquez un emplacement sur la feuille pour le laisser vide.'),
      findsOneWidget,
    );
    expect(text(tester, LayoutKeys.status), 'Enregistrée');
    expect(saveEnabled(tester), isFalse);
    expect(find.byKey(LayoutKeys.problem), findsNothing);
  });

  testWidgets('ED4 : un clic laisse vide, un second remplit', (tester) async {
    await pump(tester, copy(CutLayout.guillotine));
    await tapKey(tester, LayoutKeys.slot(9));
    expect(slot(tester, 9).blank, isTrue);
    expect(
      find.descendant(
        of: find.byKey(LayoutKeys.slot(9)),
        matching: find.text('vide'),
      ),
      findsOneWidget,
    );
    expect(text(tester, LayoutKeys.count), '8 cartes par planche');
    expect(find.text('1 vide : n° 9'), findsOneWidget);
    expect(text(tester, LayoutKeys.status), 'Modifications non enregistrées');
    expect(saveEnabled(tester), isTrue);
    await tapKey(tester, LayoutKeys.slot(3));
    expect(find.text('2 vides : n° 3, 9'), findsOneWidget);
    await tapKey(tester, LayoutKeys.slot(3));
    expect(slot(tester, 3).blank, isFalse);
    await tapKey(tester, LayoutKeys.fillAll);
    expect(slot(tester, 9).blank, isFalse);
    expect(text(tester, LayoutKeys.count), '9 cartes par planche');
    expect(text(tester, LayoutKeys.status), 'Enregistrée');
  });

  testWidgets('pas-à-pas et saisie au 0,05 mm (M5, D1, D2)', (tester) async {
    await pump(tester, copy(CutLayout.guillotine));
    await tapKey(tester, LayoutKeys.plus(LayoutField.gapX));
    expect(text(tester, LayoutKeys.field(LayoutField.gapX)), '2,5 mm');
    await tapKey(tester, LayoutKeys.minus(LayoutField.gapX));
    await tapKey(tester, LayoutKeys.minus(LayoutField.gapX));
    expect(text(tester, LayoutKeys.field(LayoutField.gapX)), '1,5 mm');
    await type(tester, LayoutField.gapX, '1,23');
    expect(text(tester, LayoutKeys.field(LayoutField.gapX)), '1,25 mm');
    await type(tester, LayoutField.gapY, '-3');
    expect(text(tester, LayoutKeys.field(LayoutField.gapY)), '0 mm');
    await type(tester, LayoutField.gapY, 'n’importe');
    expect(text(tester, LayoutKeys.field(LayoutField.gapY)), '0 mm');
    await type(tester, LayoutField.offsetY, '-0,05');
    expect(text(tester, LayoutKeys.field(LayoutField.offsetY)), '−0,05 mm');
    await tapKey(tester, LayoutKeys.plus(LayoutField.columns));
    expect(text(tester, LayoutKeys.field(LayoutField.columns)), '4');
    await tapKey(tester, LayoutKeys.minus(LayoutField.columns));
    await tapKey(tester, LayoutKeys.minus(LayoutField.rows));
    expect(text(tester, LayoutKeys.count), '6 cartes par planche');
  });

  testWidgets('décalage : « + », « Recentrer » (ED7)', (tester) async {
    await pump(tester, copy(CutLayout.guillotine));
    await type(tester, LayoutField.offsetX, '4');
    expect(text(tester, LayoutKeys.field(LayoutField.offsetX)), '+4 mm');
    expect(find.text('Centrée sur la feuille.'), findsNothing);
    await tapKey(tester, LayoutKeys.recentre);
    expect(text(tester, LayoutKeys.field(LayoutField.offsetX)), '0 mm');
    expect(find.text('Centrée sur la feuille.'), findsOneWidget);
  });

  testWidgets('ED5 : erreur, cartes fautives, enregistrement bloqué', (
    tester,
  ) async {
    await pump(tester, copy(CutLayout.guillotine));
    await tapKey(tester, LayoutKeys.plus(LayoutField.columns));
    expect(text(tester, LayoutKeys.count), '12 cartes par planche');
    expect(
      find.textContaining(
        'La grille dépasse de la feuille : 25 mm à gauche, 25 mm à droite.',
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        'Réduisez les colonnes, les écarts ou le décalage, ou changez '
        'd’orientation.',
      ),
      findsOneWidget,
    );
    expect(
      text(tester, LayoutKeys.legend),
      'A4 portrait · grille 260 × 270 mm, fond perdu compris',
    );
    for (final n in [1, 4, 5, 8, 9, 12]) {
      expect(slot(tester, n).faulty, isTrue, reason: '$n');
    }
    for (final n in [2, 3, 6, 7, 10, 11]) {
      expect(slot(tester, n).faulty, isFalse, reason: '$n');
    }
    expect(saveEnabled(tester), isFalse);
    expect(
      text(tester, LayoutKeys.status),
      'Corrigez le dépassement pour enregistrer.',
    );
    await tester.tap(find.byKey(LayoutKeys.save));
    expect(saved, isEmpty);
  });

  testWidgets('ED5b : avertissement, enregistrement possible', (tester) async {
    await pump(tester, copy(CutLayout.guillotine));
    await type(tester, LayoutField.offsetX, '4');
    expect(
      find.textContaining(
        'La grille dépasse de la zone imprimable : 0,5 mm à droite.',
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        'L’imprimante peut rogner ces bords. Vous pouvez enregistrer quand '
        'même.',
      ),
      findsOneWidget,
    );
    expect(saveEnabled(tester), isTrue);
    await tapKey(tester, LayoutKeys.save);
    expect(saved.single.offsetX, 4);
    expect(text(tester, LayoutKeys.status), 'Enregistrée');
  });

  testWidgets('nom vide ou pris : enregistrement bloqué (D4, H2)', (
    tester,
  ) async {
    await pump(tester, copy(CutLayout.guillotine));
    await tester.enterText(find.byKey(LayoutKeys.editorName), '  ');
    await tester.pump();
    expect(text(tester, LayoutKeys.status), 'Donnez un nom à la disposition.');
    expect(saveEnabled(tester), isFalse);
    await tester.enterText(find.byKey(LayoutKeys.editorName), 'massicot');
    await tester.pump();
    expect(text(tester, LayoutKeys.status), 'Ce nom est déjà pris.');
    expect(saveEnabled(tester), isFalse);
    await tester.enterText(find.byKey(LayoutKeys.editorName), 'Sans le coin');
    await tester.pump();
    await tapKey(tester, LayoutKeys.save);
    expect(saved.single.name, 'Sans le coin');
  });

  testWidgets('retour : ferme ; avec des modifications, confirmation (D7)', (
    tester,
  ) async {
    await pump(tester, copy(CutLayout.guillotine));
    await tapKey(tester, LayoutKeys.editorBack);
    expect(events, ['close']);
    events.clear();
    await tapKey(tester, LayoutKeys.slot(1));
    await tester.tap(find.byKey(LayoutKeys.editorBack));
    await tester.pumpAndSettle();
    expect(find.text('Abandonner les modifications ?'), findsOneWidget);
    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();
    expect(events, isEmpty);
    await tester.tap(find.byKey(LayoutKeys.editorBack));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abandonner'));
    await tester.pumpAndSettle();
    expect(events, ['close']);
    expect(saved, isEmpty);
  });

  testWidgets('« Annuler » abandonne et ferme ; Dupliquer, Supprimer', (
    tester,
  ) async {
    await pump(tester, copy(CutLayout.guillotine));
    await tapKey(tester, LayoutKeys.editorDuplicate);
    await tapKey(tester, LayoutKeys.editorDelete);
    expect(events, ['duplicate', 'delete']);
    events.clear();
    await tapKey(tester, LayoutKeys.slot(1));
    await tapKey(tester, LayoutKeys.cancel);
    expect(events, ['close']);
    // Dupliquer avec des modifications : d'abord les abandonner (H3).
    events.clear();
    await tester.tap(find.byKey(LayoutKeys.editorDuplicate));
    await tester.pumpAndSettle();
    expect(find.text('Abandonner les modifications ?'), findsOneWidget);
    await tester.tap(find.text('Abandonner'));
    await tester.pumpAndSettle();
    expect(events, ['duplicate']);
    expect(saved, isEmpty);
  });

  testWidgets('ED10 : copie de Presse, deux écarts', (tester) async {
    await pump(tester, copy(CutLayout.press));
    expect(text(tester, LayoutKeys.field(LayoutField.gapX)), '2 mm');
    expect(text(tester, LayoutKeys.field(LayoutField.gapY)), '24 mm');
    expect(
      text(tester, LayoutKeys.legend),
      'A4 paysage · grille 260 × 202 mm, fond perdu compris',
    );
    await tester.tap(find.text('Portrait'));
    await tester.pump();
    expect(text(tester, LayoutKeys.legend), startsWith('A4 portrait'));
  });

  testWidgets('ED7 : copie de Silhouette en A4', (tester) async {
    await pump(tester, copy(CutLayout.silhouette));
    expect(find.text('Repères Silhouette'), findsOneWidget);
    expect(
      find.text('Repères fixes : les cartes restent dans leur zone.'),
      findsOneWidget,
    );
    expect(
      find.text(
        'Sur la feuille imprimée seulement : le fichier de coupe garde la '
        'grille centrée.',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'Fichier de coupe : seulement en A4, pour des cartes de 63 × 88 mm.',
      ),
      findsNothing,
    );
    expect(text(tester, LayoutKeys.field(LayoutField.gapX)), '1,25 mm');
    expect(find.byKey(LayoutKeys.silhouetteZone), findsOneWidget);
    // D8 : orientation verrouillée.
    await tester.tap(find.text('Portrait'), warnIfMissed: false);
    await tester.pump();
    expect(text(tester, LayoutKeys.legend), startsWith('A4 paysage'));
    expect(text(tester, LayoutKeys.status), 'Enregistrée');
  });

  testWidgets('ED7b : hors de la zone des repères = erreur', (tester) async {
    await pump(tester, copy(CutLayout.silhouette));
    await type(tester, LayoutField.gapX, '10');
    expect(
      find.textContaining(
        'La grille sort de la zone des repères : 3,5 mm à gauche, 3,5 mm à '
        'droite.',
      ),
      findsOneWidget,
    );
    expect(saveEnabled(tester), isFalse);
  });

  testWidgets('ED12 : copie de Silhouette pour Letter, la phrase', (
    tester,
  ) async {
    await pump(tester, copy(CutLayout.silhouette, paper: PaperSize.letter));
    expect(
      find.text(
        'Fichier de coupe : seulement en A4, pour des cartes de 63 × 88 mm.',
      ),
      findsOneWidget,
    );
  });
}
