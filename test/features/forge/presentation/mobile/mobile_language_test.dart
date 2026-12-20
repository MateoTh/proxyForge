import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/language_binding.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/engine_status.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_keys.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';

import '../../../../support/forge_fakes.dart';
import '../../../../support/images.dart';

class MockForgeCubit extends MockCubit<ForgeState> implements ForgeCubit {
  // FT-105, FT-107 : la planche de l'accueil demande ses premières
  // impressions ; le cubit simulé n'en trouve aucune.
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => const {};
}

const _phone = Size(402, 874);

const _settings = ForgeSettings(
  outputDir: '/docs',
  skipUpscale: true,
  preferredLanguage: CardLanguage.fr,
);

final _kambal = PreviewCard(
  key: const CardKey('otj-211~fr'),
  originalKey: const CardKey('otj-211~fr'),
  name: 'Kambal, Profiteering Mayor',
  set: 'otj',
  number: '211',
  qty: 1,
  dfc: false,
  thumbnailUrl: Uri.parse('https://c/k.jpg'),
  identity: 'OK',
  lang: CardLanguage.fr,
  lowRes: true,
);

final _slaughter = PreviewCard(
  key: const CardKey('pmid-122p'),
  originalKey: const CardKey('pmid-122p'),
  name: 'Slaughter Specialist',
  set: 'pmid',
  number: '122p',
  qty: 1,
  dfc: false,
  thumbnailUrl: Uri.parse('https://c/s.jpg'),
  identity: 'OS',
  fallback: true,
);

ForgeState _state({bool settingsOpen = false, LanguageProgress? progress}) =>
    ForgeState(
      settings: _settings,
      engine: const EngineUnavailable(),
      cache: sampleCache,
      phase: settingsOpen ? ForgePhase.idle : ForgePhase.preview,
      settingsOpen: settingsOpen,
      input: const PastedDecklist('1 Kambal, Profiteering Mayor (OTJ) 211'),
      preview: settingsOpen
          ? null
          : PreviewState(
              summary: const RunSummary(lineCount: 2, cardCount: 2),
              cards: [_kambal, _slaughter],
              preferredLanguage: CardLanguage.fr,
              languageFallbacks: const [
                LanguageFallback(
                  name: 'Slaughter Specialist',
                  code: 'PMID 122p',
                  language: CardLanguage.fr,
                  printKey: CardKey('pmid-122p'),
                ),
              ],
              languageProgress: progress,
            ),
    );

Future<MockForgeCubit> _pump(WidgetTester tester, ForgeState state) async {
  tester.view.physicalSize = _phone;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = MockForgeCubit();
  whenListen(cubit, const Stream<ForgeState>.empty(), initialState: state);
  when(() => cubit.setPreferredLanguage(any())).thenAnswer((_) async {});
  await tester.pumpWidget(
    MaterialApp(
      theme: forgeTheme(Brightness.light),
      home: BlocProvider<ForgeCubit>.value(
        value: cubit,
        child: const MobileForgePage(thumbnailImage: fakeThumbnail),
      ),
    ),
  );
  return cubit;
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  setUpAll(() => registerFallbackValue(CardLanguage.en));
  setUp(TestWidgetsFlutterBinding.ensureInitialized);

  group('FT-079 AC-8 — mobile', () {
    testWidgets('Tiles show FR, Basse déf. and the amber EN', (tester) async {
      await _pump(tester, _state());
      expect(find.text('FR'), findsWidgets);
      expect(find.text('Basse déf.'), findsOneWidget);
      expect(
        find.byKey(MobileKeys.cardLanguage(_slaughter.key)),
        findsOneWidget,
      );
      expect(find.textContaining('· FR'), findsOneWidget);
      expect(find.textContaining('1 restée en anglais'), findsOneWidget);
    });

    testWidgets('The subtitle shows the language search progress', (
      tester,
    ) async {
      await _pump(
        tester,
        _state(
          progress: const LanguageProgress(
            language: CardLanguage.fr,
            done: 34,
            total: 83,
          ),
        ),
      );
      expect(find.textContaining('· Français 34 / 83'), findsOneWidget);
    });

    testWidgets('Settings: « Langue préférée » opens its sheet', (
      tester,
    ) async {
      final cubit = await _pump(tester, _state(settingsOpen: true));
      // FT-103 (MB12) : la ligne s'appelle « Langue des cartes ».
      expect(find.text('Langue des cartes'), findsOneWidget);
      // FT-130 : « Langue de l’app » affiche aussi « Français » ; la valeur
      // vérifiée ici est celle de la ligne des cartes.
      expect(
        find.descendant(
          of: find.byKey(MobileKeys.rowLanguage),
          matching: find.text('Français'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(MobileKeys.rowLanguage));
      await _settle(tester);
      expect(
        find.text(
          "Les cartes déjà réglées à la main dans l'Aperçu ne changent pas.",
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(MobileKeys.languageOption(CardLanguage.de)));
      await _settle(tester);
      verify(() => cubit.setPreferredLanguage(CardLanguage.de)).called(1);
    });
  });
}
