import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/engine_status.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/domain/print_languages.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_keys.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';

import '../../../../support/forge_fakes.dart';
import '../../../../support/images.dart';

/// FT-080 AC-8 : ligne « Langue » de la feuille (G3a), liste des langues
/// (G3b), repères de bande, encart basse définition + « Imprimer en
/// anglais ».

class MockForgeCubit extends MockCubit<ForgeState> implements ForgeCubit {
  // FT-105, FT-107 : la planche de l'accueil demande ses premières
  // impressions ; le cubit simulé n'en trouve aucune.
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => const {};
}

const _phone = Size(402, 874);

Printing _print(
  String set,
  String number, {
  String lang = 'en',
  bool low = false,
}) => Printing(
  set: set,
  setName: set.toUpperCase(),
  number: number,
  lang: lang,
  name: 'Swords to Plowshares',
  printedName: lang == 'en' ? null : 'Retour au pays',
  artist: 'Artiste $set',
  frameEffects: const [],
  releasedAt: DateTime(2024),
  paper: true,
  digital: false,
  thumbnailUrl: Uri.parse('https://c/$set-$number-$lang.jpg'),
  layout: 'normal',
  lowRes: low,
);

PreviewCard _swords({CardLanguage? explicit}) => PreviewCard(
  key: CardKey(explicit == null ? 'moc-211~fr' : 'moc-211'),
  originalKey: CardKey(explicit == null ? 'moc-211~fr' : 'moc-211'),
  name: 'Swords to Plowshares',
  set: 'moc',
  number: '211',
  qty: 1,
  dfc: false,
  thumbnailUrl: Uri.parse('https://c/s.jpg'),
  oracleId: 'OSW',
  lang: explicit ?? CardLanguage.fr,
  explicitLang: explicit,
  lowRes: explicit == null,
  printedName: explicit == null ? 'Retour au pays' : null,
);

ForgeState _state({CardLanguage? explicit}) {
  final card = _swords(explicit: explicit);
  return ForgeState(
    settings: const ForgeSettings(
      outputDir: '/docs',
      skipUpscale: true,
      preferredLanguage: CardLanguage.fr,
    ),
    engine: const EngineUnavailable(),
    cache: sampleCache,
    phase: ForgePhase.preview,
    input: const PastedDecklist('1 Swords to Plowshares (MOC) 211'),
    preview: PreviewState(
      summary: const RunSummary(lineCount: 1, cardCount: 1),
      cards: [card],
      preferredLanguage: CardLanguage.fr,
      open: card.key,
      printings: PrintingsLoad.ready,
      catalogs: {
        'OSW': [
          _print('moc', '211'),
          _print('sld', '2167'),
          _print('frc', '37'),
        ],
      },
      printLanguages: {
        const CardKey('moc-211'): const [
          PrintLanguage(CardLanguage.en, lowRes: false),
          PrintLanguage(CardLanguage.fr, lowRes: true),
          PrintLanguage(CardLanguage.de, lowRes: true),
        ],
      },
      languagePrintings: {
        'OSW/fr': [
          _print('frc', '37', lang: 'fr'),
          _print('moc', '211', lang: 'fr', low: true),
        ],
      },
    ),
  );
}

Future<MockForgeCubit> _pump(WidgetTester tester, ForgeState state) async {
  tester.view.physicalSize = _phone;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = MockForgeCubit();
  whenListen(cubit, const Stream<ForgeState>.empty(), initialState: state);
  when(() => cubit.setGroupLanguage(any())).thenAnswer((_) async {});
  await tester.pumpWidget(
    MaterialApp(
      theme: forgeTheme(Brightness.light),
      home: BlocProvider<ForgeCubit>.value(
        value: cubit,
        child: const MobileForgePage(thumbnailImage: fakeThumbnail),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  return cubit;
}

void main() {
  setUpAll(() => registerFallbackValue(CardLanguage.en));

  testWidgets('G3a — the sheet has a « Langue » row and the printed name', (
    tester,
  ) async {
    await _pump(tester, _state());
    final row = find.byKey(MobileKeys.sheetLanguage);
    expect(row, findsOneWidget);
    // FT-102 (MB9) : un champ 44 « Français (préférée) ».
    expect(tester.getSize(row).height, greaterThanOrEqualTo(44));
    expect(
      find.descendant(of: row, matching: find.text('Français (préférée)')),
      findsOneWidget,
    );
    expect(find.textContaining('Retour au pays'), findsWidgets);
  });

  testWidgets('G3a — prints say whether they exist in French', (tester) async {
    await _pump(tester, _state());
    // Le carrousel est paresseux : SLD 2167 est hors écran.
    await tester.scrollUntilVisible(
      find.byKey(MobileKeys.variantTile(const CardKey('sld-2167'))),
      120,
      scrollable: find
          .descendant(
            of: find.byKey(MobileKeys.sheet),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(
      find.descendant(
        of: find.byKey(MobileKeys.variantTile(const CardKey('sld-2167'))),
        // FT-102 : la puce de la tuile desktop (FT-098).
        matching: find.text('EN seulement'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(MobileKeys.variantTile(const CardKey('frc-37'))),
        matching: find.text('FR'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('G3a — low resolution inset, « Imprimer en anglais »', (
    tester,
  ) async {
    final cubit = await _pump(tester, _state());
    expect(
      find.text(
        'Image française de MOC 211 en basse définition. Sans upscale sur '
        "mobile, elle sera floue à l'impression.",
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(MobileKeys.printInEnglish));
    await tester.pump();
    verify(() => cubit.setGroupLanguage(CardLanguage.en)).called(1);
  });

  testWidgets('No inset for a card in English', (tester) async {
    await _pump(tester, _state(explicit: CardLanguage.en));
    expect(find.byKey(MobileKeys.printInEnglish), findsNothing);
  });

  testWidgets('G3b — the list of languages, then back', (tester) async {
    final cubit = await _pump(tester, _state());
    await tester.tap(find.byKey(MobileKeys.sheetLanguage));
    await tester.pumpAndSettle();
    expect(find.text('Swords to Plowshares · MOC 211'), findsOneWidget);
    expect(find.text('Langues de MOC 211'), findsOneWidget);
    expect(find.text('(Français)'), findsOneWidget);
    expect(find.text('Allemand'), findsOneWidget);
    await tester.tap(
      find.byKey(MobileKeys.sheetLanguageOption(CardLanguage.de)),
    );
    await tester.pumpAndSettle();
    verify(() => cubit.setGroupLanguage(CardLanguage.de)).called(1);
    expect(find.byKey(MobileKeys.sheetLanguage), findsOneWidget);
  });

  testWidgets('G3b — « Langue préférée » clears the choice', (tester) async {
    final cubit = await _pump(tester, _state(explicit: CardLanguage.en));
    await tester.tap(find.byKey(MobileKeys.sheetLanguage));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(MobileKeys.sheetLanguagePreferred));
    await tester.pumpAndSettle();
    verify(() => cubit.setGroupLanguage(null)).called(1);
  });
}
