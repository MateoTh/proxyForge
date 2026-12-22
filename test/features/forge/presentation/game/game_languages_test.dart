import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/app/app.dart';
import 'package:proxyforge/features/forge/domain/game/game_catalog.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/presentation/widgets/settings_groups.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/formats.dart';
import 'package:proxyforge/features/forge/presentation/widgets/game_scope.dart';
import 'package:proxyforge/features/forge/presentation/widgets/game_title.dart';

import '../../../../support/forge_fakes.dart';
import '../../../../support/game_fakes.dart';
import '../../../../support/orchestrator_fakes.dart';
import '../../../../support/web_home_support.dart';

/// FIX du 2026-12-11 (retour de Matéo) : en Yu-Gi-Oh!, choisir le français
/// dans les Réglages ne changeait rien, sans que l'app le dise. Les Réglages
/// ne proposent plus que les langues du jeu courant.
void main() {
  setUpAll(loadBundledFonts);

  test('the shown language is the preferred one when the game offers it', () {
    expect(
      shownLanguage(CardLanguage.values, CardLanguage.fr),
      CardLanguage.fr,
    );
    expect(
      shownLanguage(const [CardLanguage.en], CardLanguage.fr),
      CardLanguage.en,
    );
    expect(
      shownLanguage(const [CardLanguage.en, CardLanguage.fr], CardLanguage.ja),
      CardLanguage.en,
    );
  });

  testWidgets('the settings offer only the languages of the current game', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final h = ForgeHarness();
    final cubit = h.build(
      games: GameCatalog({
        GameId.magic: () => h.magic,
        // Anglais seul, comme Yu-Gi-Oh! et Riftbound.
        GameId.yugioh: () =>
            fakeGame(resolver: FakeResolver(), id: GameId.yugioh),
      }),
    );
    addTearDown(cubit.close);
    await cubit.start();
    cubit.dismissGameIntro();
    await cubit.setPreferredLanguage(CardLanguage.fr);
    await tester.pumpWidget(ProxyforgeApp(cubit: cubit));
    await tester.pumpAndSettle();

    List<CardLanguage> offered() =>
        GameScope.languagesOf(tester.element(find.byType(GameTitle)));
    expect(offered(), CardLanguage.values);

    cubit.selectGame(GameId.yugioh);
    await tester.pumpAndSettle();
    expect(offered(), const [CardLanguage.en]);

    cubit.openSettings();
    await tester.pumpAndSettle();
    // FT-132 : la langue des cartes est dans « Cartes et illustration ».
    await tester.tap(find.byKey(ForgeKeys.settingsGroup(SettingsGroup.cards)));
    await tester.pumpAndSettle();
    final menu = find.byKey(ForgeKeys.languageMenu);
    expect(
      find.descendant(of: menu, matching: find.text('Anglais')),
      findsOneWidget,
      reason: 'le français choisi pour Magic ne s’affiche pas ici',
    );
    await tester.tap(menu);
    await tester.pumpAndSettle();
    expect(
      find.byKey(ForgeKeys.languageOption(CardLanguage.en)),
      findsOneWidget,
    );
    expect(find.byKey(ForgeKeys.languageOption(CardLanguage.fr)), findsNothing);
    // Le choix enregistré pour les autres jeux n'est pas touché.
    expect(cubit.state.settings.preferredLanguage, CardLanguage.fr);
  });
}
