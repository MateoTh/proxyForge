import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/print_languages.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/formats.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_colors.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/card_tile.dart';
import 'package:proxyforge/features/forge/presentation/widgets/preview_grid.dart';

import '../../../support/fixtures.dart';
import '../../../support/forge_fakes.dart';
import '../../../support/web_home_support.dart';

import 'package:proxyforge/features/forge/data/magic/scryfall_printing.dart';

/// FT-098 : Aperçu desktop recomposé (maquette page 3, plans A1, A2, A3,
/// P1, P2, L1, L2).
class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {
  // FT-105, FT-107 : la planche de l'accueil demande ses premières
  // impressions ; le cubit simulé n'en trouve aucune.
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => const {};
}

final _thumb = Uri.parse('https://c/normal/x.jpg');

PreviewCard _card(
  String key,
  String name, {
  String? original,
  int qty = 1,
  bool dfc = false,
  String? oracle,
  CardLanguage lang = CardLanguage.en,
  bool fallback = false,
}) {
  final parts = key.split('-');
  return PreviewCard(
    key: CardKey(key),
    originalKey: CardKey(original ?? key),
    name: name,
    set: parts[0],
    number: parts.sublist(1).join('-'),
    qty: qty,
    dfc: dfc,
    thumbnailUrl: _thumb,
    identity: oracle ?? 'O-$key',
    lang: lang,
    fallback: fallback,
  );
}

final _nadier = [
  for (final c
      in scryfallFixture('printings_nadiers_nightblade')['data'] as List)
    ScryfallPrinting.fromJson((c as Map).cast<String, Object?>())!,
];

final _cards = [
  _card('otj-211', 'Kambal, Profiteering Mayor'),
  _card('2ed-162', 'Lightning Bolt', qty: 4),
  _card('khm-114', 'Valki, God of Lies', dfc: true),
  _card(
    'cmm-641',
    "Nadier's Nightblade",
    original: 'cmr-136',
    oracle: 'O-nadier',
  ),
  _card('cmr-319', 'Jeweled Lotus'),
];

ForgeState _state(
  PreviewState Function(PreviewState) edit, {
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
          cards: _cards,
          preferredLanguage: preferred,
        ),
      ),
    );

final _a1 = _state((p) => p);

