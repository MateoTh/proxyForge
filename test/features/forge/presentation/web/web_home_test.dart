import 'dart:convert';
import 'dart:io';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/crop_frame.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/design.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_failure.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/ports/pickers.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_colors.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/web/web_app_bar.dart';
import 'package:proxyforge/features/forge/presentation/web/web_card_tile.dart';
import 'package:proxyforge/features/forge/presentation/web/web_formats.dart';
import 'package:proxyforge/features/forge/presentation/web/web_showcase.dart';
import 'package:proxyforge/features/forge/presentation/web/web_your_cards.dart';
import 'package:proxyforge/features/forge/presentation/widgets/brand.dart';
import 'package:proxyforge/features/forge/presentation/widgets/card_tile.dart';
import 'package:proxyforge/features/forge/presentation/widgets/drop_zone.dart';
import 'package:proxyforge/features/forge/presentation/widgets/engine_indicator.dart';
import 'package:proxyforge/features/forge/presentation/widgets/error_card.dart';
import 'package:proxyforge/features/forge/presentation/widgets/forge_buttons.dart';
import 'package:proxyforge/features/forge/presentation/widgets/settings_row.dart';

import '../../../../support/forge_fakes.dart';
import '../../../../support/images.dart';
import '../../../../support/web_home_support.dart';

class _TextDrop extends DropItemFile {
  _TextDrop(this._name, this._text) : super('blob:http://localhost/42');

  final String _name;
  final String _text;

  @override
  String get name => _name;

  @override
  Future<String> readAsString({Encoding encoding = utf8}) async => _text;

  @override
  Future<Uint8List> readAsBytes() async =>
      Uint8List.fromList(utf8.encode(_text));
}

typedef HomeHarness = ({ForgeCubit cubit, ForgeHarness h, ThumbLog thumbs});

Future<HomeHarness> pumpHome(
  WidgetTester tester, {
  Size size = const Size(1280, 800),
  String? text,
  bool animations = false,
  bool isWeb = true,
  ThumbLog? thumbs,
  ForgeState Function(ForgeState)? state,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  if (!animations) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }
  final h = ForgeHarness();
  final cubit = h.build();
  addTearDown(cubit.close);
  await cubit.start();
  // Réglages web par défaut (FT-087) : A4, fond perdu 1 mm.
  cubit.setPaper(PaperSize.a4);
  final log = thumbs ?? ThumbLog();
  await tester.pumpWidget(
    MaterialApp(
      theme: forgeTheme(Brightness.light),
      home: BlocProvider<ForgeCubit>.value(
        value: cubit,
        child: ForgePage(isWeb: isWeb, thumbnailImage: log.call),
      ),
    ),
  );
  if (text != null) cubit.pasteText(text);
  if (state != null) cubit.emit(state(cubit.state));
  // Le Cubit livre son état dans une micro-tâche : `pump(Duration.zero)` la
  // vide avant de dessiner (un `pump()` nu ne dessine que si une frame est
  // déjà demandée).
  await tester.pump(Duration.zero);
  return (cubit: cubit, h: h, thumbs: log);
}

Rect rectOf(WidgetTester tester, Key key) => tester.getRect(find.byKey(key));

bool insideViewport(WidgetTester tester, Rect r) {
  final size = tester.view.physicalSize / tester.view.devicePixelRatio;
  return r.top >= 0 &&
      r.left >= 0 &&
      r.bottom <= size.height + 0.5 &&
      r.right <= size.width + 0.5;
}

Finder decklistCard() => find.byKey(ForgeKeys.webDropTarget);

PreviewCard _card(String key, String name) {
  final print = key.split('~').first;
  return PreviewCard(
    key: CardKey(key),
    originalKey: CardKey(key),
    name: name,
    set: print.split('-').first,
    number: print.split('-').last,
    qty: 1,
    dfc: false,
    thumbnailUrl: Uri.parse('https://c/normal/$key.jpg'),
    oracleId: 'O-$key',
    lang: CardLanguage.en,
    large: [
      CardFace(
        side: FaceSide.front,
        imageUrl: Uri.parse('https://cards.scryfall.io/png/front/$key.png'),
      ),
    ],
  );
}

