import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/crop_frame.dart';
import 'package:proxyforge/features/forge/domain/design_library.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/design.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/related_part.dart';
import 'package:proxyforge/features/forge/domain/token_pairer.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/formats.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_colors.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/back_picker_panel.dart';
import 'package:proxyforge/features/forge/presentation/widgets/design_dialogs.dart';
import 'package:proxyforge/features/forge/presentation/widgets/design_tiles.dart';
import 'package:proxyforge/features/forge/presentation/widgets/forge_chip.dart';

import '../../../support/forge_fakes.dart';
import '../../../support/web_home_support.dart';

/// FT-099 : designs perso (maquette page 3, M1 à M5) et jetons (page 4, J1
/// à J5) de l'Aperçu desktop.
class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {
  // FT-105, FT-107 : la planche de l'accueil demande ses premières
  // impressions ; le cubit simulé n'en trouve aucune.
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => const {};
}

final _thumb = Uri.parse('https://c/normal/x.jpg');

PreviewCard _card(String key, String name, {int qty = 1, String? missing}) {
  final parts = key.split('-');
  return PreviewCard(
    key: CardKey(key),
    originalKey: CardKey(key),
    name: name,
    set: parts[0],
    number: parts.sublist(1).join('-'),
    qty: qty,
    dfc: false,
    thumbnailUrl: _thumb,
    identity: 'O-bolt',
    missingDesign: missing,
  );
}

Design _design(String id, String name, int w, int h) => Design(
  id: id,
  name: name,
  identity: 'O-bolt',
  cardName: 'Lightning Bolt',
  createdAt: DateTime(2026, 12, 9),
  frontPath: '/designs/$id.png',
  size: ImageSize(w, h),
);

final _alter = _design('d1', 'Bolt alter', 1200, 900);
final _foil = _design('d2', 'Bolt foil-look', 1500, 2100);
final _library = DesignLibrary([_alter, _foil]);

PreviewToken _token(String key, String name, {int qty = 1, bool on = true}) {
  final parts = key.split('-');
  return PreviewToken(
    card: PreviewCard(
      key: CardKey(key),
      originalKey: CardKey(key),
      name: name,
      set: parts[0],
      number: parts[1],
      qty: qty,
      dfc: false,
      thumbnailUrl: _thumb,
      identity: 'O-$key',
    ),
    kind: CardKind.token,
    enabled: on,
  );
}

const _treasure = CardKey('tafr-15');
const _soldier = CardKey('tmkc-3');
final _tokens = [_token('tafr-15', 'Treasure'), _token('tmkc-3', 'Soldier')];

ForgeState _state(
  PreviewState Function(PreviewState) edit, {
  List<PreviewCard>? cards,
  CardLanguage preferred = CardLanguage.en,
}) =>
    const ForgeState(
      settings: ForgeSettings(outputDir: '/out', model: 'upscayl-standard-4x'),
      engine: readyEngine,
      cache: sampleCache,
    ).copyWith(
      phase: ForgePhase.preview,
      input: const FileDecklist(name: 'deck-test.txt', text: '1 Sol Ring'),
      preview: edit(
        PreviewState(
          summary: const RunSummary(lineCount: 20, cardCount: 22),
          cards:
              cards ??
              [
                _card('2ed-162', 'Lightning Bolt', qty: 4),
                _card('cmr-319', 'Jeweled Lotus'),
              ],
          preferredLanguage: preferred,
        ),
      ),
    );

