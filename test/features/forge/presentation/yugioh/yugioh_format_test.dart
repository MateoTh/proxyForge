import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/app/app.dart';
import 'package:proxyforge/features/forge/data/yugioh/yugioh_game.dart';
import 'package:proxyforge/features/forge/domain/crop_frame.dart';
import 'package:proxyforge/features/forge/domain/game/card_format.dart';
import 'package:proxyforge/features/forge/domain/game/game_catalog.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/design.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/formats.dart';
import 'package:proxyforge/features/forge/presentation/web/web_formats.dart';
import 'package:proxyforge/features/forge/presentation/widgets/card_tile.dart';

import '../../../../support/forge_fakes.dart';
import '../../../../support/images.dart';
import '../../../../support/web_home_support.dart';
import '../../../../support/yugioh_fixtures.dart';

/// FT-118 AC-8 : la planche et ses légendes au format 59 × 86.
void main() {
  setUpAll(loadBundledFonts);

  const ygo = CardFormat.yugioh;
  const a4 = PrintSettings(paper: PaperSize.a4);
  const a3 = PrintSettings(paper: PaperSize.a3);
  const a4Bleed = PrintSettings(paper: PaperSize.a4, bleed: Bleed.mm3);

  group('FT-118 AC-8 grid lines follow the format of the game', () {
    test('A4 portrait: 9 cards; A3 landscape: 18 cards', () {
      expect(
        gridSlug(a4, format: ygo),
        'A4 portrait · 3 × 3 → 9 cartes par feuille',
      );
      expect(
        gridIndication(a3, format: ygo),
        '2 × (3 × 3) → 18 cartes par feuille · paysage',
      );
    });

    test('3 mm of bleed on A4: 9 smaller cards where Magic has 8', () {
      expect(
        gridIndication(a4Bleed, format: ygo),
        '3 × 3 → 9 cartes par feuille · portrait',
      );
      expect(gridIndication(a4Bleed), '4 × 2 → 8 cartes par feuille · paysage');
      expect(
        gridSlug(a4Bleed, format: ygo),
        'A4 portrait · 3 × 3 → 9 cartes par feuille',
      );
      expect(
        webSheetSlug(a4Bleed, format: ygo),
        'Massicot · A4 portrait · 3 × 3',
      );
      expect(webSheetSlug(a4Bleed), 'Massicot · A4 paysage · 2 × 4');
    });

    test('the duplex phrase follows the orientation of that grid', () {
      expect(a4Bleed.duplex, Duplex.longEdge);
      expect(
        duplexFlipPhrase(a4Bleed, format: ygo),
        isNot(duplexFlipPhrase(a4Bleed)),
      );
    });

    test('Magic and Pokémon are the default, unchanged', () {
      expect(gridSlug(a4), gridSlug(a4, format: CardFormat.magic));
      expect(gridSlug(a4), gridSlug(a4, format: CardFormat.pokemon));
      expect(
        gridIndication(a3),
        gridIndication(a3, format: CardFormat.pokemon),
      );
    });
  });

  group('FT-118 AC-8 crop legends', () {
    test('the cut legend names the card of the game', () {
      expect(cropCutLegendOf(ygo), 'Coupe — bord de la carte, 59 × 86 mm');
      expect(cropCutLegendOf(CardFormat.magic), cropCutLegend);
      expect(cropCutLegend, 'Coupe — bord de la carte, 63 × 88 mm');
    });

    test('the status says 59:86', () {
      final fits = CropFrame.initial(const ImageSize(813, 1185), format: ygo);
      expect(
        cropStatus(fits, upscale: true, format: ygo),
        contains('Déjà au format 59:86'),
      );
      final cropped = CropFrame.initial(
        const ImageSize(2000, 1500),
        format: ygo,
      );
      expect(
        cropStatus(cropped, upscale: false, format: ygo),
        contains('recadré en 59:86'),
      );
      expect(
        cropStatus(
          CropFrame.initial(const ImageSize(2000, 1500)),
          upscale: false,
        ),
        contains('recadré en 63:88'),
      );
    });
  });

  group('FT-118 AC-8 the example sheet of the home', () {
    tearDown(thumbnailHosts.clear);

    testWidgets('in Yu-Gi-Oh!, a cell has the 59:86 ratio', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      // Les vignettes de la planche passent par le magasin, jamais par
      // `NetworkImage` (AC-6).
      final asked = <Uri>[];
      thumbnailHosts['images.ygoprodeck.com'] = (url) {
        asked.add(url);
        return MemoryImage(kTransparentImage);
      };
      final h = ForgeHarness();
      final cubit = h.build(
        games: GameCatalog({
          GameId.magic: () => h.magic,
          GameId.yugioh: () => yugiohGame(gateway: FixtureYgoprodeck()),
        }),
      );
      addTearDown(cubit.close);
      await cubit.start();
      cubit.dismissGameIntro();
      cubit.setPaper(PaperSize.a4);
      await tester.pumpWidget(ProxyforgeApp(cubit: cubit));
      await tester.pumpAndSettle();

      final magicCell = tester.getSize(find.byKey(ForgeKeys.webSheetCell(0)));
      expect(magicCell.width / magicCell.height, closeTo(63 / 88, 0.005));

      cubit.selectGame(GameId.yugioh);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final cell = tester.getSize(find.byKey(ForgeKeys.webSheetCell(0)));
      expect(cell.width / cell.height, closeTo(59 / 86, 0.005));
      for (var i = 0; i < 9; i++) {
        expect(find.byKey(ForgeKeys.webSheetCell(i)), findsOneWidget);
      }
      expect(
        asked.toSet().map((u) => u.path),
        contains('/images/cards_small/13597785.jpg'),
      );
      expect(asked.every((u) => u.path.contains('/cards_small/')), isTrue);
    });
  });
}