ForgeState Function(ForgeState) previewState({ZoomSession? zoom}) =>
    (s) => s.copyWith(
      phase: ForgePhase.preview,
      preview: PreviewState(
        summary: const RunSummary(lineCount: 1, cardCount: 1),
        cards: [_card('c21-263', 'Sol Ring')],
        zoom: zoom,
      ),
    );

void main() {
  setUpAll(() async {
    registerFallbackValue(<DeckEntry>[]);
    await loadBundledFonts();
  });

  group('FT-089 AC-1 — barre de l\'app web', () {
    testWidgets('AC-1 - The web page shows the web bar, not the brand bar', (
      tester,
    ) async {
      await pumpHome(tester);

      expect(find.byType(WebAppBar), findsOneWidget);
      expect(find.byKey(ForgeKeys.webAppBar), findsOneWidget);
      expect(find.byType(BrandBar), findsNothing);
      expect(tester.getSize(find.byType(WebAppBar)).height, WebAppBar.height);
      expect(find.text('proxyforge'), findsOneWidget);
    });

    testWidgets('AC-1 - The native desktop keeps the brand bar', (
      tester,
    ) async {
      await pumpHome(tester, isWeb: false, size: const Size(960, 718));

      expect(find.byType(BrandBar), findsOneWidget);
      expect(find.byType(WebAppBar), findsNothing);
      expect(find.byKey(ForgeKeys.webHowItWorks), findsNothing);
    });

    testWidgets('AC-1 - « Comment ça marche » only on the empty home', (
      tester,
    ) async {
      final home = await pumpHome(tester);
      expect(find.byKey(ForgeKeys.webHowItWorks), findsOneWidget);
      expect(find.text(webHowItWorksLabel), findsOneWidget);

      home.cubit.pasteText('1 Sol Ring (C21) 263');
      await tester.pump(Duration.zero);

      expect(find.byKey(ForgeKeys.webHowItWorks), findsNothing);
    });

    testWidgets('AC-1 - « Comment ça marche » scrolls to the steps', (
      tester,
    ) async {
      await pumpHome(tester, size: const Size(720, 800));
      // Sous le pli, le bloc est construit mais « hors scène » pour les
      // finders (`SliverFillRemaining` ne déclare pas d'étendue de cache).
      expect(
        insideViewport(
          tester,
          tester.getRect(find.byKey(ForgeKeys.webSteps, skipOffstage: false)),
        ),
        isFalse,
        reason: 'à 720, les étapes viennent au défilement',
      );

      await tester.tap(find.byKey(ForgeKeys.webHowItWorks));
      await tester.pumpAndSettle();

      final steps = rectOf(tester, ForgeKeys.webSteps);
      expect(steps.top, greaterThanOrEqualTo(WebAppBar.height - 0.5));
      expect(insideViewport(tester, steps), isTrue);
    });

    testWidgets('AC-1 - « Réglages » opens the settings, not during a run', (
      tester,
    ) async {
      final home = await pumpHome(tester);
      expect(find.byKey(ForgeKeys.webSettings), findsOneWidget);

      await tester.tap(find.byKey(ForgeKeys.webSettings));
      await tester.pump();
      expect(home.cubit.state.settingsOpen, isTrue);

      home.cubit.closeSettings();
      home.cubit.emit(home.cubit.state.copyWith(phase: ForgePhase.running));
      await tester.pump(Duration.zero);

      expect(
        tester.widget<WebAppBar>(find.byType(WebAppBar)).onSettings,
        isNull,
      );
    });

    testWidgets(
      'AC-1 - « Réglages » is disabled while the zoom or the crop is open',
      (tester) async {
        final home = await pumpHome(
          tester,
          state: previewState(
            zoom: const ZoomSession(
              mode: ZoomMode.cards,
              card: CardKey('c21-263'),
            ),
          ),
        );
        expect(home.cubit.state.preview?.zoom, isNotNull);

        expect(
          tester.widget<WebAppBar>(find.byType(WebAppBar)).onSettings,
          isNull,
        );
      },
    );

    testWidgets('AC-1 - « Réglages » is disabled while the crop is open', (
      tester,
    ) async {
      await pumpHome(
        tester,
        state: (s) => previewState()(s).copyWith(
          preview: previewState()(s).preview!.copyWith(
            crop: CropSession(
              sourcePath: '/u/bolt-alter.png',
              frame: CropFrame.initial(const ImageSize(1200, 900)),
              cardName: 'Sol Ring',
              code: 'C21 263',
              suggestedName: 'bolt-alter',
              applyTo: 1,
              dfc: false,
            ),
          ),
        ),
      );
      expect(
        tester.widget<WebAppBar>(find.byType(WebAppBar)).onSettings,
        isNull,
      );
    });

    testWidgets('AC-1 - Settings opened from Done leave it intact', (
      tester,
    ) async {
      final home = await pumpHome(
        tester,
        state: (s) => s.copyWith(
          phase: ForgePhase.done,
          outcome: const ForgeOutcome(
            pdfs: [
              PdfOutcome(
                path: '/out/deck.pdf',
                pageCount: 2,
                bytes: 1000,
                paper: 'A4',
                duplexPages: 0,
              ),
            ],
          ),
        ),
      );
      final before = home.cubit.state.outcome;

      await tester.tap(find.byKey(ForgeKeys.webSettings));
      await tester.pump();
      expect(home.cubit.state.settingsOpen, isTrue);
      await tester.tap(find.byKey(ForgeKeys.settingsClose));
      await tester.pump();

      expect(home.cubit.state.settingsOpen, isFalse);
      expect(home.cubit.state.phase, ForgePhase.done);
      expect(home.cubit.state.outcome, same(before));
    });

    testWidgets('AC-1 - Settings opened from the preview leave it intact', (
      tester,
    ) async {
      final home = await pumpHome(tester, state: previewState());
      final before = home.cubit.state.preview;
      expect(home.cubit.state.phase, ForgePhase.preview);
      expect(
        tester.widget<WebAppBar>(find.byType(WebAppBar)).onSettings,
        isNotNull,
      );

      await tester.tap(find.byKey(ForgeKeys.webSettings));
      await tester.pump();
      expect(home.cubit.state.settingsOpen, isTrue);
      await tester.tap(find.byKey(ForgeKeys.settingsClose));
      await tester.pump();

      expect(home.cubit.state.settingsOpen, isFalse);
      expect(home.cubit.state.phase, ForgePhase.preview);
      expect(home.cubit.state.preview, same(before));
    });

    // P5, essai réel : le champ de l'accueil avait le focus et disparaît en
    // quittant l'accueil ; Échap doit encore fermer les Réglages.
    testWidgets('AC-1 - Escape closes the settings after leaving the home', (
      tester,
    ) async {
      final home = await pumpHome(tester);
      final field = find.descendant(
        of: find.byKey(ForgeKeys.decklistField),
        matching: find.byType(EditableText),
      );
      await tester.tap(field);
      await tester.enterText(field, '1 Sol Ring (C21) 263');
      await tester.pump(Duration.zero);

      home.cubit.emit(previewState()(home.cubit.state));
      await tester.pump(Duration.zero);
      await tester.tap(find.byKey(ForgeKeys.webSettings));
      await tester.pump();
      expect(home.cubit.state.settingsOpen, isTrue);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();

      expect(home.cubit.state.settingsOpen, isFalse);
      expect(home.cubit.state.phase, ForgePhase.preview);
    });
  });

  group('FT-089 AC-2 — accueil ordinateur, première visite (A1)', () {
    testWidgets('AC-2 - The blocks of the first visit', (tester) async {
      final home = await pumpHome(tester);

      expect(find.text(webHeroTitle), findsOneWidget);
      expect(find.text(webHeroLine), findsOneWidget);
      expect(decklistCard(), findsOneWidget);
      expect(find.byKey(ForgeKeys.decklistField), findsOneWidget);
      expect(find.byKey(ForgeKeys.webChooseFile), findsOneWidget);
      expect(find.text(webChooseFileLabel), findsOneWidget);
      expect(find.byKey(ForgeKeys.webTryExample), findsOneWidget);
      for (final g in webGuarantees) {
        expect(find.text(g), findsOneWidget, reason: g);
      }
      expect(find.byKey(ForgeKeys.webShowcase), findsOneWidget);
      expect(find.byKey(ForgeKeys.webSteps), findsOneWidget);
      for (final (title, _) in webSteps) {
        expect(find.text(title), findsOneWidget, reason: title);
      }
      expect(find.byKey(ForgeKeys.webMention), findsOneWidget);
      expect(find.text(webMentionLong), findsOneWidget);

      expect(find.byType(DropZone), findsNothing);
      expect(find.byType(OrDivider), findsNothing);
      expect(find.byType(SettingsRow), findsNothing);
      expect(find.byType(EngineIndicator), findsNothing);
      expect(find.byKey(ForgeKeys.webYourCards), findsNothing);
      expect(find.byKey(ForgeKeys.webStepTrail), findsNothing);

      final preview = find.byKey(ForgeKeys.previewButton);
      final forge = find.byKey(ForgeKeys.forgeButton);
      expect(preview, findsOneWidget);
      expect(forge, findsOneWidget);
      // QA : le Cubit refuse déjà sans decklist ; on vérifie les boutons.
      expect(
        tester.widget<ForgeSecondaryButton>(preview).onPressed,
        isNull,
        reason: 'désactivé sans decklist',
      );
      expect(
        tester.widget<ForgePrimaryButton>(forge).onPressed,
        isNull,
        reason: 'désactivé sans decklist',
      );
      await tester.tap(preview, warnIfMissed: false);
      await tester.tap(forge, warnIfMissed: false);
      await tester.pump();
      expect(home.cubit.state.phase, ForgePhase.idle);
      expect(home.h.pipeline.runs, 0);
    });

    testWidgets('AC-2 - The decklist card fits without scrolling', (
      tester,
    ) async {
      await pumpHome(tester);
      expect(insideViewport(tester, tester.getRect(decklistCard())), isTrue);
      expect(
        insideViewport(tester, rectOf(tester, ForgeKeys.webMention)),
        isTrue,
        reason: 'à 1280 × 800, le pied est visible',
      );

      await pumpHome(tester, size: const Size(720, 800));
      expect(insideViewport(tester, tester.getRect(decklistCard())), isTrue);
    });

    testWidgets('AC-2 - The decklist card fits once filled', (tester) async {
      for (final size in const [Size(1280, 800), Size(720, 800)]) {
        await pumpHome(tester, size: size, text: webExampleDecklist);
        expect(
          insideViewport(tester, tester.getRect(decklistCard())),
          isTrue,
          reason: '$size',
        );
      }
    });

    testWidgets('AC-2 - No overflow, whatever the width', (tester) async {
      for (final width in const [720.0, 900.0, 1079.0, 1080.0, 1440.0]) {
        await pumpHome(tester, size: Size(width, 800));
        expect(tester.takeException(), isNull, reason: 'vide, $width');
        await pumpHome(
          tester,
          size: Size(width, 800),
          text: webExampleDecklist,
        );
        expect(tester.takeException(), isNull, reason: 'exemple, $width');
      }
    });

    testWidgets('AC-2 - Two columns from 1080 px, one below', (tester) async {
      await pumpHome(tester, size: const Size(1080, 800));
      var card = tester.getRect(decklistCard());
      var showcase = rectOf(tester, ForgeKeys.webShowcase);
      expect(showcase.left, greaterThan(card.right));
      expect(showcase.top, lessThan(card.bottom));

      await pumpHome(tester, size: const Size(1079, 800));
      card = tester.getRect(decklistCard());
      showcase = rectOf(tester, ForgeKeys.webShowcase);
      expect(showcase.top, greaterThan(card.bottom));
    });

    testWidgets('AC-2 - Steps go 3, or 2 then 1', (tester) async {
      Iterable<Rect> stepRects() => webSteps.map(
        (s) => tester.getRect(
          find.ancestor(
            of: find.text(s.$1, skipOffstage: false),
            matching: find.byKey(ForgeKeys.webStepCard, skipOffstage: false),
          ),
        ),
      );

      await pumpHome(tester, size: const Size(1280, 800));
      var rects = stepRects().toList();
      expect(rects.map((r) => r.top).toSet(), hasLength(1));
      expect(rects[0].width, moreOrLessEquals(rects[2].width, epsilon: 1));

      await pumpHome(tester, size: const Size(720, 800));
      rects = stepRects().toList();
      expect(rects[0].top, moreOrLessEquals(rects[1].top, epsilon: 0.5));
      expect(rects[2].top, greaterThan(rects[0].bottom));
      expect(
        rects[2].width,
        moreOrLessEquals(rects[1].right - rects[0].left, epsilon: 1),
        reason: 'la troisième s\'étire sur toute la rangée',
      );
    });

    testWidgets('AC-2 - « Choisir un fichier… » picks a file', (tester) async {
      final home = await pumpHome(tester);
      when(() => home.h.decklistPicker.pick()).thenAnswer(
        (_) async => const PickedDecklist(name: 'deck.txt', text: '1 Sol Ring'),
      );

      await tester.tap(find.byKey(ForgeKeys.webChooseFile));
      await tester.pump();

      verify(() => home.h.decklistPicker.pick()).called(1);
      expect(home.cubit.state.input.text, '1 Sol Ring');
    });

    testWidgets('AC-2 - A file dropped on the card loads it', (tester) async {
      final home = await pumpHome(tester);

      final target = tester.widget<DropTarget>(
        find.descendant(of: decklistCard(), matching: find.byType(DropTarget)),
      );
      target.onDragDone!(
        DropDoneDetails(
          files: [_TextDrop('deck.txt', '1 Sol Ring (C21) 263')],
          localPosition: Offset.zero,
          globalPosition: Offset.zero,
        ),
      );
      await tester.pump();

      final input = home.cubit.state.input;
      expect(input, isA<FileDecklist>());
      expect((input as FileDecklist).name, 'deck.txt');
      expect(input.text, '1 Sol Ring (C21) 263');
    });

    testWidgets('AC-2 - Typing the first character keeps the focus', (
      tester,
    ) async {
      await pumpHome(tester);
      final field = find.descendant(
        of: find.byKey(ForgeKeys.decklistField),
        matching: find.byType(EditableText),
      );
      await tester.tap(field);
      await tester.pump();
      final editable = tester.state<EditableTextState>(field);
      expect(editable.widget.focusNode.hasFocus, isTrue);

      await tester.enterText(field, '1');
      await tester.pump();

      expect(find.text(webHeroTitle), findsNothing, reason: 'accroche repliée');
      expect(find.text(webReadyTitle), findsOneWidget);
      expect(
        tester.state<EditableTextState>(field),
        same(editable),
        reason: 'le champ n\'est pas recréé',
      );
      expect(editable.widget.focusNode.hasFocus, isTrue);
    });
  });

  group('FT-089 AC-3 — vitrine', () {
    testWidgets(
      'AC-3 - Images come from the injected thumbnails, at fixed URLs',
      (tester) async {
        final home = await pumpHome(tester);

        final asked = home.thumbs.urls.toSet();
        final expected = {
          for (final c in [
            ...webShowcaseSheet,
            ...webShowcaseFan,
            webShowcaseFlipFront,
            webShowcaseFlipBack,
          ])
            c.image,
        };
        expect(asked, containsAll(expected));
        expect(
          home.thumbs.urls.where((u) => u.host == 'api.scryfall.com'),
          isEmpty,
        );
      },
    );

    testWidgets('AC-3 - A failing image keeps the drawn tile', (tester) async {
      await pumpHome(tester, thumbs: ThumbLog(fail: true));
      await tester.pump();
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(
        find.descendant(
          of: find.byKey(ForgeKeys.webShowcase),
          matching: find.text('Skyclave Apparition'),
        ),
        findsWidgets,
      );
    });

    testWidgets('AC-3 - The showcase is excluded from semantics', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpHome(tester);

      expect(find.bySemanticsLabel('Skyclave Apparition'), findsNothing);
      expect(
        find.bySemanticsLabel('A4 · fond perdu · repères de coupe'),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byKey(ForgeKeys.webShowcase),
          matching: find.byType(ExcludeSemantics),
        ),
        findsWidgets,
      );
      handle.dispose();
    });

    testWidgets('AC-3 - Animations run, and stop when disabled', (
      tester,
    ) async {
      await pumpHome(tester, animations: true);
      await tester.pump(const Duration(milliseconds: 450));
      expect(
        tester.widget<WebShowcase>(find.byType(WebShowcase)).animate,
        isTrue,
      );
      expect(tester.hasRunningAnimations, isTrue);
      // La boucle du retournement tourne toujours après la montée.
      await tester.pump(const Duration(seconds: 3));
      expect(tester.hasRunningAnimations, isTrue);

      await pumpHome(tester);
      await tester.pumpAndSettle();
      expect(tester.hasRunningAnimations, isFalse);
      expect(
        tester.widget<WebShowcase>(find.byType(WebShowcase)).animate,
        isFalse,
      );
      // Tolvada au recto : le verso n'est pas peint.
      expect(
        find.descendant(
          of: find.byType(WebShowcase),
          matching: find.text(webShowcaseFlipBack.name),
        ),
        findsNothing,
      );
    });
  });

  group('FT-089 AC-4 / AC-5 — decklist collée, exemple (A3, A4)', () {
    testWidgets('AC-4 - A pasted decklist folds the hero', (tester) async {
      await pumpHome(tester, text: '1 Sol Ring (C21) 263');

      expect(find.text(webReadyTitle), findsOneWidget);
      expect(find.text(webReadyLine), findsOneWidget);
      expect(find.text(webHeroTitle), findsNothing);
      expect(find.text(webHeroLine), findsNothing);
      expect(find.text('1 ligne, 1 carte reconnue'), findsOneWidget);
      expect(find.byKey(ForgeKeys.webCountLine), findsOneWidget);
      expect(find.byKey(ForgeKeys.webTryExample), findsNothing);
      expect(find.byKey(ForgeKeys.webChooseFile), findsNothing);
      expect(find.byKey(ForgeKeys.webShowcase), findsNothing);
      for (final g in webGuarantees) {
        expect(find.text(g), findsNothing);
      }
      expect(find.byKey(ForgeKeys.webYourCards), findsOneWidget);
      expect(find.byKey(ForgeKeys.webStepTrail), findsOneWidget);
      expect(find.byKey(ForgeKeys.webSteps), findsNothing);
      expect(find.byKey(ForgeKeys.webMention), findsOneWidget);
      expect(
        find.descendant(of: decklistCard(), matching: find.byType(DropTarget)),
        findsOneWidget,
        reason: 'le dépôt reste actif',
      );
    });

    testWidgets('AC-4 - Preview and forge buttons follow canForge', (
      tester,
    ) async {
      var home = await pumpHome(tester, text: '1 Sol Ring (C21) 263');
      await tester.tap(find.byKey(ForgeKeys.previewButton));
      await tester.pump();
      expect(home.cubit.state.phase, ForgePhase.preview);

      home = await pumpHome(tester, text: '1 Sol Ring (C21) 263');
      await tester.tap(find.byKey(ForgeKeys.forgeButton));
      await tester.pump();
      expect(home.h.pipeline.runs, 1);
    });

    testWidgets('AC-4 - Nothing recognised disables the way forward', (
      tester,
    ) async {
      final home = await pumpHome(tester, text: 'bonjour');

      expect(find.text(webNoCardRecognized), findsOneWidget);
      expect(find.text(webReadyLine), findsNothing);
      expect(find.text(webReadyTitle), findsOneWidget);

      for (final key in [
        ForgeKeys.previewButton,
        ForgeKeys.forgeButton,
        ForgeKeys.webSeeAll,
      ]) {
        await tester.tap(find.byKey(key), warnIfMissed: false);
        await tester.pump();
      }
      expect(home.cubit.state.phase, ForgePhase.idle);
      expect(home.h.pipeline.runs, 0);
      expect(find.text('0 carte'), findsOneWidget);
    });

    testWidgets('AC-4 - « Tout voir » opens the preview', (tester) async {
      final home = await pumpHome(tester, text: '1 Sol Ring (C21) 263');
      await tester.tap(find.byKey(ForgeKeys.webSeeAll));
      await tester.pump();
      expect(home.cubit.state.phase, ForgePhase.preview);
    });

    testWidgets('AC-4 - The mosaic waits 500 ms after typing', (tester) async {
      final home = await pumpHome(tester, text: '1 Sol Ring (C21) 263');
      await tester.pump(const Duration(seconds: 1));
      Finder tiles() => find.descendant(
        of: find.byKey(ForgeKeys.webYourCards),
        matching: find.byType(WebCardTile),
      );
      expect(tiles(), findsOneWidget);

      home.cubit.pasteText('1 Sol Ring (C21) 263\n1 Arcane Signet (C20) 237');
      await tester.pump(Duration.zero);
      await tester.pump(const Duration(milliseconds: 400));
      expect(tiles(), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 100));
      expect(tiles(), findsNWidgets(2));
      expect(WebYourCards.debounce, const Duration(milliseconds: 500));
    });

    testWidgets('AC-4 - Tiles ask for their image 120 ms apart', (
      tester,
    ) async {
      final home = await pumpHome(tester);
      home.thumbs.urls.clear();

      home.cubit.pasteText(webExampleDecklist);
      await tester.pump(Duration.zero);
      List<Uri> asked() => home.thumbs.urls
          .where((u) => u.host == 'api.scryfall.com')
          .toSet()
          .toList();
      expect(asked(), hasLength(1));

      await tester.pump(const Duration(milliseconds: 360));
      expect(asked(), hasLength(4));

      await tester.pump(const Duration(milliseconds: 480));
      expect(asked(), hasLength(8));
      expect(WebYourCards.stagger, const Duration(milliseconds: 120));
    });

    testWidgets('AC-4 - A tile still loading shows the shimmer background', (
      tester,
    ) async {
      await pumpHome(
        tester,
        text: '1 Sol Ring (C21) 263',
        thumbs: ThumbLog(pending: true),
      );
      await tester.pump(const Duration(seconds: 1));
      final tile = find.descendant(
        of: find.byKey(ForgeKeys.webYourCards),
        matching: find.byType(WebCardTile),
      );
      expect(tile, findsOneWidget);
      // Fond `hl` (animations coupées : sans reflet), pas le fond dessiné.
      expect(
        find.descendant(of: tile, matching: find.text('Sol Ring')),
        findsNothing,
      );
    });

    testWidgets('AC-4 - A name-only line asks for no image', (tester) async {
      final home = await pumpHome(tester, text: '1 Lightning Bolt');
      await tester.pump(const Duration(seconds: 1));

      expect(
        find.descendant(
          of: find.byKey(ForgeKeys.webYourCards),
          matching: find.text('Lightning Bolt'),
        ),
        findsOneWidget,
      );
      expect(
        home.thumbs.urls.where((u) => u.host == 'api.scryfall.com'),
        isEmpty,
      );
    });

    testWidgets('AC-4 - Quantity badge', (tester) async {
      await pumpHome(tester, text: '4 Lightning Bolt (2ED) 162');
      await tester.pump(const Duration(seconds: 1));
      expect(
        find.descendant(
          of: find.byKey(ForgeKeys.webYourCards),
          matching: find.text('×4'),
        ),
        findsOneWidget,
      );
      expect(find.text('4 cartes · 1 page A4'), findsOneWidget);
    });

    testWidgets('AC-4 - No shimmer when animations are disabled', (
      tester,
    ) async {
      await pumpHome(tester, text: webExampleDecklist);
      await tester.pumpAndSettle();
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('AC-4 - The mosaic timers are cancelled on dispose', (
      tester,
    ) async {
      final home = await pumpHome(tester, text: '1 Sol Ring (C21) 263');
      home.cubit.pasteText('1 Sol Ring (C21) 263\n1 Plains (OTJ) 272');
      await tester.pump(Duration.zero);
      await tester.pump(const Duration(milliseconds: 100));

      // Le délai de 500 ms et la cadence de 120 ms sont en cours. On démonte
      // sans avancer le temps : une minuterie non annulée au `dispose` ferait
      // échouer le test (« A Timer is still pending »).
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('AC-4 - A file-loaded decklist is a ready decklist', (
      tester,
    ) async {
      await pumpHome(
        tester,
        state: (s) => s.copyWith(
          input: const FileDecklist(
            name: 'deck.txt',
            text: '1 Sol Ring (C21) 263',
          ),
        ),
      );

      expect(find.text(webReadyTitle), findsOneWidget);
      expect(find.text('1 ligne, 1 carte reconnue'), findsOneWidget);
      expect(find.byKey(ForgeKeys.webYourCards), findsOneWidget);
    });

    testWidgets('AC-5 - « Essayer avec un exemple » loads the example', (
      tester,
    ) async {
      final home = await pumpHome(tester);

      await tester.tap(find.byKey(ForgeKeys.webTryExample));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(home.cubit.state.input.text, webExampleDecklist);
      expect(find.byKey(ForgeKeys.webExampleStrip), findsOneWidget);
      expect(find.text(webExampleLoaded), findsOneWidget);
      expect(find.text('8 lignes, 25 cartes reconnues'), findsOneWidget);
      expect(find.text(webExampleReadyLine), findsOneWidget);
      expect(find.text(webReadyLine), findsNothing);
      expect(find.text('25 cartes · 3 pages A4'), findsOneWidget);
      final tiles = find.descendant(
        of: find.byKey(ForgeKeys.webYourCards),
        matching: find.byType(WebCardTile),
      );
      expect(tiles, findsNWidgets(8));
      expect(find.text('×11'), findsOneWidget);
      expect(find.text('×8'), findsOneWidget);
    });

    testWidgets('AC-5 - Editing the example hides the strip', (tester) async {
      final home = await pumpHome(tester, text: webExampleDecklist);
      expect(find.byKey(ForgeKeys.webExampleStrip), findsOneWidget);

      home.cubit.pasteText('$webExampleDecklist\n1');
      await tester.pump(Duration.zero);

      expect(find.byKey(ForgeKeys.webExampleStrip), findsNothing);
      expect(find.text(webReadyLine), findsOneWidget);
    });

    testWidgets('AC-5 - « Effacer » brings back the first visit', (
      tester,
    ) async {
      final home = await pumpHome(tester, text: webExampleDecklist);

      await tester.tap(find.byKey(ForgeKeys.webClearExample));
      await tester.pump();

      expect(home.cubit.state.input, isA<NoDecklist>());
      expect(find.text(webHeroTitle), findsOneWidget);
      expect(find.byKey(ForgeKeys.webShowcase), findsOneWidget);
    });
  });

  group('FT-089 AC-9 — erreur bloquante sur le web', () {
    testWidgets('AC-9 - The error screen without the upscale row', (
      tester,
    ) async {
      final home = await pumpHome(
        tester,
        text: 'bonjour',
        state: (s) => s.copyWith(
          phase: ForgePhase.failed,
          failure: const NoCardRecognized(lineCount: 1),
        ),
      );

      expect(find.byType(ErrorCard), findsOneWidget);
      expect(find.byType(SettingsRow), findsNothing);
      expect(find.byType(EngineIndicator), findsNothing);
      expect(find.byType(WebAppBar), findsOneWidget);

      await tester.tap(find.byKey(ForgeKeys.webSettings));
      await tester.pump();
      expect(home.cubit.state.settingsOpen, isTrue);
    });
  });

  test('FT-089 — the thumbnail type is the page one', () {
    final ThumbnailImage t = ThumbLog().call;
    expect(t(Uri.parse('https://x/y.jpg')), isA<MemoryImage>());
  });

  // FT-091 AC-5 : la carte decklist remplie est à l'encre (bordure fg1 de
  // 2 px, sans anneau) ; le bandeau d'exemple passe de prbg / prt à sf2 / fg1.
  group('FT-091 AC-5 — carte decklist remplie', () {
    testWidgets('AC-5 - The filled decklist card is framed in ink', (
      tester,
    ) async {
      await pumpHome(tester, text: webExampleDecklist);
      final c = ForgeColors.light;
      final card = tester
          .widgetList<DecoratedBox>(
            find.descendant(
              of: find.byKey(ForgeKeys.webDropTarget),
              matching: find.byType(DecoratedBox),
            ),
          )
          .map((d) => d.decoration)
          .whereType<BoxDecoration>()
          .first;
      final border = card.border! as Border;
      expect(border.isUniform, isTrue);
      expect(border.top.color, c.fg1);
      expect(border.top.width, 2);
      expect(card.boxShadow ?? const <BoxShadow>[], isEmpty);
      expect(card.borderRadius ?? BorderRadius.zero, BorderRadius.zero);

      final strip = find.byKey(ForgeKeys.webExampleStrip);
      final stripBox =
          tester.widget<Container>(strip).decoration! as BoxDecoration;
      expect(stripBox.color, c.sf2);
      final accent = {c.pr, c.prt, c.prbg};
      for (final icon in tester.widgetList<Icon>(
        find.descendant(of: strip, matching: find.byType(Icon)),
      )) {
        expect(accent, isNot(contains(icon.color)));
      }
      for (final t in tester.widgetList<RichText>(
        find.descendant(of: strip, matching: find.byType(RichText)),
      )) {
        expect(accent, isNot(contains(t.text.style?.color)));
      }
    });
  });
}