Future<_MockCubit> _pump(
  WidgetTester tester,
  ForgeState state, {
  bool isWeb = false,
}) async {
  tester.view.physicalSize = const Size(960, 680);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = _MockCubit();
  whenListen(cubit, const Stream<ForgeState>.empty(), initialState: state);
  when(() => cubit.openCard(any())).thenAnswer((_) async {});
  when(() => cubit.openFirstCopy(any())).thenAnswer((_) async {});
  when(() => cubit.pickDesignImage(fromFiles: any(named: 'fromFiles')))
      .thenAnswer((_) async {});
  await tester.pumpWidget(
    MaterialApp(
      theme: forgeTheme(Brightness.dark)
          .copyWith(platform: TargetPlatform.macOS),
      home: BlocProvider<ForgeCubit>.value(
        value: cubit,
        child: ForgePage(thumbnailImage: ThumbLog().call, isWeb: isWeb),
      ),
    ),
  );
  await tester.pump();
  return cubit;
}

ForgeColors _colors(WidgetTester tester) =>
    ForgeColors.of(tester.element(find.byType(ForgePage)));

Finder _in(Finder of, Finder matching) =>
    find.descendant(of: of, matching: matching);

/// Le défilement commun de l'Aperçu (cartes puis jetons).
Finder _bodyScroll() => find
    .ancestor(
      of: find.byKey(ForgeKeys.tokenSection),
      matching: find.byType(Scrollable),
    )
    .first;

/// Texte brut d'un [RichText] trouvé sous [of].
Iterable<String> _rich(WidgetTester tester, Finder of) => tester
    .widgetList<RichText>(_in(of, find.byType(RichText)))
    .map((r) => r.text.toPlainText());

