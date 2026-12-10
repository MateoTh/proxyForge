import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/print_languages.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/formats.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_formats.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_keys.dart';
import 'package:proxyforge/features/forge/presentation/mobile/widgets/mobile_design_sheets.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_text.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/card_tile.dart';
import 'package:proxyforge/features/forge/presentation/widgets/printing_tile.dart';

import '../../../../support/fixtures.dart';
import '../../../../support/forge_fakes.dart';
import '../../../../support/images.dart';

import 'package:proxyforge/features/forge/data/magic/scryfall_printing.dart';

/// FT-102 : Aperçu mobile (maquette page 6, MB5, MB6, MB8, MB9, MB10).
class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {
  // FT-105, FT-107 : la planche de l'accueil demande ses premières
  // impressions ; le cubit simulé n'en trouve aucune.
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => const {};
}

const _phone = Size(390, 844);

final _nadier = [
  for (final c
      in scryfallFixture('printings_nadiers_nightblade')['data'] as List)
    ScryfallPrinting.fromJson((c as Map).cast<String, Object?>())!,
];

PreviewCard _card(
  String name,
  String set,
  String number, {
  int qty = 1,
  String? oracle,
  CardLanguage lang = CardLanguage.en,
  bool lowRes = false,
}) => PreviewCard(
  key: CardKey('$set-$number'),
  originalKey: CardKey(set == 'cmm' ? 'cmr-136' : '$set-$number'),
  name: name,
  set: set,
  number: number,
  qty: qty,
  dfc: false,
  thumbnailUrl: Uri.parse('https://c/normal/${set}_$number.jpg'),
  identity: oracle ?? 'O-$set$number',
  lang: lang,
  lowRes: lowRes,
);

List<PreviewCard> _cards({int nadierQty = 1, bool french = false}) => [
  _card('Kambal, Profiteering Mayor', 'otj', '211'),
  _card('Lightning Bolt', '2ed', '162', qty: 4),
  _card(
    'Nadier’s Nightblade',
    'cmm',
    '641',
    qty: nadierQty,
    oracle: 'O-nadier',
    lang: french ? CardLanguage.fr : CardLanguage.en,
    lowRes: french,
  ),
];

ForgeState _state(PreviewState Function(PreviewState) edit) =>
    const ForgeState(
      settings: ForgeSettings(outputDir: '/out'),
      engine: readyEngine,
      cache: sampleCache,
    ).copyWith(
      phase: ForgePhase.preview,
      input: const FileDecklist(name: 'deck-test.txt', text: '…'),
      preview: edit(
        PreviewState(
          summary: const RunSummary(lineCount: 20, cardCount: 22),
          cards: _cards(),
        ),
      ),
    );

final _grid = _state((p) => p);

PreviewState _open(PreviewState p) => p.copyWith(
  open: const CardKey('cmm-641'),
  printings: PrintingsLoad.ready,
  catalogs: {'O-nadier': _nadier},
);

final _sheet = _state(_open);

final _split = _state(
  (p) => _open(p.copyWith(cards: _cards(nadierQty: 4))).copyWith(applyCount: 2),
);

final _french = _state(
  (p) =>
      _open(
        p.copyWith(
          cards: _cards(french: true),
          preferredLanguage: CardLanguage.fr,
        ),
      ).copyWith(
        printLanguages: {
          const CardKey('cmm-641'): const [
            PrintLanguage(CardLanguage.en, lowRes: false),
            PrintLanguage(CardLanguage.fr, lowRes: true),
          ],
        },
      ),
);

Future<_MockCubit> _pump(WidgetTester tester, ForgeState state) async {
  tester.view.physicalSize = _phone;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = _MockCubit();
  whenListen(cubit, const Stream<ForgeState>.empty(), initialState: state);
  when(() => cubit.setGroupLanguage(any())).thenAnswer((_) async {});
  await tester.pumpWidget(
    MaterialApp(
      theme: forgeTheme(Brightness.light),
      themeAnimationDuration: Duration.zero,
      home: BlocProvider<ForgeCubit>.value(
        value: cubit,
        child: MobileForgePage(
          thumbnailImage: fakeThumbnail,
          isWeb: false,
          onHome: () {},
        ),
      ),
    ),
  );
  await tester.pump();
  return cubit;
}

TextStyle _style(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text).first).style!;

