import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/engine_status.dart';
import 'package:proxyforge/features/forge/domain/models/forge_failure.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_colors.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/error_card.dart';
import 'package:proxyforge/features/forge/presentation/widgets/sheet_view.dart';

import '../../../support/forge_fakes.dart';
import '../../../support/web_home_support.dart';

class MockForgeCubit extends MockCubit<ForgeState> implements ForgeCubit {}

/// FT-092 : l'écran Repos desktop recomposé
/// (`refs/maquette/forge-2-desktop-flux.dc.html`, R1, R2, X1). Fenêtre de la
/// maquette : 960 × 680, barre de marque comprise.
const _window = Size(960, 680);

const _a4 = PrintSettings(paper: PaperSize.a4, bleed: Bleed.none);

const _idle = ForgeState(
  settings: ForgeSettings(outputDir: '/out', print: _a4),
  engine: readyEngine,
  cache: sampleCache,
);

/// Deck de démo de la maquette : 19 lignes reconnues (23 cartes), puis la
/// ligne 20, non reconnue.
const _demo =
    '1 Kambal, Profiteering Mayor (OTJ) 211\n'
    '1 Baron Bertram Graywater (OTJ) 195\n'
    '4 Lightning Bolt (2ED) 162\n'
    '1 Valki, God of Lies (KHM) 114\n'
    '2 Adrix and Nev, Twincasters (C21) 336\n'
    '1 Nadier’s Nightblade (CMR) 136\n'
    '1 Jeweled Lotus (CMR) 319\n'
    '1 Arcane Signet (CMR) 297\n'
    '1 Command Tower (CMR) 350\n'
    '1 Hunted Horror (CLB) 758\n'
    '1 Raise the Alarm (CMR) 41\n'
    '1 Blood Artist (AVR) 86\n'
    '1 Zulaport Cutthroat (BFZ) 126\n'
    '1 Vito, Thorn of the Dusk Rose (M21) 127\n'
    '1 Divine Arrow (IKO) 9\n'
    '1 Mayhem Devil (WAR) 204\n'
    '1 Judith, the Scourge Diva (RNA) 185\n'
    '1 Kaya’s Ghostform (WAR) 94\n'
    '1 Slaughter Specialist (PMID) 122p\n'
    'SB: 1 Deadly Dispute';

Widget _app(ForgeCubit cubit, {Brightness brightness = Brightness.dark}) =>
    MaterialApp(
      theme: forgeTheme(brightness),
      home: BlocProvider<ForgeCubit>.value(
        value: cubit,
        child: const ForgePage(),
      ),
    );

Future<void> _setWindow(WidgetTester tester, [Size size = _window]) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<MockForgeCubit> _pumpState(
  WidgetTester tester,
  ForgeState state, {
  Size size = _window,
}) async {
  await _setWindow(tester, size);
  final cubit = MockForgeCubit();
  whenListen(cubit, const Stream<ForgeState>.empty(), initialState: state);
  await tester.pumpWidget(_app(cubit));
  return cubit;
}

/// Page réelle sur un cubit réel (ports doublés).
Future<(ForgeCubit, ForgeHarness)> _pumpReal(
  WidgetTester tester, {
  EngineStatus engine = readyEngine,
}) async {
  await _setWindow(tester);
  final h = ForgeHarness(engine: engine);
  final cubit = h.build();
  addTearDown(cubit.close);
  await cubit.start();
  await tester.pumpWidget(_app(cubit));
  await tester.pump();
  return (cubit, h);
}

ButtonStyleButton _button(WidgetTester tester, Key key) =>
    tester.widget<ButtonStyleButton>(
      find
          .descendant(
            of: find.byKey(key),
            matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
            matchRoot: true,
          )
          .first,
    );

TextField _field(WidgetTester tester) => tester.widget<TextField>(
  find.descendant(
    of: find.byKey(ForgeKeys.decklistField),
    matching: find.byType(TextField),
  ),
);

BorderSide _enabledBorder(WidgetTester tester) =>
    (_field(tester).decoration!.enabledBorder! as OutlineInputBorder)
        .borderSide;

SheetPainter _sheet(WidgetTester tester) =>
    tester.widget<CustomPaint>(find.byKey(ForgeKeys.sheet)).painter!
        as SheetPainter;

ForgeColors _colors(WidgetTester tester) =>
    ForgeColors.of(tester.element(find.byKey(ForgeKeys.reposLeft)));

