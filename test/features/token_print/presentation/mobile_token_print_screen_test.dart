import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_keys.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_colors.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/token_print/presentation/cubit/token_print_cubit.dart';
import 'package:proxyforge/features/token_print/presentation/mobile/token_print_keys.dart';
import 'package:proxyforge/features/token_print/presentation/mobile/token_print_page.dart';

import '../../../support/images.dart';
import '../../../support/token_print_fakes.dart';

const _phone = Size(402, 874);

/// FT-071 AC-5 : écran Jetons thermiques (maquette rangées 2 à 5).
void main() {
  late TokenPrintHarness h;
  late TokenPrintCubit cubit;
  var homes = 0;

  setUp(() {
    h = TokenPrintHarness();
    cubit = h.build();
    homes = 0;
  });

  tearDown(() => cubit.close());

  Future<void> pump(
    WidgetTester tester, {
    Brightness brightness = Brightness.light,
  }) async {
    tester.view.physicalSize = _phone;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: forgeTheme(brightness),
        home: BlocProvider<TokenPrintCubit>.value(
          value: cubit,
          child: TokenPrintPage(
            thumbnailImage: fakeThumbnail,
            onHome: () => homes++,
          ),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> search(WidgetTester tester, String query) async {
    await tester.enterText(find.byKey(TokenPrintKeys.searchField), query);
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    await tester.pump();
  }

  Future<void> addToSeries(
    WidgetTester tester,
    String query, {
    int quantity = 1,
  }) async {
    await search(tester, query);
    await tester.tap(find.byKey(TokenPrintKeys.resultTile(0)));
    await tester.pump();
    await tester.pump();
    for (var i = 1; i < quantity; i++) {
      await tester.tap(find.byKey(TokenPrintKeys.previewPlus));
      await tester.pump();
    }
    await tester.tap(find.byKey(TokenPrintKeys.previewAdd));
    await tester.pump();
  }

  group('FT-071 AC-5 — série vide', () {
    testWidgets('AC-5 - bar, search field, printer band, empty state', (
      tester,
    ) async {
      await pump(tester);

      expect(find.text('Jetons thermiques'), findsOneWidget);
      expect(find.byKey(MobileKeys.homeBack), findsOneWidget);
      expect(find.text('Nom du jeton'), findsOneWidget);
      expect(find.text('Aucune imprimante'), findsOneWidget);
      expect(find.text('Choisir'), findsOneWidget);
      expect(
        find.text('Cherche un jeton pour commencer une série.'),
        findsOneWidget,
      );
      expect(find.text('Imprimer la série'), findsOneWidget);
      expect(find.byKey(TokenPrintKeys.paperLine), findsNothing);
      final print = tester.widget<ButtonStyleButton>(
        find.descendant(
          of: find.byKey(TokenPrintKeys.printSeries),
          matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
        ),
      );
      expect(print.onPressed, isNull);

      final field = tester.getRect(find.byKey(TokenPrintKeys.searchBox));
      expect(field.height, 48);
      expect(field.left, 16);
      expect(field.width, 402 - 32);
      final band = tester.getRect(find.byKey(TokenPrintKeys.printerBand));
      expect(band.height, 52);
      expect(band.top - field.bottom, closeTo(12, 1));
    });

    testWidgets('AC-5 - chevron returns to Accueil', (tester) async {
      await pump(tester);

      await tester.tap(find.byKey(MobileKeys.homeBack));

      expect(homes, 1);
    });
  });

  group('FT-071 AC-5 — résultats', () {
    testWidgets('AC-5 - count, tiles, type without “Token”', (tester) async {
      await pump(tester);

      await search(tester, 'goblin');

      expect(find.text('6 illustrations'), findsOneWidget);
      expect(find.byKey(TokenPrintKeys.resultTile(0)), findsOneWidget);
      expect(find.text('Creature — Goblin'), findsWidgets);
      expect(find.textContaining('Token Creature'), findsNothing);
      expect(find.text('SLD 2421'), findsOneWidget);
      expect(find.text('Wizard of Barge'), findsOneWidget);
      expect(find.text('1/1'), findsWidgets);
      expect(find.byKey(TokenPrintKeys.printerBand), findsNothing);
      expect(find.byKey(TokenPrintKeys.printSeries), findsNothing);
      expect(find.byKey(TokenPrintKeys.searchClear), findsOneWidget);

      final tile = tester.getRect(find.byKey(TokenPrintKeys.resultArt(0)));
      expect(tile.width / tile.height, closeTo(626 / 457, 0.02));
      final second = tester.getRect(find.byKey(TokenPrintKeys.resultArt(1)));
      expect(second.left - tile.right, closeTo(12, 1));
    });

    testWidgets('AC-5 - singular count', (tester) async {
      h.gateway.answers['saproling'] = [
        {...tokenFixture('search_goblin').first, 'name': 'Saproling'},
      ];
      await pump(tester);

      await search(tester, 'saproling');

      expect(find.text('1 illustration'), findsOneWidget);
    });

    testWidgets('AC-5 - loading skeletons', (tester) async {
      h.gateway.pending['goblin'] = Completer();
      await pump(tester);

      await search(tester, 'goblin');

      expect(find.text('Recherche sur Scryfall...'), findsOneWidget);
      expect(find.byKey(TokenPrintKeys.skeletons), findsOneWidget);
    });

    testWidgets('AC-5 - no result', (tester) async {
      await pump(tester);

      await search(tester, 'zzzz');

      expect(find.text('Aucun jeton nommé “zzzz”'), findsOneWidget);
      expect(
        find.text('Les noms de jetons sont en anglais, comme sur Scryfall.'),
        findsOneWidget,
      );
      expect(find.byKey(TokenPrintKeys.searchRetry), findsNothing);
    });

    testWidgets('AC-5 - Scryfall down, retry', (tester) async {
      h.gateway.error = scryfallDown;
      await pump(tester);
      await search(tester, 'goblin');

      expect(find.text('Scryfall injoignable'), findsOneWidget);
      expect(
        find.text('api.scryfall.com ne répond pas. Vérifie la connexion.'),
        findsOneWidget,
      );

      h.gateway.error = null;
      await tester.tap(find.byKey(TokenPrintKeys.searchRetry));
      await tester.pump();
      await tester.pump();
      expect(find.text('6 illustrations'), findsOneWidget);
    });

    testWidgets('AC-5 - clear button goes back to the series', (tester) async {
      await pump(tester);
      await search(tester, 'goblin');

      await tester.tap(find.byKey(TokenPrintKeys.searchClear));
      await tester.pump();

      expect(find.byKey(TokenPrintKeys.printerBand), findsOneWidget);
      expect(find.text('goblin'), findsNothing);
    });
  });

  group('FT-071 AC-5 — aperçu', () {
    testWidgets('AC-5 - sheet: name, type, ticket 204 wide, meta, quantity', (
      tester,
    ) async {
      await pump(tester);
      await search(tester, 'treasure');

      await tester.tap(find.byKey(TokenPrintKeys.resultTile(0)));
      await tester.pump();
      await tester.pump();

      expect(find.byKey(TokenPrintKeys.previewSheet), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(TokenPrintKeys.previewSheet),
          matching: find.text('Token Artifact — Treasure'),
        ),
        findsOneWidget,
      );
      final ticket = tester.getSize(find.byKey(TokenPrintKeys.previewTicket));
      expect(ticket.width, 204);
      expect(ticket.height, closeTo(204 * 536 / 384, 0.5));
      expect(find.text('THOB 13'), findsWidgets);
      expect(find.text('Quantité'), findsOneWidget);
      expect(find.text('Ajouter à la série'), findsOneWidget);
      expect(find.text('Imprimer maintenant'), findsOneWidget);
    });

    testWidgets('AC-5 - unavailable art, retry', (tester) async {
      h.fetcher.error = scryfallDown;
      await pump(tester);
      await search(tester, 'treasure');
      await tester.tap(find.byKey(TokenPrintKeys.resultTile(0)));
      await tester.pump();
      await tester.pump();

      expect(find.text('Illustration indisponible'), findsOneWidget);
      final add = tester.widget<ButtonStyleButton>(
        find.descendant(
          of: find.byKey(TokenPrintKeys.previewAdd),
          matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
        ),
      );
      expect(add.onPressed, isNull);

      h.fetcher.error = null;
      await tester.tap(find.byKey(TokenPrintKeys.previewRetry));
      await tester.pump();
      await tester.pump();
      expect(find.text('Illustration indisponible'), findsNothing);
    });

    testWidgets('AC-5 - scrim and close button close the sheet', (
      tester,
    ) async {
      await pump(tester);
      await search(tester, 'treasure');
      await tester.tap(find.byKey(TokenPrintKeys.resultTile(0)));
      await tester.pump();

      await tester.tap(find.byKey(TokenPrintKeys.previewClose));
      await tester.pump();
      expect(find.byKey(TokenPrintKeys.previewSheet), findsNothing);

      await tester.tap(find.byKey(TokenPrintKeys.resultTile(0)));
      await tester.pump();
      await tester.tapAt(const Offset(200, 150));
      await tester.pump();
      expect(find.byKey(TokenPrintKeys.previewSheet), findsNothing);
    });
  });

  group('FT-071 AC-5 — série prête', () {
    testWidgets('AC-5 - add ×4: row, header, footer, paper', (tester) async {
      await pump(tester);

      await addToSeries(tester, 'treasure', quantity: 4);

      expect(find.byKey(TokenPrintKeys.previewSheet), findsNothing);
      expect(find.text('SÉRIE'), findsOneWidget);
      expect(find.text('1 jeton · 4 tickets'), findsOneWidget);
      expect(find.text('Voir la bande'), findsOneWidget);
      expect(find.text('Treasure'), findsOneWidget);
      expect(find.text('×4'), findsOneWidget);
      expect(find.text('Imprimer la série — 4 jetons'), findsOneWidget);
      expect(find.text('≈ 28 cm de papier'), findsOneWidget);
      expect(
        find.text('Cherche un jeton pour commencer une série.'),
        findsNothing,
      );
      final row = tester.getSize(find.byKey(TokenPrintKeys.seriesRow(0)));
      expect(row.height, greaterThanOrEqualTo(76));
      final thumb = tester.getSize(find.byKey(TokenPrintKeys.seriesTicket(0)));
      expect(thumb.width, 40);
    });

    testWidgets('AC-5 - two tokens: plural header', (tester) async {
      await pump(tester);
      await addToSeries(tester, 'treasure', quantity: 2);
      await addToSeries(tester, 'goblin');

      expect(find.text('2 jetons · 3 tickets'), findsOneWidget);
      expect(find.text('Imprimer la série — 3 jetons'), findsOneWidget);
      expect(find.text('≈ 21 cm de papier'), findsOneWidget);
    });

    testWidgets('AC-5 - counter and trash', (tester) async {
      await pump(tester);
      await addToSeries(tester, 'treasure', quantity: 2);

      await tester.tap(find.byKey(TokenPrintKeys.seriesPlus(0)));
      await tester.pump();
      expect(find.text('×3'), findsOneWidget);
      await tester.tap(find.byKey(TokenPrintKeys.seriesMinus(0)));
      await tester.pump();
      expect(find.text('×2'), findsOneWidget);

      await tester.tap(find.byKey(TokenPrintKeys.seriesRemove(0)));
      await tester.pump();
      expect(
        find.text('Cherche un jeton pour commencer une série.'),
        findsOneWidget,
      );
    });

    testWidgets('AC-5 - swipe left removes, “Supprimer” in red', (
      tester,
    ) async {
      await pump(tester);
      await addToSeries(tester, 'treasure');

      await tester.drag(
        find.byKey(TokenPrintKeys.seriesRow(0)),
        const Offset(-60, 0),
      );
      await tester.pump();
      expect(find.text('Supprimer'), findsOneWidget);
      final red = tester.widget<ColoredBox>(
        find.byKey(TokenPrintKeys.seriesSwipe(0)),
      );
      expect(red.color, ForgeColors.light.er);

      await tester.drag(
        find.byKey(TokenPrintKeys.seriesRow(0)),
        const Offset(-400, 0),
      );
      await tester.pumpAndSettle();
      expect(cubit.state.series, isEmpty);
    });

    testWidgets('AC-5 - strip screen and back', (tester) async {
      await pump(tester);
      await addToSeries(tester, 'treasure', quantity: 2);

      await tester.tap(find.byKey(TokenPrintKeys.stripButton));
      await tester.pump();
      await tester.pump();

      expect(find.text('Bande à imprimer'), findsOneWidget);
      expect(find.text('2 tickets · ≈ 14 cm'), findsOneWidget);
      expect(
        find.text(
          'Tickets séparés de 3 mm, pointillé de découpe entre chaque jeton.',
        ),
        findsOneWidget,
      );
      expect(tester.getSize(find.byKey(TokenPrintKeys.stripImage)).width, 220);
      expect(find.text('Imprimer la série — 2 jetons'), findsOneWidget);

      await tester.tap(find.byKey(TokenPrintKeys.stripBack));
      await tester.pump();
      expect(find.text('SÉRIE'), findsOneWidget);
    });

    testWidgets('AC-5 - dark theme renders the ready series', (tester) async {
      await pump(tester, brightness: Brightness.dark);
      await addToSeries(tester, 'treasure');

      expect(find.text('Imprimer la série — 1 jetons'), findsNothing);
      expect(find.text('Imprimer la série — 1 jeton'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