void main() {
  setUpAll(() {
    registerFallbackValue(_sheet.preview!.openVariants!.first);
    registerFallbackValue(CardLanguage.en);
  });

  group('FT-102 — copy', () {
    test('AC-1 / AC-2 / AC-5 - sous-titre, pied, aide, import', () {
      expect(mobilePreviewSubtitle(18, 22), '18 cartes · 22 exemplaires');
      expect(mobilePreviewSubtitle(1, 1), '1 carte · 1 exemplaire');
      expect(
        mobilePreviewSubtitle(18, 22, language: CardLanguage.fr),
        '18 cartes · 22 exemplaires · FR',
      );
      expect(mobilePreviewFooter(1), '1 carte modifiée');
      expect(
        mobilePreviewFooter(17, fallbacks: 2),
        '17 cartes modifiées · 2 restées en anglais',
      );
      expect(
        mobilePreviewFooter(0),
        'Toucher une carte pour changer son illustration',
      );
      expect(
        printingsSwipeHint(6),
        '6 impressions · balayez pour voir les autres',
      );
      expect(importPhotosHint, 'Une photo ou une image enregistrée');
      expect(importFilesLabel, 'Fichiers');
      expect(importFilesHint, 'PNG ou JPEG');
      expect(
        designsForCardLabel(2, 'Lightning Bolt'),
        '2 designs pour Lightning Bolt',
      );
      expect(designsForCardLabel(1, 'X'), '1 design pour X');
      expect(designsForCardLabel(0, 'X'), 'Aucun design pour X');
    });
  });

  group('FT-102 — MB5 grille', () {
    testWidgets('AC-1 - barre, tuiles, pied sur une ligne', (tester) async {
      await _pump(tester, _grid);
      final title = _style(tester, previewTitle);
      expect(title.fontSize, ForgeSize.title);
      expect(title.fontWeight, FontWeight.w700);
      expect(find.text('3 cartes · 22 exemplaires'), findsOneWidget);
      final name = _style(tester, 'Lightning Bolt');
      expect(name.fontSize, ForgeSize.body);
      expect(name.fontWeight, isNot(FontWeight.w700));
      expect(_style(tester, '2ED 162').fontSize, ForgeSize.caption);
      expect(find.byType(QtyBadge), findsOneWidget);
      // Pied : aide et « Forger » sur la même ligne.
      final forge = find.byKey(MobileKeys.previewForgeButton);
      expect(tester.getSize(forge).height, 48);
      expect(find.text('Forger'), findsOneWidget);
      final hint = tester.getRect(find.text('1 carte modifiée'));
      expect(hint.center.dy, closeTo(tester.getRect(forge).center.dy, 4));
      for (final gone in ['Forger 22 cartes', 'cartes uniques']) {
        expect(find.textContaining(gone), findsNothing, reason: gone);
      }
    });
  });

  group('FT-102 — MB6 impressions', () {
    testWidgets('AC-2 - en-tête, tuiles desktop, aide, sans bouton', (
      tester,
    ) async {
      final cubit = await _pump(tester, _sheet);
      expect(
        tester
            .widget<Text>(find.text('Nadier’s Nightblade').last)
            .style!
            .fontSize,
        ForgeSize.title,
      );
      expect(find.byType(PrintingTile), findsWidgets);
      expect(
        find.text(printingsSwipeHint(_sheet.preview!.openVariants!.length)),
        findsOneWidget,
      );
      expect(find.byKey(MobileKeys.sheetButton), findsNothing);
      for (final gone in ['Conserver', 'Utiliser', 'choisie', 'ligne de la']) {
        expect(find.textContaining(gone), findsNothing, reason: gone);
      }
      // Toucher = choisir, la feuille reste ouverte.
      final other = _sheet.preview!.openVariants!.firstWhere(
        (v) => !v.isCurrent,
      );
      final tile = find.byKey(MobileKeys.variantTile(other.key));
      await tester.ensureVisible(tile);
      await tester.tap(tile);
      verify(() => cubit.selectVariant(any())).called(1);
      verifyNever(cubit.closeCard);
    });
  });

  group('FT-102 — MB8 répartition', () {
    testWidgets('AC-3 - compteur et aide de répartition', (tester) async {
      await _pump(tester, _split);
      expect(find.text(applyToLabel), findsOneWidget);
      expect(find.text(applyOfLabel(4)), findsOneWidget);
      expect(
        find.text(sheetApplyNote(2, total: 4, code: 'CMM 641')),
        findsOneWidget,
      );
      expect(
        find.text(printingsSwipeHint(_sheet.preview!.openVariants!.length)),
        findsNothing,
      );
      expect(tester.getSize(find.byKey(MobileKeys.applyPlus)).height, 44);
    });
  });

  group('FT-102 — MB9 langue', () {
    testWidgets('AC-4 - champ Langue, encart, Imprimer en anglais', (
      tester,
    ) async {
      final cubit = await _pump(tester, _french);
      expect(find.text(languageSelectorLabel), findsOneWidget);
      expect(find.text('Français (préférée)'), findsOneWidget);
      expect(tester.getSize(find.byKey(MobileKeys.sheetLanguage)).height, 44);
      final english = find.byKey(MobileKeys.printInEnglish);
      // Le bouton visible (la zone tactile Material l'entoure).
      expect(
        tester
            .getSize(
              find.descendant(of: english, matching: find.byType(Material)),
            )
            .height,
        44,
      );
      await tester.ensureVisible(english);
      await tester.tap(english);
      verify(() => cubit.setGroupLanguage(CardLanguage.en)).called(1);
    });
  });

  group('FT-102 — MB10 import', () {
    testWidgets('AC-5 - trois lignes de 60 et leurs sources', (tester) async {
      tester.view.physicalSize = _phone;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      ImportSource? picked;
      await tester.pumpWidget(
        MaterialApp(
          theme: forgeTheme(Brightness.light),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async => picked = await showImportSheet(
                  context,
                  'Lightning Bolt',
                  designCount: 2,
                ),
                child: const Text('go'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();
      expect(_style(tester, importDesignLabel).fontSize, ForgeSize.title);
      for (final t in [
        importFromPhotos,
        importPhotosHint,
        importFilesLabel,
        importFilesHint,
        designsTitle,
        '2 designs pour Lightning Bolt',
      ]) {
        expect(find.text(t), findsOneWidget, reason: t);
      }
      expect(find.text('Choisir un fichier'), findsNothing);
      expect(
        tester
            .getSize(find.byKey(MobileKeys.importSource(ImportSource.files)))
            .height,
        greaterThanOrEqualTo(60),
      );
      await tester.tap(find.text(importFilesLabel));
      await tester.pumpAndSettle();
      expect(picked, ImportSource.files);
    });
  });
}
