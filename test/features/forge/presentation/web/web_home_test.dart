import 'dart:convert';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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
import 'package:proxyforge/features/forge/presentation/web/web_formats.dart';
import 'package:proxyforge/features/forge/presentation/widgets/card_tile.dart';
import 'package:proxyforge/features/forge/presentation/widgets/error_card.dart';
import 'package:proxyforge/features/forge/presentation/widgets/forge_buttons.dart';

import '../../../../support/forge_fakes.dart';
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
    identity: 'O-$key',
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

  group('FT-094 AC-1 — barre web sans « Comment ça marche »', () {
    for (final size in const [Size(1280, 800), Size(720, 800)]) {
      testWidgets('AC-1 - The empty web home bar has no « Comment ça marche » '
          '(${size.width.toInt()})', (tester) async {
        await pumpHome(tester, size: size);
        final bar = find.byType(WebAppBar);
        expect(bar, findsOneWidget);
        expect(
          find.descendant(of: bar, matching: find.text('Comment ça marche')),
          findsNothing,
        );
        expect(
          find.descendant(of: bar, matching: find.byType(TextButton)),
          findsNothing,
        );
        expect(
          find.descendant(of: bar, matching: find.text('Réglages')),
          findsOneWidget,
        );
      });
    }
  });

  group('FT-089 AC-1 — barre de l\'app web', () {
    testWidgets('AC-1 - The web page shows the web bar, not the brand bar', (
      tester,
    ) async {
      await pumpHome(tester);

      expect(find.byType(WebAppBar), findsOneWidget);
      expect(find.byKey(ForgeKeys.webAppBar), findsOneWidget);
      expect(tester.getSize(find.byType(WebAppBar)).height, WebAppBar.height);
      expect(find.text('proxyforge'), findsOneWidget);
    });

    // FT-107 : le desktop prend aussi la barre du web.
    testWidgets('AC-1 - The native desktop has the web bar too (FT-107)', (
      tester,
    ) async {
      await pumpHome(tester, isWeb: false, size: const Size(960, 718));

      expect(find.byType(WebAppBar), findsOneWidget);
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

      // FT-105 : titre en deux couleurs, planche, ligne d'étapes.
      expect(find.byKey(ForgeKeys.webTitle), findsOneWidget);
      expect(find.text(webHeroLine), findsOneWidget);
      expect(decklistCard(), findsOneWidget);
      expect(find.byKey(ForgeKeys.decklistField), findsOneWidget);
      expect(find.byKey(ForgeKeys.webChooseFile), findsOneWidget);
      expect(find.text(webChooseFileLabel), findsOneWidget);
      expect(find.byKey(ForgeKeys.webTryExample), findsOneWidget);
      expect(find.byKey(ForgeKeys.webSheet), findsOneWidget);
      expect(find.byKey(ForgeKeys.webSteps), findsOneWidget);
      expect(find.byKey(ForgeKeys.webMention), findsOneWidget);
      expect(find.text(webMentionLong), findsOneWidget);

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

      await pumpHome(tester, size: const Size(720, 800));
      expect(insideViewport(tester, tester.getRect(decklistCard())), isTrue);
    });

    // FT-130 (décision de Matéo du 2026-12-20) : la mention française ne
    // tient plus sous le pli à 1280 × 800 (elle n'y tenait déjà pas en
    // entier : sa boîte était plafonnée et « affilié. » coupé, sans
    // défilement possible). La page défile jusqu'à la fin de la mention.
    testWidgets('AC-2 - The whole mention is reachable by scrolling', (
      tester,
    ) async {
      for (final size in const [Size(1280, 800), Size(1440, 900)]) {
        await pumpHome(tester, size: size);
        final text = find.descendant(
          of: find.byKey(ForgeKeys.webMention),
          matching: find.byType(RichText),
        );
        final paragraph = tester.renderObject<RenderParagraph>(text);
        expect(
          paragraph.size.height,
          paragraph.getMaxIntrinsicHeight(paragraph.size.width),
          reason: '$size : aucune ligne de la mention coupée',
        );
        await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
        await tester.pump();
        expect(
          insideViewport(tester, rectOf(tester, ForgeKeys.webMention)),
          isTrue,
          reason: '$size : la mention entière se lit en bas de page',
        );
      }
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

    testWidgets('AC-2 - « Choisir un fichier… » picks a file', (tester) async {
      final home = await pumpHome(tester);
      // FT-121 : l'accueil accepte aussi un deck complet.
      when(() => home.h.decklistPicker.pick(archives: true)).thenAnswer(
        (_) async => const PickedDecklist(name: 'deck.txt', text: '1 Sol Ring'),
      );

      await tester.tap(find.byKey(ForgeKeys.webChooseFile));
      await tester.pump();

      verify(() => home.h.decklistPicker.pick(archives: true)).called(1);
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

      // FT-105 : la ligne d'étapes part, la ligne d'état arrive.
      expect(find.byKey(ForgeKeys.webSteps), findsNothing);
      expect(find.byKey(ForgeKeys.webCountLine), findsOneWidget);
      expect(
        tester.state<EditableTextState>(field),
        same(editable),
        reason: 'le champ n\'est pas recréé',
      );
      expect(editable.widget.focusNode.hasFocus, isTrue);
    });
  });

  group('FT-089 AC-4 / AC-5 — decklist collée, exemple (A3, A4)', () {
    testWidgets('AC-4 - A pasted decklist keeps the hero, count line', (
      tester,
    ) async {
      await pumpHome(tester, text: '1 Sol Ring (C21) 263');

      // FT-105 : le titre reste ; plus de « Votre decklist ».
      expect(find.byKey(ForgeKeys.webTitle), findsOneWidget);
      expect(find.text('1 ligne, 1 carte reconnue'), findsOneWidget);
      expect(find.byKey(ForgeKeys.webCountLine), findsOneWidget);
      expect(find.byKey(ForgeKeys.webTryExample), findsOneWidget);
      expect(find.byKey(ForgeKeys.webChooseFile), findsOneWidget);
      expect(find.byKey(ForgeKeys.webSheet), findsOneWidget);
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

      for (final key in [ForgeKeys.previewButton, ForgeKeys.forgeButton]) {
        await tester.tap(find.byKey(key), warnIfMissed: false);
        await tester.pump();
      }
      expect(home.cubit.state.phase, ForgePhase.idle);
      expect(home.h.pipeline.runs, 0);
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

      expect(find.text('1 ligne, 1 carte reconnue'), findsOneWidget);
      expect(find.byKey(ForgeKeys.webSheet), findsOneWidget);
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
      // FT-105 : la ligne de l'exemple remplace le compte.
      expect(find.byKey(ForgeKeys.webCountLine), findsNothing);
      expect(find.byKey(ForgeKeys.webSheet), findsOneWidget);
    });

    testWidgets('AC-5 - Editing the example hides the strip', (tester) async {
      final home = await pumpHome(tester, text: webExampleDecklist);
      expect(find.byKey(ForgeKeys.webExampleStrip), findsOneWidget);

      home.cubit.pasteText('$webExampleDecklist\n1');
      await tester.pump(Duration.zero);

      expect(find.byKey(ForgeKeys.webExampleStrip), findsNothing);
      expect(find.byKey(ForgeKeys.webCountLine), findsOneWidget);
    });

    testWidgets('AC-5 - « Effacer » brings back the first visit', (
      tester,
    ) async {
      final home = await pumpHome(tester, text: webExampleDecklist);

      await tester.tap(find.byKey(ForgeKeys.webClearExample));
      await tester.pump();

      expect(home.cubit.state.input, isA<NoDecklist>());
      expect(find.byKey(ForgeKeys.webSteps), findsOneWidget);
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

  // FT-091 AC-5, FT-105 : la carte decklist est à l'encre dans tous les
  // états (filet fg1 de 1 px, sans anneau) ; la ligne de l'exemple n'a pas
  // d'orange.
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
      expect(border.top.width, 1);
      expect(card.boxShadow ?? const <BoxShadow>[], isEmpty);
      expect(card.borderRadius ?? BorderRadius.zero, BorderRadius.zero);

      final strip = find.byKey(ForgeKeys.webExampleStrip);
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