PreviewState _open(PreviewState p) => p.copyWith(
  open: const CardKey('cmm-641'),
  printings: PrintingsLoad.ready,
  catalogs: {'O-nadier': _nadier},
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

TextStyle _style(WidgetTester tester, Finder text) =>
    tester.widget<Text>(text).style!;

BoxDecoration _box(WidgetTester tester, Finder finder) {
  final w = tester.widget(finder);
  final d = switch (w) {
    Container(:final decoration) => decoration,
    DecoratedBox(:final decoration) => decoration,
    _ => null,
  };
  return d! as BoxDecoration;
}

void main() {
  group('FT-098 - formats', () {
    test('AC-3 - légende de carte répartie', () {
      expect(
        splitCodesLegend([(qty: 2, code: '2ED 162'), (qty: 2, code: 'STA 42')]),
        '2 × 2ED 162 · 2 × STA 42',
      );
    });

    test('AC-6 / AC-7 / AC-8 - copy figée', () {
      expect(notInLanguageChip, 'EN seulement');
      expect(lowResChip, 'Basse déf.');
      expect(
        fallbackPanelNote('CMM 641', CardLanguage.fr),
        "CMM 641 n'existe pas en français : la carte reste en anglais. "
        'Les impressions marquées FR existent en français.',
      );
      expect(zoomIllustration('Randy Vargas'), 'Illustration : Randy Vargas');
      expect(zoomHighRes, 'Image haute définition');
      expect(zoomLowRes, 'Image basse définition');
      expect(zoomPrintingCount(3, 6), 'impression 3 / 6');
      expect(zoomCardCount(3, 18), 'carte 3 / 18');
      expect(zoomStepPrinting, "changer d'impression");
      expect(zoomStepCard, 'changer de carte');
      expect(zoomEscapePrinting, 'fermer, sans rien appliquer');
      expect(zoomEscapeCard, 'fermer');
      expect(
        zoomCodeLine(code: 'MH3 275', year: 2024, language: CardLanguage.en),
        'MH3 275 · 2024 · EN',
      );
      expect(
        zoomCodeLine(code: 'MH3 275', language: CardLanguage.fr),
        'MH3 275 · FR',
      );
    });
  });

  group('FT-098 - Aperçu desktop', () {
    testWidgets('AC-1 - Bandeau sans cadre ni upscale', (tester) async {
      await _pump(tester, _a1);

      expect(find.byKey(ForgeKeys.previewBar), findsOneWidget);
      expect(find.textContaining('upscayl'), findsNothing);
      expect(
        _style(tester, find.text('deck-test.txt')).fontFamily,
        contains('Martian'),
      );
      expect(find.textContaining('— 20 lignes, 22 cartes'), findsOneWidget);
      expect(find.text('Mes designs'), findsOneWidget);
      expect(tester.getSize(find.byKey(ForgeKeys.designsButton)).height, 28);
      expect(find.text('Langue préférée'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(ForgeKeys.previewLanguage),
          matching: find.text('EN'),
        ),
        findsOneWidget,
      );
    });

    // FT-106 : l'Aperçu web est celui du desktop (note de la maquette).
    testWidgets('AC-1 / AC-9 - le web passe par PreviewView (FT-106)', (
      tester,
    ) async {
      await _pump(tester, _a1, isWeb: true);
      expect(find.byKey(ForgeKeys.previewBar), findsOneWidget);
    });

    testWidgets('AC-2 - Tuile : nom, ×n, ⧉, point modifiée, grille', (
      tester,
    ) async {
      await _pump(tester, _a1);
      final c = _colors(tester);

      final name = _style(tester, find.text('Lightning Bolt'));
      expect(name.fontSize, 14);
      expect(name.fontWeight, isNot(FontWeight.w700));

      final qty = _box(
        tester,
        find
            .descendant(
              of: find.byKey(ForgeKeys.cardQty(const CardKey('2ed-162'))),
              matching: find.byType(Container),
            )
            .first,
      );
      expect(qty.color, c.ink);
      expect(
        _style(
          tester,
          find.descendant(
            of: find.byKey(ForgeKeys.cardQty(const CardKey('2ed-162'))),
            matching: find.text('×4'),
          ),
        ).color,
        c.paper,
      );

      final dfc = _box(
        tester,
        find
            .descendant(
              of: find.byType(DfcBadge),
              matching: find.byType(Container),
            )
            .first,
      );
      expect(dfc.color, c.paper);

      final dot = _box(
        tester,
        find.descendant(
          of: find.byType(ModifiedDot),
          matching: find.byType(Container),
        ),
      );
      expect(dot.shape, BoxShape.rectangle);

      expect(PreviewGrid.rowGap, 16);
      expect(PreviewGrid.columnGap, 12);
    });

    testWidgets('AC-2 - Puce de langue : FR sur sf2, EN ambre', (tester) async {
      await _pump(
        tester,
        _state(
          (p) => p.copyWith(
            cards: [
              _card('otj-211', 'Kambal', lang: CardLanguage.fr),
              _card('2ed-162', 'Lightning Bolt', fallback: true),
            ],
          ),
          preferred: CardLanguage.fr,
        ),
      );
      final c = _colors(tester);
      final fr = _box(
        tester,
        find.byKey(ForgeKeys.cardLanguage(const CardKey('otj-211'))),
      );
      expect(fr.color, c.sf2);
      final en = _box(
        tester,
        find.byKey(ForgeKeys.cardLanguage(const CardKey('2ed-162'))),
      );
      expect(en.color, isNull);
      expect((en.border! as Border).top.color, c.wa);
      expect(
        find.descendant(
          of: find.byKey(ForgeKeys.previewLanguage),
          matching: find.text('FR'),
        ),
        findsOneWidget,
      );
    });

    // FT-122 (pivot de FT-098 AC-3) : le cadre de carte répartie est
    // remplacé par l'éventail ; sa légende (« 2 × 2ED 162 · 2 × STA 42 »)
    // est couverte par copies_view_test (AC-8).

    testWidgets('AC-4 - Pied : Copier, Retour, Forger en 40 ; copie', (
      tester,
    ) async {
      final copied = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map)['text'] as String);
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await _pump(tester, _a1);

      for (final label in ['Copier la decklist', 'Retour', 'Forger']) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      for (final key in [ForgeKeys.copyDecklist, ForgeKeys.forgeButton]) {
        expect(tester.getSize(find.byKey(key)).height, 40);
      }
      expect(tester.getSize(find.byKey(ForgeKeys.previewBack)).height, 40);

      await tester.tap(find.byKey(ForgeKeys.copyDecklist));
      await tester.pump();
      expect(copied, ['1 Sol Ring']);
      expect(find.text('Decklist copiée'), findsOneWidget);
      expect(
        find.text('Decklist copiée — collez-la dans Moxfield, Archidekt…'),
        findsOneWidget,
      );
      await tester.pump(const Duration(milliseconds: 2100));
      expect(find.text('Copier la decklist'), findsOneWidget);
      expect(find.byKey(ForgeKeys.copiedToast), findsNothing);
    });

    testWidgets('AC-5 - En-tête du panneau', (tester) async {
      await _pump(tester, _state(_open));

      // FT-123 (pivot annoncé) : 360 avec la ligne de titre des catégories ;
      // FT-124 (pivot annoncé) : 404 avec la ligne de filtres, 354 sous 720
      // de haut (fenêtre de test 960 × 680).
      expect(tester.getSize(find.byKey(ForgeKeys.printingsPanel)).height, 354);
      expect(tester.getSize(find.byKey(ForgeKeys.printingsHeader)).height, 54);
      final title = find.descendant(
        of: find.byKey(ForgeKeys.printingsHeader),
        matching: find.text("Nadier's Nightblade"),
      );
      expect(_style(tester, title).fontSize, 20);
      expect(find.text('1 exemplaire'), findsNothing);
      expect(find.text('6 impressions'), findsOneWidget);
      expect(find.byKey(ForgeKeys.printingsClose), findsOneWidget);
    });

    // FT-125 (pivot annoncé) : le compteur quitte le panneau desktop.
    testWidgets('AC-5 - Plus de compteur « Appliquer à · sur 4 »', (
      tester,
    ) async {
      await _pump(
        tester,
        _state(
          (p) => _open(
            p.copyWith(
              cards: [
                _card(
                  'cmm-641',
                  "Nadier's Nightblade",
                  qty: 4,
                  oracle: 'O-nadier',
                ),
              ],
            ),
          ),
        ),
      );
      expect(find.text('Appliquer à'), findsNothing);
      expect(find.text('sur 4'), findsNothing);
    });

    testWidgets('AC-6 - Bande : légende, Sélectionnée sous l\'image, puces', (
      tester,
    ) async {
      await _pump(tester, _state(_open));

      // FT-123 : « Sélectionnée » aussi dans « Cet exemplaire » ; on lit la
      // vignette de « Impressions ».
      final tile = find.byKey(const ValueKey('printing-cmm-641'));
      final selected = find.descendant(
        of: tile,
        matching: find.text('Sélectionnée'),
      );
      expect(selected, findsOneWidget);
      final image = find.byKey(
        ForgeKeys.printingImage(const CardKey('cmm-641')),
      );
      // FT-124 : 960 × 680 (< 720 de haut), vignettes 100 × 140.
      expect(tester.getSize(image), const Size(100, 140));
      expect(
        tester.getTopLeft(selected).dy,
        greaterThan(tester.getBottomLeft(image).dy),
      );
      expect(
        find.descendant(of: tile, matching: find.text('Cadre inversé')),
        findsOneWidget,
      );
      // Artiste remplacé par l'étiquette sur la sélectionnée.
      expect(find.text('Douglas Shuler'), findsNothing);
      expect(find.text('Randy Vargas'), findsWidgets);
    });

    // FT-123 : 402 avec, 360 sans.
    testWidgets('AC-7 - Note de langue : 402 avec, 360 sans', (tester) async {
      await _pump(
        tester,
        _state(
          (p) => _open(
            p.copyWith(
              cards: [
                _card(
                  'cmm-641',
                  "Nadier's Nightblade",
                  oracle: 'O-nadier',
                  fallback: true,
                ),
              ],
              // FT-080 : l'impression choisie n'existe qu'en anglais.
              printLanguages: {
                const CardKey('cmm-641'): const [
                  PrintLanguage(CardLanguage.en, lowRes: false),
                ],
              },
            ),
          ),
          preferred: CardLanguage.fr,
        ),
      );
      expect(
        find.text(
          "CMM 641 n'existe pas en français : la carte reste en anglais. "
          'Les impressions marquées FR existent en français.',
        ),
        findsOneWidget,
      );
      // FT-124 : 354 + 42 à 960 × 680.
      expect(tester.getSize(find.byKey(ForgeKeys.printingsPanel)).height, 396);
    });

    testWidgets('AC-8 - Grande carte, mode impressions', (tester) async {
      await _pump(
        tester,
        _state(
          (p) => _open(p).copyWith(
            zoom: const ZoomSession(
              mode: ZoomMode.printings,
              card: CardKey('cmm-641'),
              variant: CardKey('mh3-275'),
            ),
          ),
        ),
      );
      expect(find.byKey(ForgeKeys.zoomView), findsOneWidget);
      expect(
        tester.getSize(find.byKey(ForgeKeys.zoomImage)),
        const Size(400, 559),
      );
      expect(tester.getSize(find.byKey(ForgeKeys.zoomColumn)).width, 250);
      expect(
        find.textContaining(RegExp(r'^impression \d / 6$')),
        findsOneWidget,
      );
      expect(find.text('MH3 275 · 2024 · EN'), findsOneWidget);
      expect(find.text('Illustration : Randy Vargas'), findsOneWidget);
      expect(find.text('Image haute définition'), findsOneWidget);
      expect(find.text('Utiliser cette impression'), findsOneWidget);
      expect(find.text('Retour aux impressions'), findsOneWidget);
      expect(find.text("changer d'impression"), findsOneWidget);
      expect(find.text('fermer, sans rien appliquer'), findsOneWidget);
      for (final gone in [
        'Non appliquée',
        'Exemplaires',
        'Artiste',
        'Impression voisine',
      ]) {
        // FT-124 : « Artiste » est aussi un filtre du panneau, sous la vue.
        expect(
          find.descendant(
            of: find.byKey(ForgeKeys.zoomView),
            matching: find.text(gone),
          ),
          findsNothing,
          reason: gone,
        );
      }
      expect(find.byKey(ForgeKeys.zoomClose), findsNothing);
      expect(tester.getSize(find.byKey(ForgeKeys.zoomUse)).height, 40);
    });

    testWidgets('AC-8 - Grande carte, mode cartes', (tester) async {
      await _pump(
        tester,
        _state(
          (p) => p.copyWith(
            zoom: const ZoomSession(
              mode: ZoomMode.cards,
              card: CardKey('2ed-162'),
            ),
          ),
        ),
      );
      expect(find.textContaining(RegExp(r'^carte \d / \d+$')), findsOneWidget);
      expect(find.text("Changer d'impression"), findsOneWidget);
      expect(find.text('changer de carte'), findsOneWidget);
      expect(find.text('fermer'), findsOneWidget);
      expect(find.text('Carte voisine'), findsNothing);
    });
  });
}