void main() {
  setUpAll(() {
    registerFallbackValue(const CardKey('x'));
    registerFallbackValue(CropFrame.initial(const ImageSize(10, 10)));
    registerFallbackValue(
      const TokenPairing(front: CardKey('x'), back: null, qty: 1),
    );
  });

  group('FT-099 — copy', () {
    test('band, grid, missing bar', () {
      expect(designsPrintingsMeta(2, 4), '2 designs · 4 impressions');
      expect(designsPrintingsMeta(1, 1), '1 design · 1 impression');
      expect(designsPrintingsMeta(0, 6), '6 impressions');
      expect(
        missingDesignBarText('Bolt alter'),
        "« Bolt alter » n'est plus dans Mes designs.",
      );
      expect(missingDesignImportLabel, "Importer l'image…");
      expect(keepPrintingLabel('2ED 162'), 'Garder 2ED 162');
      expect(missingDesignsCount(1), '1 image manquante');
      expect(missingDesignsCount(2), '2 images manquantes');
    });

    test('crop and Mes designs', () {
      expect(
        cropFileLine('bolt-alter.png', 1200, 900),
        'bolt-alter.png · 1200 × 900 · paysage',
      );
      expect(cropFileLine('a.png', 900, 1200), 'a.png · 900 × 1200 · portrait');
      expect(cropFileLine('a.png', 900, 900), 'a.png · 900 × 900 · carré');
      expect(
        cropDragHint,
        "Faites glisser l'image dans le cadre. Trait plein : la coupe. "
        'Pointillé : la marge de sécurité.',
      );
      expect(designRowCaption(_alter), 'Lightning Bolt · 1200 × 900');
      expect(
        designsFooterNote,
        'Les images importées restent ici pour tous vos decks.',
      );
      expect(designsCloseLabel, 'Fermer');
    });

    test('tokens and back picker', () {
      expect(tokenDetectedMeta(2, 2), '2 détectés · 2 à imprimer');
      expect(tokenDetectedMeta(1, 0), '1 détecté · 0 à imprimer');
      expect(
        tokenHintText,
        'Ajoutez vos propres jetons dans la decklist sous une ligne '
        '// Jetons, par exemple 2 Treasure (TAFR) 15. Les jetons restent '
        'en anglais.',
      );
      expect(tokenPairText('Treasure', 'Soldier'), 'Treasure / Soldier');
      expect(tokenPairCodes('TAFR 15', 'TMKC 3'), 'TAFR 15\nTMKC 3');
      expect(backPickerNoneLabel, 'Aucun');
      expect(backPickerNoneCaption, 'simple face');
    });
  });

  group('FT-099 AC-1 — bande du panneau (M1)', () {
    ForgeState open({PreviewCard? card}) => _state(
      (p) => p.copyWith(
        designs: _library,
        open: card?.key ?? const CardKey('2ed-162'),
        printings: PrintingsLoad.ready,
        catalogs: {'O-bolt': const []},
      ),
      cards: card == null ? null : [card],
    );

    testWidgets('Import tile: dashed, text inside, hint below', (tester) async {
      await _pump(tester, open());
      final tile = find.byKey(ForgeKeys.importDesign);
      expect(tile, findsOneWidget);
      // FT-124 : fenêtre de test 800 × 600 (< 720 de haut) : vignettes
      // réduites à 100 × 140.
      expect(tester.getSize(tile), const Size(100, 140));
      final hint = find.text(importDesignHint);
      expect(hint, findsOneWidget);
      expect(_in(tile, hint), findsNothing);
      expect(
        tester.getTopLeft(hint).dy,
        greaterThan(tester.getBottomLeft(tile).dy),
      );
      expect(_in(tile, find.text(importDesignLabel)), findsOneWidget);
    });

    testWidgets('Design tile: bare image, mono name, size, Perso chip', (
      tester,
    ) async {
      await _pump(tester, open());
      final tile = find.byKey(ForgeKeys.designTile('d1'));
      expect(_in(tile, find.byType(PersoLabel)), findsNothing);
      expect(_in(tile, find.text('1200 × 900')), findsOneWidget);
      final chip = _in(tile, find.byType(ForgeChip));
      expect(chip, findsOneWidget);
      expect(tester.widget<ForgeChip>(chip).label, persoLabel);
      expect(tester.widget<ForgeChip>(chip).tone, ForgeChipTone.inv);
      expect(
        tester.getSize(find.byKey(ForgeKeys.designImage('d1'))),
        // FT-124 : 800 × 600, vignettes réduites.
        const Size(100, 140),
      );
      // FT-124 : impressions chargées, l'en-tête n'a plus la méta ; le nombre
      // de designs est celui de la catégorie « Designs perso ».
      expect(
        find.descendant(
          of: find.byKey(ForgeKeys.categoryToggle(ArtCategory.designs)),
          matching: find.text('2'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('A chosen design shows Sélectionnée instead of its size', (
      tester,
    ) async {
      await _pump(
        tester,
        open(
          card: _card('2ed-162', 'Lightning Bolt', qty: 4).withDesign(_alter),
        ),
      );
      final tile = find.byKey(ForgeKeys.designTile('d1'));
      expect(_in(tile, find.text(zoomSelectedLabel)), findsOneWidget);
      expect(_in(tile, find.text('1200 × 900')), findsNothing);
    });
  });

  group('FT-099 AC-2 / AC-3 — grille et image manquante (M4, M5)', () {
    testWidgets('A perso card: Perso chip and design name, no code', (
      tester,
    ) async {
      await _pump(
        tester,
        _state(
          (p) => p.copyWith(designs: _library),
          cards: [
            // FT-122 : tuile simple ; l'éventail : copies_view_test.
            _card('2ed-162', 'Lightning Bolt').withDesign(_alter),
          ],
        ),
      );
      final chip = find.byWidgetPredicate(
        (w) => w is ForgeChip && w.label == persoLabel,
      );
      expect(chip, findsOneWidget);
      expect(tester.widget<ForgeChip>(chip).tone, ForgeChipTone.inv);
      expect(find.text('Bolt alter'), findsOneWidget);
      expect(find.text('2ED 162'), findsNothing);
    });

    testWidgets('A missing image: warn chip, bar, footer count', (
      tester,
    ) async {
      final cubit = await _pump(
        tester,
        _state(
          (p) => p,
          cards: [
            // FT-122 : tuile simple ; l'éventail : copies_view_test.
            _card('2ed-162', 'Lightning Bolt', missing: 'Bolt alter'),
          ],
        ),
      );
      final chip = find.byWidgetPredicate(
        (w) => w is ForgeChip && w.label == missingDesignTitle,
      );
      expect(chip, findsOneWidget);
      expect(tester.widget<ForgeChip>(chip).tone, ForgeChipTone.warn);
      expect(find.text(missingDesignHint), findsNothing);
      expect(find.textContaining('Forger utilisera'), findsNothing);
      expect(find.textContaining(missingDesignsCount(1)), findsOneWidget);

      final bar = find.byKey(ForgeKeys.missingDesignBar);
      expect(bar, findsOneWidget);
      expect(
        _in(bar, find.text(missingDesignBarText('Bolt alter'))),
        findsOneWidget,
      );
      expect(_in(bar, find.text(keepPrintingLabel('2ED 162'))), findsOneWidget);
      // Au-dessus du pied.
      expect(
        tester.getBottomLeft(bar).dy,
        lessThanOrEqualTo(
          tester.getTopLeft(find.byKey(ForgeKeys.forgeButton)).dy,
        ),
      );

      await tester.tap(find.byKey(ForgeKeys.missingDesignKeep));
      verify(() => cubit.keepPrinting(const CardKey('2ed-162'))).called(1);

      await tester.tap(find.byKey(ForgeKeys.missingDesignImport));
      await tester.pump();
      // FT-122 : desktop, le premier exemplaire qui porte l'image.
      verify(() => cubit.openFirstCopy(const CardKey('2ed-162'))).called(1);
      verify(() => cubit.pickDesignImage()).called(1);
    });

    // FT-106 : l'Aperçu web est celui du desktop, barre comprise.
    testWidgets('Web shows the missing design bar too (FT-106)', (
      tester,
    ) async {
      await _pump(
        tester,
        _state(
          (p) => p,
          cards: [
            _card('2ed-162', 'Lightning Bolt', qty: 4, missing: 'Bolt alter'),
          ],
        ),
        isWeb: true,
      );
      expect(find.byKey(ForgeKeys.missingDesignBar), findsOneWidget);
    });
  });

  group('FT-099 AC-4 — cadrage (M2)', () {
    ForgeState crop({double zoom = 1}) => _state(
      (p) => p.copyWith(
        designs: _library,
        crop: CropSession(
          sourcePath: '/u/bolt-alter.png',
          frame: CropFrame.initial(const ImageSize(1200, 900)).zoomed(zoom),
          cardName: 'Lightning Bolt',
          code: '2ED 162',
          suggestedName: 'Bolt alter',
          applyTo: 4,
        ),
      ),
    );

    testWidgets('700 × 500, two columns, new copy only', (tester) async {
      await _pump(tester, crop());
      final dialog = find.byType(CropDialog);
      expect(tester.getSize(dialog), const Size(700, 500));
      expect(
        _in(dialog, find.text(cropFileLine('bolt-alter.png', 1200, 900))),
        findsOneWidget,
      );
      expect(_in(dialog, find.text(cropDragHint)), findsOneWidget);
      for (final gone in [
        cropForLabel,
        cropFitLabel,
        cropCutLegend,
        cropSafeLegend,
        cropDesktopHint,
      ]) {
        expect(_in(dialog, find.text(gone)), findsNothing, reason: gone);
      }
      final confirm = find.byKey(ForgeKeys.cropConfirm);
      expect(_in(confirm, find.text(cropConfirmLabel(4))), findsOneWidget);
      expect(_in(confirm, find.byType(Icon)), findsNothing);
    });

    testWidgets('The zoom slider zooms in, back to the left is 100 %', (
      tester,
    ) async {
      final cubit = await _pump(tester, crop());
      final slider = find.byKey(ForgeKeys.cropZoomSlider);
      expect(slider, findsOneWidget);
      await tester.drag(slider, const Offset(120, 0));
      await tester.pump();
      final zoomed =
          verify(() => cubit.updateCrop(captureAny(), back: any(named: 'back')))
                  .captured
                  .last
              as CropFrame;
      expect(zoomed.zoom, greaterThan(1));
      // L'état du mock ne bouge pas : repartir d'un cadre zoomé.
      final again = await _pump(tester, crop(zoom: 3));
      await tester.tapAt(
        tester.getRect(slider).centerLeft + const Offset(1, 0),
      );
      await tester.pump();
      final reset =
          verify(() => again.updateCrop(captureAny(), back: any(named: 'back')))
                  .captured
                  .last
              as CropFrame;
      expect(reset.zoom, 1);
    });
  });

  group('FT-099 AC-5 — Mes designs (M3)', () {
    testWidgets('Flat list, row caption, usage, three actions, footer', (
      tester,
    ) async {
      await _pump(
        tester,
        _state(
          (p) => p.copyWith(designs: _library),
          cards: [
            _card('2ed-162', 'Lightning Bolt', qty: 4).withDesign(_alter),
          ],
        ),
      );
      await tester.tap(find.byKey(ForgeKeys.designsButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      final dialog = find.byType(DesignsDialog);
      expect(tester.getSize(dialog), const Size(700, 500));
      expect(_in(dialog, find.text(designsCardsGroup)), findsOneWidget);
      expect(_in(dialog, find.text(designRowCaption(_alter))), findsOneWidget);
      expect(_in(dialog, find.text(designUsageLabel(4))), findsOneWidget);
      expect(_in(dialog, find.text(designUsageLabel(0))), findsOneWidget);
      for (final id in ['d1', 'd2']) {
        expect(find.byKey(ForgeKeys.designRename(id)), findsOneWidget);
        expect(find.byKey(ForgeKeys.designReplace(id)), findsOneWidget);
        expect(find.byKey(ForgeKeys.designDelete(id)), findsOneWidget);
      }
      expect(find.byKey(ForgeKeys.designMenu('d1')), findsNothing);
      expect(_in(dialog, find.text(designsFooterNote)), findsOneWidget);
      // Plus de titre de carte au-dessus des lignes.
      expect(_in(dialog, find.text('Lightning Bolt')), findsNothing);

      await tester.tap(find.byKey(ForgeKeys.designsClose));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(DesignsDialog), findsNothing);
    });
  });

  group('FT-099 AC-6 / AC-7 — jetons (J1 à J4)', () {
    Finder section() => find.byKey(ForgeKeys.tokenSection);
    String tile(CardKey front, [CardKey? back]) =>
        ForgeKeys.tokenTile(front, back);

    testWidgets('J1: meta, links without dot, hint, no « en anglais »', (
      tester,
    ) async {
      await _pump(
        tester,
        _state(
          (p) => p.copyWith(tokens: _tokens, tokenDuplex: false),
          preferred: CardLanguage.fr,
        ),
      );
      await tester.scrollUntilVisible(
        find.byKey(ForgeKeys.tokenHint),
        200,
        scrollable: _bodyScroll(),
      );
      expect(
        _in(section(), find.text(tokenDetectedMeta(2, 2))),
        findsOneWidget,
      );
      expect(_in(section(), find.text('·')), findsNothing);
      expect(find.text(tokensInEnglish), findsNothing);
      expect(_rich(tester, find.byKey(ForgeKeys.tokenHint)), [tokenHintText]);
      // Case encre posée sur l'image.
      final c = _colors(tester);
      final check = find.byKey(ForgeKeys.tokenCheckbox(tile(_treasure)));
      expect(
        tester
            .widgetList<Container>(_in(check, find.byType(Container)))
            .any((w) => (w.decoration as BoxDecoration?)?.color == c.ink),
        isTrue,
      );
    });

    testWidgets('J2: ×3 badge, stepper under the image, unchecked inert', (
      tester,
    ) async {
      final cubit = await _pump(
        tester,
        _state(
          (p) => p.copyWith(
            tokens: [
              _token('tafr-15', 'Treasure', qty: 3),
              _token('tmkc-3', 'Soldier', on: false),
            ],
            tokenDuplex: false,
          ),
        ),
      );
      await tester.scrollUntilVisible(
        find.byKey(ForgeKeys.tokenHint),
        200,
        scrollable: _bodyScroll(),
      );
      expect(
        _in(section(), find.text(tokenDetectedMeta(2, 1))),
        findsOneWidget,
      );
      // FT-125 (pivot annoncé) : Treasure ×3 est un éventail ; son badge
      // ×3, puis une case et un compteur pour tous ses exemplaires.
      const id = 'O-tafr-15';
      final fan = ForgeKeys.tokenFanTile(id);
      final badge = find.byKey(ForgeKeys.cardQty(_treasure));
      expect(_in(badge, find.text('×3')), findsOneWidget);
      final image = find.byKey(ForgeKeys.copyFan(id));
      final stepper = find.byKey(ForgeKeys.tokenStepper(fan));
      expect(
        tester.getTopLeft(stepper).dy,
        greaterThan(tester.getBottomLeft(image).dy),
      );
      await tester.tap(find.byKey(ForgeKeys.tokenPlus(fan)));
      verify(() => cubit.stepTokenGroup(id, 1)).called(1);

      final off = tile(_soldier);
      expect(find.byKey(ForgeKeys.tokenStepper(off)), findsOneWidget);
      expect(find.byKey(ForgeKeys.tokenQty(off)), findsNothing);
      await tester.tap(find.byKey(ForgeKeys.tokenPlus(off)));
      verifyNever(() => cubit.setPairQty(any(), any()));
    });

    testWidgets('J3: detecting, no controls, no hint', (tester) async {
      await _pump(tester, _state((p) => p.copyWith(tokensLoading: true)));
      await tester.scrollUntilVisible(
        section(),
        200,
        scrollable: _bodyScroll(),
      );
      expect(_in(section(), find.text(tokenDetecting)), findsOneWidget);
      expect(find.byKey(ForgeKeys.tokenCheckAll), findsNothing);
      expect(find.byKey(ForgeKeys.tokenHint), findsNothing);
    });

    testWidgets('J4: pair names and codes « A / B », Changer le dos', (
      tester,
    ) async {
      await _pump(
        tester,
        _state(
          (p) => p.copyWith(tokens: _tokens, tokenPins: {_treasure: _soldier}),
        ),
      );
      await tester.scrollUntilVisible(
        find.byKey(ForgeKeys.tokenHint),
        200,
        scrollable: _bodyScroll(),
      );
      expect(find.text(tokenPairText('Treasure', 'Soldier')), findsOneWidget);
      expect(find.text(tokenPairCodes('TAFR 15', 'TMKC 3')), findsOneWidget);
      expect(find.text(changeBackLabel), findsOneWidget);
    });
  });

  group('FT-099 AC-8 — Au dos de (J5)', () {
    testWidgets('344, no card count, Aucun + simple face, Sélectionnée', (
      tester,
    ) async {
      await _pump(
        tester,
        _state(
          (p) => p.copyWith(
            tokens: _tokens,
            tokenPins: {_treasure: _soldier},
            backPicker: _treasure,
          ),
        ),
      );
      final panel = find.byType(BackPickerPanel);
      expect(tester.getSize(panel).height, 344);
      expect(_in(panel, find.text(backPickerNoneLabel)), findsOneWidget);
      expect(_in(panel, find.text(backPickerNoneCaption)), findsOneWidget);
      expect(_in(panel, find.text(noBackLabel)), findsNothing);
      expect(_in(panel, find.text(zoomSelectedLabel)), findsOneWidget);
      expect(
        _in(panel, find.textContaining('1 carte', findRichText: true)),
        findsNothing,
      );
      final none = find.byKey(ForgeKeys.backPickerNone);
      expect(
        tester.getSize(_in(none, find.byKey(ForgeKeys.backNoneFrame))),
        const Size(136, 190),
      );
    });
  });
}
