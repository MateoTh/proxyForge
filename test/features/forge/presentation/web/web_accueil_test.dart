import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/mpc/mpc_art.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_keys.dart';
import 'package:proxyforge/features/forge/presentation/mobile/widgets/mobile_buttons.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_colors.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_text.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/web/web_formats.dart';
import 'package:proxyforge/features/forge/presentation/widgets/forge_buttons.dart';
import 'package:proxyforge/features/forge/presentation/widgets/game_scope.dart';

import '../../../../support/forge_fakes.dart';
import '../../../../support/images.dart';
import '../../../../support/web_home_support.dart';

import 'package:proxyforge/features/forge/presentation/game_copy.dart';

/// FT-105 : accueils web recomposés (maquette page 7, W1 à W4 et W8).
void main() {
  setUpAll(loadBundledFonts);

  Future<({ForgeCubit cubit, ThumbLog thumbs})> pumpWide(
    WidgetTester tester, {
    Size size = const Size(1280, 800),
    String? text,
    ForgeHarness? harness,
    ImageProvider Function(Uri url)? images,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final cubit = (harness ?? ForgeHarness()).build();
    addTearDown(cubit.close);
    await cubit.start();
    cubit.setPaper(PaperSize.a4);
    final thumbs = ThumbLog();
    await tester.pumpWidget(
      MaterialApp(
        theme: forgeTheme(Brightness.light),
        home: BlocProvider<ForgeCubit>.value(
          value: cubit,
          child: ForgePage(
            isWeb: true,
            thumbnailImage: images == null
                ? thumbs.call
                : (url) {
                    thumbs.urls.add(url);
                    return images(url);
                  },
          ),
        ),
      ),
    );
    if (text != null) cubit.pasteText(text);
    await tester.pump(Duration.zero);
    return (cubit: cubit, thumbs: thumbs);
  }

  Future<({ForgeCubit cubit, ThumbLog thumbs})> pumpPhone(
    WidgetTester tester, {
    String? text,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final cubit = ForgeHarness().build();
    addTearDown(cubit.close);
    await cubit.start();
    final thumbs = ThumbLog();
    await tester.pumpWidget(
      MaterialApp(
        theme: forgeTheme(Brightness.light),
        home: BlocProvider<ForgeCubit>.value(
          value: cubit,
          child: MobileForgePage(thumbnailImage: thumbs.call, isWeb: true),
        ),
      ),
    );
    if (text != null) cubit.pasteText(text);
    await tester.pump(Duration.zero);
    return (cubit: cubit, thumbs: thumbs);
  }

  Finder inKey(Key key, String text) => find.descendant(
    of: find.byKey(key),
    matching: find.text(text, findRichText: true),
  );

  /// FT-114 : le titre est en trois lignes, chacune son `Text`.
  List<Text> titleTexts(WidgetTester tester, Key key) => tester
      .widgetList<Text>(
        find.descendant(of: find.byKey(key), matching: find.byType(Text)),
      )
      .toList();

  List<Uri> api(ThumbLog log) =>
      log.urls.where((u) => u.host == 'api.scryfall.com').toSet().toList();

  test('FT-105 — copy', () {
    expect(gameTitleLead, 'Vos proxies');
    expect(gameTitleAccent, 'prêts à imprimer.');
    expect(webDecklistTitle, 'Decklist');
    expect(webTryExampleShortLabel, 'Essayer un exemple');
    expect(
      webDecklistPlaceholder,
      '1 Kambal, Profiteering Mayor (OTJ) 211\n4 Lightning Bolt (2ED) 162\n'
      '…\nUne carte par ligne : quantité, nom, (SET) et numéro.',
    );
    expect(
      webDecklistPlaceholderMobile,
      '1 Kambal, Profiteering Mayor (OTJ) 211\n4 Lightning Bolt (2ED) 162\n'
      '…\nUne carte par ligne.',
    );
    expect(
      webSheetSlug(const PrintSettings(paper: PaperSize.a4)),
      'Massicot · A4 portrait · 3 × 3',
    );
    expect(
      webSheetSlug(
        const PrintSettings(paper: PaperSize.a4, cutLayout: CutLayout.press),
      ),
      'Presse · A4 paysage · 2 × 4',
    );
    expect(
      webSheetSlug(
        const PrintSettings(
          paper: PaperSize.a3,
          cutLayout: CutLayout.silhouette,
        ),
      ),
      'Silhouette · A3 portrait · 2 × (2 × 4)',
    );
  });

  group('FT-105 AC-1 — barre et traits', () {
    testWidgets('AC-1 - Bar 64, « proxyforge » 20 bold, strokes behind', (
      tester,
    ) async {
      await pumpWide(tester);

      final bar = tester.getRect(find.byKey(ForgeKeys.webAppBar));
      expect(bar.height, 64);
      final name = tester.widget<Text>(
        find.descendant(
          of: find.byKey(ForgeKeys.webAppBar),
          matching: find.text('proxyforge'),
        ),
      );
      expect(name.style!.fontSize, ForgeSize.title);
      expect(name.style!.fontWeight, FontWeight.w700);
      expect(tester.getRect(find.byKey(ForgeKeys.webSettings)).height, 32);

      final strokes = find.byKey(ForgeKeys.webStrokes);
      expect(strokes, findsOneWidget);
      final r = tester.getRect(strokes);
      expect(r.left, 660);
      expect(r.top, 0);
      expect(r.right, 1280);
      expect(
        find.ancestor(of: strokes, matching: find.byType(IgnorePointer)),
        findsWidgets,
      );
      expect(
        find.ancestor(of: strokes, matching: find.byType(ExcludeSemantics)),
        findsWidgets,
      );
    });
  });

  group('FT-105 AC-2 — W1 decklist vide', () {
    testWidgets('AC-2 - Title, line, card, steps, mention', (tester) async {
      await pumpWide(tester);

      final title = titleTexts(tester, ForgeKeys.webTitle);
      expect(title.map((t) => t.data), [
        'Vos proxies',
        'Magic',
        ',',
        'prêts à imprimer.',
      ]);
      expect(title.last.style?.color, ForgeColors.light.prt);
      expect(
        title.every((t) => t.style?.fontSize == ForgeSize.webTitle),
        isTrue,
      );
      expect(ForgeSize.webTitle, 84);
      final line = tester.widget<Text>(find.text(webHeroLine));
      expect(line.style!.fontSize, ForgeSize.title);

      expect(
        tester.getRect(find.byKey(ForgeKeys.webDecklistHeader)).height,
        42,
      );
      expect(inKey(ForgeKeys.webDropTarget, 'Decklist'), findsOneWidget);
      expect(
        inKey(ForgeKeys.webDropTarget, 'Choisir un fichier…'),
        findsOneWidget,
      );
      expect(tester.getRect(find.byKey(ForgeKeys.decklistField)).height, 132);
      expect(
        inKey(ForgeKeys.webTryExample, webTryExampleLabel),
        findsOneWidget,
      );
      expect(
        inKey(ForgeKeys.previewButton, 'Changer les artworks'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<ForgeSecondaryButton>(find.byKey(ForgeKeys.previewButton))
            .onPressed,
        isNull,
      );
      expect(
        tester
            .widget<ForgePrimaryButton>(find.byKey(ForgeKeys.forgeButton))
            .onPressed,
        isNull,
      );

      final steps = find.byKey(ForgeKeys.webSteps);
      expect(
        find.descendant(
          of: steps,
          matching: find.textContaining(
            'Collez votre decklist.',
            findRichText: true,
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: steps,
          matching: find.textContaining(
            'Gratuit, rien à installer, seul Scryfall est contacté.',
            findRichText: true,
          ),
        ),
        findsOneWidget,
      );

      final mention = tester.getRect(find.byKey(ForgeKeys.webMention));
      // FT-120 : le titre espacé (+26) rend la colonne trop haute pour 800 ;
      // la mention suit alors la colonne, 24 plus bas (au lieu d'être posée
      // à 18 du bas de la page).
      expect(mention.top, closeTo(tester.getRect(steps).bottom + 24, 1));
      expect(mention.left, 48);

      for (final gone in [
        'Vos cartes',
        'Comment ça marche',
        'Votre decklist',
        'DECKLIST',
        'Aperçu des cartes',
        'Vraies impressions Scryfall en HD, en français si vous voulez',
        'Choisir les impressions',
      ]) {
        expect(find.text(gone, findRichText: true), findsNothing, reason: gone);
      }
      expect(tester.takeException(), isNull);
    });
  });

  group('FT-105 AC-3 — planche', () {
    // FT-111 : sans plafond, la planche prend la hauteur (462 en 1280 × 800).
    testWidgets('AC-3 - Real page at 692, 462 wide, nine example cells', (
      tester,
    ) async {
      final home = await pumpWide(tester);
      await tester.pump(const Duration(seconds: 2));

      final sheet = find.byKey(ForgeKeys.webSheet);
      expect(sheet, findsOneWidget);
      expect(tester.getRect(sheet).left, 692);
      final paper = find.descendant(
        of: sheet,
        matching: find.byKey(ForgeKeys.sheet),
      );
      expect(tester.getSize(paper).width, closeTo(462, 1));
      expect(
        tester.widget<Text>(find.byKey(ForgeKeys.webSheetSlug)).data,
        'Massicot · A4 portrait · 3 × 3',
      );
      for (var i = 0; i < 9; i++) {
        expect(find.byKey(ForgeKeys.webSheetCell(i)), findsOneWidget);
      }
      // ignore: avoid_print
      print(
        'URLS ${webShowcaseSheet.map((c) => c.image).toSet().difference(home.thumbs.urls.toSet())}',
      );
      expect(
        home.thumbs.urls.toSet(),
        containsAll(webShowcaseSheet.map((c) => c.image).toSet()),
      );
      expect(api(home.thumbs), isEmpty);
      expect(
        find.ancestor(of: sheet, matching: find.byType(ExcludeSemantics)),
        findsWidgets,
      );
    });

    testWidgets('AC-3 - No sheet at 900 px, nothing overflows', (tester) async {
      await pumpWide(tester, size: const Size(900, 700));
      expect(find.byKey(ForgeKeys.webSheet), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('FT-105 AC-4 — W4 exemple et decklist collée', () {
    testWidgets('AC-4 - Example strip, « Effacer », no steps', (tester) async {
      await pumpWide(tester);

      await tester.tap(find.byKey(ForgeKeys.webTryExample));
      await tester.pump(Duration.zero);

      expect(
        inKey(ForgeKeys.webExampleStrip, webExampleLoaded),
        findsOneWidget,
      );
      expect(find.byKey(ForgeKeys.webClearExample), findsOneWidget);
      expect(find.byKey(ForgeKeys.webCountLine), findsNothing);
      expect(find.byKey(ForgeKeys.webSteps), findsNothing);
      expect(find.byKey(ForgeKeys.webTryExample), findsOneWidget);
      expect(find.byKey(ForgeKeys.webSheet), findsOneWidget);

      await tester.tap(find.byKey(ForgeKeys.webClearExample));
      await tester.pump(Duration.zero);
      expect(find.byKey(ForgeKeys.webExampleStrip), findsNothing);
      expect(find.byKey(ForgeKeys.webSteps), findsOneWidget);
    });

    testWidgets('AC-4 - Pasted decklist: count line and its own cards', (
      tester,
    ) async {
      final home = await pumpWide(
        tester,
        text: '1 Sol Ring (C21) 263\n2 Forest',
      );
      await tester.pump(const Duration(seconds: 1));

      expect(
        inKey(ForgeKeys.webCountLine, '2 lignes, 3 cartes reconnues'),
        findsOneWidget,
      );
      expect(find.byKey(ForgeKeys.webExampleStrip), findsNothing);
      expect(api(home.thumbs), [
        Uri.parse(
          'https://api.scryfall.com/cards/c21/263?format=image&version=normal',
        ),
      ]);
      expect(
        find.descendant(
          of: find.byKey(ForgeKeys.webSheet),
          matching: find.text('Forest'),
        ),
        findsNWidgets(2),
      );
      expect(find.byKey(ForgeKeys.webSheetCell(3)), findsNothing);
    });

    testWidgets('AC-4 - Nothing recognised: alert line', (tester) async {
      await pumpWide(tester, text: 'bonjour');
      expect(
        inKey(ForgeKeys.webCountLine, 'Aucune carte reconnue'),
        findsOneWidget,
      );
    });

    testWidgets('AC-4 - The sheet follows typing 500 ms later, images '
        '120 ms apart', (tester) async {
      final home = await pumpWide(tester, text: '1 Sol Ring (C21) 263');
      await tester.pump(const Duration(seconds: 1));
      expect(api(home.thumbs), hasLength(1));

      home.cubit.pasteText(
        '1 Sol Ring (C21) 263\n1 Arcane Signet (C20) 237\n'
        '1 Swords to Plowshares (WHO) 212',
      );
      await tester.pump(Duration.zero);
      await tester.pump(const Duration(milliseconds: 400));
      expect(api(home.thumbs), hasLength(1));
      await tester.pump(const Duration(milliseconds: 100));
      expect(api(home.thumbs), hasLength(2));
      await tester.pump(const Duration(milliseconds: 120));
      expect(api(home.thumbs), hasLength(3));
    });
  });

  // Retour de Matéo (2026-12-10) : une ligne sans extension montre la
  // première impression, comme l'Aperçu ; une extension qui ne donne rien
  // aussi.
  group('FT-105 AC-4b — première impression sans extension', () {
    final forest = Uri.parse('https://cards.scryfall.io/normal/forest.jpg');
    final solRing = Uri.parse('https://cards.scryfall.io/normal/sol-ring.jpg');

    ForgeHarness resolving() {
      final h = ForgeHarness();
      when(
        () => h.resolver.resolve(any(), onProgress: any(named: 'onProgress')),
      ).thenAnswer((i) async {
        final entries = i.positionalArguments.first as List<DeckEntry>;
        final urls = {'Forest': forest, 'Sol Ring': solRing};
        return ResolveResult(
          resolved: {
            for (final e in entries)
              if (urls[e.name] case final url?)
                e.key: ResolvedCard(
                  key: e.key,
                  name: e.name,
                  faces: const [],
                  thumbnailUrl: url,
                ),
          },
          notFound: const [],
        );
      });
      return h;
    }

    List<List<DeckEntry>> calls(ForgeHarness h) => [
      for (final c in verify(
        () => h.resolver.resolve(
          captureAny(),
          onProgress: any(named: 'onProgress'),
        ),
      ).captured)
        c as List<DeckEntry>,
    ];

    testWidgets('AC-4b - A line without set shows its first printing', (
      tester,
    ) async {
      final h = resolving();
      final home = await pumpWide(
        tester,
        harness: h,
        text: '1 Sol Ring (C21) 263\n2 Forest',
      );
      await tester.pump(const Duration(seconds: 1));

      final asked = calls(h);
      expect(asked, hasLength(1));
      expect([for (final e in asked.single) e.name], ['Forest']);
      expect(asked.single.single.setCode, isNull);
      expect(home.thumbs.urls.where((u) => u == forest), isNotEmpty);
      expect(
        tester
            .widgetList<Image>(
              find.descendant(
                of: find.byKey(ForgeKeys.webSheetCell(2)),
                matching: find.byType(Image),
              ),
            )
            .single
            .image,
        isA<ResizeImage>().having(
          (r) => r.imageProvider,
          'image',
          isA<MemoryImage>(),
        ),
      );
    });

    testWidgets('AC-4b - A set that gives nothing falls back to it', (
      tester,
    ) async {
      final h = resolving();
      final home = await pumpWide(
        tester,
        harness: h,
        text: '1 Sol Ring (C2) 26',
        images: (url) => url.host == 'api.scryfall.com'
            ? const FailingImage()
            : MemoryImage(kTransparentImage),
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));

      final asked = calls(h);
      expect(asked, hasLength(1));
      expect([for (final e in asked.single) e.name], ['Sol Ring']);
      expect(asked.single.single.setCode, isNull);
      expect(home.thumbs.urls.where((u) => u == solRing), isNotEmpty);
    });

    testWidgets('AC-4b - Nothing to ask for the example or a full decklist', (
      tester,
    ) async {
      final h = resolving();
      await pumpWide(tester, harness: h, text: '1 Sol Ring (C21) 263');
      await tester.pump(const Duration(seconds: 1));
      verifyNever(
        () => h.resolver.resolve(any(), onProgress: any(named: 'onProgress')),
      );
    });
  });

  group('FT-138 — la planche montre l’art MPC de la ligne', () {
    const line =
        '1 Lightning Bolt (2ED) 162 [mpc: dom1 Dom]\n1 Sol Ring (C21) 263';
    final dom = const MpcArt(id: 'dom1', creator: 'Dom').thumbnailUrl;

    /// L'accueil lit le catalogue du jeu dans [GameScope].
    Future<ThumbLog> pumpHome(
      WidgetTester tester, {
      required bool mpc,
      bool phone = false,
      String text = line,
      ThumbLog? log,
    }) async {
      tester.view.physicalSize = phone
          ? const Size(390, 844)
          : const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final cubit = ForgeHarness().build();
      addTearDown(cubit.close);
      await cubit.start();
      final thumbs = log ?? ThumbLog();
      await tester.pumpWidget(
        MaterialApp(
          theme: forgeTheme(Brightness.light),
          home: GameScope(
            game: GameId.magic,
            games: const [GameId.magic],
            onSelect: null,
            mpc: mpc,
            child: BlocProvider<ForgeCubit>.value(
              value: cubit,
              child: phone
                  ? MobileForgePage(thumbnailImage: thumbs.call)
                  : ForgePage(thumbnailImage: thumbs.call),
            ),
          ),
        ),
      );
      cubit.pasteText(text);
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 150));
      }
      return thumbs;
    }

    for (final phone in [false, true]) {
      testWidgets('Its thumbnail, not the printing (phone: $phone)', (
        tester,
      ) async {
        final thumbs = await pumpHome(tester, mpc: true, phone: phone);
        expect(thumbs.urls, contains(dom));
        expect(thumbs.urls.where((u) => '$u'.contains('/2ed/162')), isEmpty);
        expect(thumbs.urls.where((u) => '$u'.contains('/c21/263')), isNotEmpty);
      });
    }

    testWidgets('Without a catalog (site, store): the printing', (
      tester,
    ) async {
      final thumbs = await pumpHome(tester, mpc: false);
      expect(thumbs.urls, isNot(contains(dom)));
      expect(thumbs.urls.where((u) => '$u'.contains('/2ed/162')), isNotEmpty);
    });

    testWidgets('A thumbnail that fails leaves the name, no other art', (
      tester,
    ) async {
      final thumbs = await pumpHome(
        tester,
        mpc: true,
        text: '1 Lightning Bolt (2ED) 162 [mpc: dom1 Dom]',
        log: ThumbLog(fail: true),
      );
      expect(thumbs.urls.where((u) => '$u'.contains('/2ed/162')), isEmpty);
      expect(
        find.descendant(
          of: find.byKey(ForgeKeys.webSheetCell(0)),
          matching: find.text('Lightning Bolt'),
        ),
        findsOneWidget,
      );
    });
  });

  group('FT-105 AC-5 — W8 téléphone', () {
    testWidgets('AC-5 - Title 44, card, links, buttons, sheet, mention', (
      tester,
    ) async {
      final phone = await pumpPhone(tester);

      final title = titleTexts(tester, MobileKeys.webHeroTitle);
      expect(title.map((t) => t.data).join(' '), contains('Magic'));
      expect(title.every((t) => t.style?.fontSize == ForgeSize.screen), isTrue);
      expect(tester.getRect(find.byKey(MobileKeys.decklistField)).height, 118);
      expect(tester.getRect(find.byKey(MobileKeys.webChooseFile)).height, 44);
      expect(
        inKey(MobileKeys.webTryExample, webTryExampleShortLabel),
        findsOneWidget,
      );
      expect(tester.getRect(find.byKey(MobileKeys.webTryExample)).height, 44);

      for (final key in [
        MobileKeys.previewCardsButton,
        MobileKeys.forgeButton,
      ]) {
        final r = tester.getRect(find.byKey(key));
        expect(r.width, 390 - 32);
      }
      expect(
        tester
            .widget<MobileSecondaryButton>(
              find.byKey(MobileKeys.previewCardsButton),
            )
            .label,
        'Changer les artworks',
      );

      await tester.scrollUntilVisible(
        find.byKey(MobileKeys.webMention),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      final sheet = find.byKey(MobileKeys.webSheet);
      expect(sheet, findsOneWidget);
      expect(
        tester
            .getSize(
              find.descendant(of: sheet, matching: find.byKey(ForgeKeys.sheet)),
            )
            .width,
        closeTo(250, 0.5),
      );
      expect(find.text(webMentionShort), findsOneWidget);
      expect(api(phone.thumbs), isEmpty);

      for (final gone in [
        'Coller',
        'Sortie',
        'Recto-verso',
        'Comment ça marche',
        'DECKLIST',
      ]) {
        expect(find.text(gone), findsNothing, reason: gone);
      }
      expect(find.byKey(MobileKeys.pasteButton), findsNothing);
      expect(find.byKey(MobileKeys.rowOutput), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('AC-5 - Example: strip and « Effacer »', (tester) async {
      await pumpPhone(tester);
      await tester.tap(find.byKey(MobileKeys.webTryExample));
      await tester.pump(Duration.zero);
      expect(find.byKey(MobileKeys.webExampleStrip), findsOneWidget);
      await tester.tap(find.byKey(MobileKeys.webClearExample));
      await tester.pump(Duration.zero);
      expect(find.byKey(MobileKeys.webExampleStrip), findsNothing);
    });
  });
}