void main() {
  setUpAll(loadBundledFonts);

  group('FT-092 AC-1 — composition à 960 × 680', () {
    testWidgets('AC-1 - Deux colonnes, comme R1', (tester) async {
      await _pumpState(tester, _idle);

      final left = tester.getRect(find.byKey(ForgeKeys.reposLeft));
      expect(left.left, 28);
      expect(left.width, 452);
      expect(left.top, 38 + 22);
      expect(left.bottom, 680 - 20);

      final drop = tester.getRect(find.byKey(ForgeKeys.dropZone));
      expect(drop.height, 64);
      expect(drop.width, 452);
      expect(drop.top, left.top);

      final field = tester.getRect(find.byKey(ForgeKeys.decklistField));
      expect(field.width, 452);
      expect(field.height, closeTo(384, 1));

      final preview = tester.getRect(find.byKey(ForgeKeys.previewButton));
      final forge = tester.getRect(find.byKey(ForgeKeys.forgeButton));
      expect(preview.height, 40);
      expect(forge.height, 40);
      expect(preview.width, closeTo(forge.width, .01));
      expect(preview.width, closeTo(221, .01));
      expect(forge.left - preview.right, closeTo(10, .01));
      expect(preview.left, left.left);
      expect(forge.right, left.right);
      expect(forge.bottom, left.bottom);

      final settings = tester.getRect(find.byKey(ForgeKeys.settingsButton));
      expect(settings.height, 32);
      expect(settings.right, left.right);

      final sheet = tester.getRect(find.byKey(ForgeKeys.sheet));
      expect(sheet.width, closeTo(318, .5));
      expect(sheet.height, closeTo(450, .5));
      expect(sheet.left, greaterThan(left.right + 36));
      // Centrée dans la colonne droite.
      final column = Rect.fromLTRB(left.right + 36, left.top, 960 - 28, 660);
      expect(sheet.center.dx, closeTo(column.center.dx, 1));

      final legend = tester.getRect(find.byKey(ForgeKeys.sheetLegend));
      expect(legend.top - sheet.bottom, closeTo(10, 1));
      expect(tester.takeException(), isNull);
    });

    testWidgets('AC-1 - Fenêtre étroite : sans planche, sans débordement', (
      tester,
    ) async {
      await _pumpState(tester, _idle, size: const Size(620, 680));

      expect(find.byKey(ForgeKeys.sheet), findsNothing);
      expect(find.byKey(ForgeKeys.sheetLegend), findsNothing);
      final left = tester.getRect(find.byKey(ForgeKeys.reposLeft));
      expect(left.left, 28);
      expect(left.right, 620 - 28);
      expect(tester.takeException(), isNull);
    });

    testWidgets('AC-1 - Fenêtre basse : le champ garde 120', (tester) async {
      await _pumpState(tester, _idle, size: const Size(960, 380));

      expect(tester.getSize(find.byKey(ForgeKeys.decklistField)).height, 120);
      expect(tester.takeException(), isNull);
    });
  });

  group('FT-092 AC-2 — copy figée', () {
    testWidgets('AC-2 - La copy de R1', (tester) async {
      await _pumpState(tester, _idle);

      for (final copy in [
        'Choisir un fichier…',
        'ou coller la decklist',
        'Échelle',
        '×2',
        '×3',
        '×4',
        'Réglages…',
        'Changer les artworks',
        'Forger',
        'Massicot · A4 · 9 cartes 63 × 88 mm',
      ]) {
        expect(find.text(copy), findsOneWidget, reason: copy);
      }
      expect(
        find.textContaining(
          'Déposez une decklist .txt ici',
          findRichText: true,
        ),
        findsOneWidget,
      );
      expect(
        _field(tester).decoration!.hintText,
        '1 Kambal, Profiteering Mayor (OTJ) 211\n'
        '4 Lightning Bolt (2ED) 162\n'
        '…\n'
        'Une carte par ligne : quantité, nom, (SET) et numéro.',
      );
    });

    testWidgets(
      'AC-2 - Plus de « Aperçu des cartes », de modèle ni de moteur',
      (tester) async {
        await _pumpState(tester, _idle);

        expect(find.text('Aperçu des cartes'), findsNothing);
        expect(find.text('Modèle'), findsNothing);
        expect(find.text('realesrgan-x4plus'), findsNothing);
        expect(find.text('Moteur d’upscale intégré'), findsNothing);
        expect(find.byKey(ForgeKeys.engineNotice), findsNothing);
      },
    );

    testWidgets('AC-2 - Segmenté à l\'encre, sans coche ; champ en mono 14', (
      tester,
    ) async {
      await _pumpState(tester, _idle);
      final c = _colors(tester);

      final on = tester.widget<Text>(find.text('×2'));
      expect(on.style!.color, c.bg);
      expect(on.style!.fontWeight, FontWeight.w700);
      expect(on.style!.fontSize, 14);
      final off = tester.widget<Text>(find.text('×3'));
      expect(off.style!.color, c.fg3);
      expect(off.style!.fontWeight, FontWeight.w400);
      final seg = find.byKey(ForgeKeys.scaleSegmented);
      expect(tester.getSize(seg).height, 32);
      expect(
        find.descendant(of: seg, matching: find.byType(Icon)),
        findsNothing,
      );

      final style = _field(tester).style!;
      expect(style.fontFamily, forgeMonoFamily);
      expect(style.fontSize, 14);
      expect(style.height, 1.7);
      expect(style.color, c.fg1);
      expect(_field(tester).decoration!.hintStyle!.color, c.fg3);
    });
  });

  group('FT-092 AC-3 — les deux actions', () {
    testWidgets('AC-3 - Désactivées champ vide, actives decklist reconnue', (
      tester,
    ) async {
      await _pumpState(tester, _idle);
      expect(_button(tester, ForgeKeys.previewButton).enabled, isFalse);
      expect(_button(tester, ForgeKeys.forgeButton).enabled, isFalse);
      expect(_enabledBorder(tester).color, _colors(tester).bd);
      expect(_enabledBorder(tester).width, 1);

      await _pumpState(
        tester,
        _idle.copyWith(input: const PastedDecklist('1 Sol Ring (C21) 263')),
      );
      expect(_button(tester, ForgeKeys.previewButton).enabled, isTrue);
      expect(_button(tester, ForgeKeys.forgeButton).enabled, isTrue);
      expect(_enabledBorder(tester).color, _colors(tester).fg1);
      expect(_enabledBorder(tester).width, 1);
    });

    testWidgets('AC-3 - Désactivé : sf2 / fg3, sans opacité', (tester) async {
      await _pumpState(tester, _idle);
      final c = _colors(tester);

      for (final key in [ForgeKeys.previewButton, ForgeKeys.forgeButton]) {
        final style = _button(tester, key).style!;
        expect(
          style.backgroundColor!.resolve({WidgetState.disabled}),
          c.sf2,
          reason: '$key',
        );
        expect(
          style.foregroundColor!.resolve({WidgetState.disabled}),
          c.fg3,
          reason: '$key',
        );
        expect(
          find.ancestor(
            of: find.byKey(key),
            matching: find.byWidgetPredicate(
              (w) => w is Opacity && w.opacity < 1,
            ),
          ),
          findsNothing,
          reason: '$key',
        );
      }
      final forge = _button(tester, ForgeKeys.forgeButton).style!;
      expect(forge.backgroundColor!.resolve({}), c.pr);
      expect(forge.foregroundColor!.resolve({}), c.onAccent);
      final preview = _button(tester, ForgeKeys.previewButton).style!;
      expect(preview.backgroundColor!.resolve({}), Colors.transparent);
      expect(preview.foregroundColor!.resolve({}), c.fg1);
    });

    testWidgets('AC-3 - « Changer les artworks » ouvre l\'Aperçu', (
      tester,
    ) async {
      final (cubit, _) = await _pumpReal(tester);
      await tester.enterText(
        find.descendant(
          of: find.byKey(ForgeKeys.decklistField),
          matching: find.byType(TextField),
        ),
        '1 Sol Ring (C21) 263',
      );
      await tester.pump();

      await tester.tap(find.byKey(ForgeKeys.previewButton));
      await tester.pump();
      expect(cubit.state.phase, ForgePhase.preview);
      await tester.pumpAndSettle();
    });

    testWidgets('AC-3 - « Forger » lance la forge', (tester) async {
      final (cubit, h) = await _pumpReal(tester);
      await tester.enterText(
        find.descendant(
          of: find.byKey(ForgeKeys.decklistField),
          matching: find.byType(TextField),
        ),
        '1 Sol Ring (C21) 263',
      );
      await tester.pump();

      await tester.tap(find.byKey(ForgeKeys.forgeButton));
      await tester.pump();
      expect(h.pipeline.requests, hasLength(1));
      expect(cubit.state.phase, ForgePhase.running);
    });
  });

  group('FT-092 AC-4 — lignes non reconnues', () {
    testWidgets('AC-4 - R2 : la ligne 20 du deck de démo', (tester) async {
      await _pumpState(
        tester,
        _idle.copyWith(input: const PastedDecklist(_demo)),
      );

      final notice = find.byKey(ForgeKeys.decklistNotice);
      expect(notice, findsOneWidget);
      expect(tester.getSize(notice).height, 20);
      expect(
        find.descendant(
          of: notice,
          matching: find.text('Ligne 20 non reconnue :'),
        ),
        findsOneWidget,
      );
      final raw = tester.widget<Text>(
        find.descendant(
          of: notice,
          matching: find.text('SB: 1 Deadly Dispute'),
        ),
      );
      expect(raw.style!.fontFamily, forgeMonoFamily);
      expect(raw.style!.fontSize, 12);
      expect(raw.style!.color, _colors(tester).fg3);
      expect(raw.maxLines, 1);
      expect(raw.overflow, TextOverflow.ellipsis);
      final icon = tester.widget<Icon>(
        find.descendant(of: notice, matching: find.byType(Icon)),
      );
      expect(icon.color, _colors(tester).wa);
      expect(icon.size, 16);

      expect(
        tester.getSize(find.byKey(ForgeKeys.decklistField)).height,
        closeTo(352, 1),
      );
      expect(_button(tester, ForgeKeys.forgeButton).enabled, isTrue);

      // La planche dit combien de cartes sont reconnues, sans cellule allumée.
      expect(
        find.descendant(
          of: find.byKey(ForgeKeys.sheetLabel),
          matching: find.text('23 cartes reconnues'),
        ),
        findsOneWidget,
      );
      expect(_sheet(tester).lit, isNull);
      expect(tester.takeException(), isNull);
    });

    testWidgets('AC-4 - Plusieurs lignes : leurs numéros', (tester) async {
      await _pumpState(
        tester,
        _idle.copyWith(
          input: const PastedDecklist(
            'Deck\n1 Sol Ring (C21) 263\nSideboard\n1 Arcane Signet (CMR) 297',
          ),
        ),
      );

      final notice = find.byKey(ForgeKeys.decklistNotice);
      expect(
        find.descendant(
          of: notice,
          matching: find.text('2 lignes non reconnues :'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: notice, matching: find.text('1, 3')),
        findsOneWidget,
      );
    });

    testWidgets('AC-4 - Decklist entièrement reconnue : pas de message', (
      tester,
    ) async {
      await _pumpState(
        tester,
        _idle.copyWith(input: const PastedDecklist('1 Sol Ring (C21) 263')),
      );
      expect(find.byKey(ForgeKeys.decklistNotice), findsNothing);
      expect(find.text('1 carte reconnue'), findsOneWidget);
    });
  });

  group('FT-092 AC-5 — aucune carte reconnue (X1)', () {
    testWidgets('AC-5 - Champ en er, message, boutons désactivés', (
      tester,
    ) async {
      await _pumpState(
        tester,
        _idle.copyWith(
          input: const PastedDecklist(
            'https://moxfield.com/decks/kambal-aristocrates',
          ),
        ),
      );
      final c = _colors(tester);

      expect(_enabledBorder(tester).color, c.er);
      expect(_enabledBorder(tester).width, 1);
      final focused =
          _field(tester).decoration!.focusedBorder! as OutlineInputBorder;
      expect(focused.borderSide.color, c.er);
      expect(focused.borderSide.width, 2);

      final notice = find.byKey(ForgeKeys.decklistNotice);
      expect(
        find.descendant(
          of: notice,
          matching: find.textContaining(
            'Aucune carte reconnue. Une carte par ligne : quantité, nom, '
            '(SET) et numéro — par exemple 4 Lightning Bolt (2ED) 162.',
            findRichText: true,
          ),
        ),
        findsOneWidget,
      );
      final icon = tester.widget<Icon>(
        find.descendant(of: notice, matching: find.byType(Icon)),
      );
      expect(icon.color, c.er);
      expect(find.textContaining('non reconnue'), findsNothing);

      expect(_button(tester, ForgeKeys.previewButton).enabled, isFalse);
      expect(_button(tester, ForgeKeys.forgeButton).enabled, isFalse);

      expect(find.byKey(ForgeKeys.sheetLabel), findsNothing);
      expect(_sheet(tester).lit, isNull);
      expect(tester.takeException(), isNull);
    });
  });

  group('FT-092 AC-6 — la planche suit les réglages', () {
    testWidgets('AC-6 - R1 : cellule centrale allumée, sans étiquette', (
      tester,
    ) async {
      await _pumpState(tester, _idle);

      expect(_sheet(tester).lit, (column: 1, row: 1));
      expect(_sheet(tester).accent, _colors(tester).pr);
      expect(find.byKey(ForgeKeys.sheetLabel), findsNothing);
      final legend = tester.widget<Text>(
        find.text('Massicot · A4 · 9 cartes 63 × 88 mm'),
      );
      expect(legend.style!.fontFamily, forgeMonoFamily);
      expect(legend.style!.fontSize, 12);
      expect(legend.style!.color, _colors(tester).fg3);
    });

    testWidgets('AC-6 - Presse sur A4 : légende et feuille en paysage', (
      tester,
    ) async {
      await _pumpState(
        tester,
        _idle.copyWith(
          settings: ForgeSettings(
            outputDir: '/out',
            print: _a4.copyWith(cutLayout: CutLayout.press),
          ),
        ),
      );

      expect(find.text('Presse · A4 · 8 cartes 63 × 88 mm'), findsOneWidget);
      final sheet = tester.getSize(find.byKey(ForgeKeys.sheet));
      expect(sheet.width, greaterThan(sheet.height));
      expect(tester.takeException(), isNull);
    });

    testWidgets('AC-6 - Défaut de l\'app (A3) : 18 cartes', (tester) async {
      await _pumpState(
        tester,
        _idle.copyWith(settings: const ForgeSettings(outputDir: '/out')),
      );

      expect(find.text('Massicot · A3 · 18 cartes 63 × 88 mm'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('FT-092 AC-8 — moteur d\'upscale', () {
    testWidgets('AC-8 - Indisponible : message, puis « Continuer sans »', (
      tester,
    ) async {
      final (cubit, _) = await _pumpReal(
        tester,
        engine: const EngineUnavailable(),
      );

      final notice = find.byKey(ForgeKeys.engineNotice);
      expect(notice, findsOneWidget);
      expect(tester.getSize(notice).height, 20);
      expect(
        find.descendant(
          of: notice,
          matching: find.text('Moteur d’upscale indisponible'),
        ),
        findsOneWidget,
      );
      expect(cubit.state.settings.skipUpscale, isFalse);

      await tester.tap(find.text('Continuer sans upscale'));
      await tester.pump();
      expect(cubit.state.settings.skipUpscale, isTrue);
      expect(find.byKey(ForgeKeys.engineNotice), findsNothing);
    });

    testWidgets('AC-8 - Prêt ou en détection : aucun message', (tester) async {
      await _pumpState(tester, _idle);
      expect(find.byKey(ForgeKeys.engineNotice), findsNothing);

      await _pumpState(tester, _idle.copyWith(engine: const EngineDetecting()));
      expect(find.byKey(ForgeKeys.engineNotice), findsNothing);
    });

    testWidgets('AC-8 - Le message de decklist passe avant celui du moteur', (
      tester,
    ) async {
      await _pumpState(
        tester,
        _idle.copyWith(
          engine: const EngineUnavailable(),
          input: const PastedDecklist(_demo),
        ),
      );
      expect(find.byKey(ForgeKeys.decklistNotice), findsOneWidget);
      expect(find.byKey(ForgeKeys.engineNotice), findsNothing);
    });
  });

  group('FT-092 AC-9 — phase Erreur', () {
    testWidgets('AC-9 - Carte d\'erreur entre le champ et la rangée Échelle', (
      tester,
    ) async {
      await _pumpState(
        tester,
        _idle.copyWith(
          phase: ForgePhase.failed,
          input: const PastedDecklist('1 Sol Ring (C21) 263'),
          failure: const ScryfallUnreachable(attempts: 3, timeoutSeconds: 30),
        ),
      );

      final card = tester.getRect(find.byType(ErrorCard));
      final field = tester.getRect(find.byKey(ForgeKeys.decklistField));
      final scale = tester.getRect(find.byKey(ForgeKeys.scaleSegmented));
      expect(card.top, greaterThan(field.bottom));
      expect(card.bottom, lessThan(scale.top));
      expect(card.width, 452);
      expect(find.text('Scryfall injoignable'), findsOneWidget);
      expect(find.byKey(ForgeKeys.decklistNotice), findsNothing);

      expect(find.byKey(ForgeKeys.previewButton), findsNothing);
      final forge = tester.getRect(find.byKey(ForgeKeys.forgeButton));
      expect(forge.width, 452);
      expect(forge.height, 40);
      expect(_button(tester, ForgeKeys.forgeButton).enabled, isTrue);

      expect(find.byKey(ForgeKeys.sheet), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
