import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/models/engine_status.dart';
import 'package:proxyforge/features/forge/domain/models/forge_failure.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_formats.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_keys.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/web/web_formats.dart';

import '../../../../support/forge_fakes.dart';
import '../../../../support/images.dart';

class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => const {};
}

const _phone = Size(390, 844);
const _small = Size(375, 667);

const _idle = ForgeState(
  // Le mobile n'upscale jamais (FT-044).
  settings: ForgeSettings(outputDir: '/docs/proxyforge', skipUpscale: true),
  engine: EngineUnavailable(),
  cache: sampleCache,
);

final _pasted = _idle.copyWith(
  input: const PastedDecklist('1 Sol Ring (C21) 263\nSB: 1 Deadly Dispute'),
);

final _unrecognizedOnly = _idle.copyWith(
  input: const PastedDecklist('SB: 1 Deadly Dispute'),
);

final _failed = _pasted.copyWith(
  phase: ForgePhase.failed,
  failure: const ScryfallUnreachable(attempts: 3, timeoutSeconds: 30),
);

Future<_MockCubit> _pump(
  WidgetTester tester,
  ForgeState state, {
  Size size = _phone,
  bool isWeb = false,
  Brightness brightness = Brightness.light,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = _MockCubit();
  whenListen(cubit, const Stream<ForgeState>.empty(), initialState: state);
  when(cubit.pickFile).thenAnswer((_) async {});
  await tester.pumpWidget(
    MaterialApp(
      theme: forgeTheme(Brightness.light),
      darkTheme: forgeTheme(Brightness.dark),
      themeMode: brightness == Brightness.dark
          ? ThemeMode.dark
          : ThemeMode.light,
      themeAnimationDuration: Duration.zero,
      home: BlocProvider<ForgeCubit>.value(
        value: cubit,
        child: MobileForgePage(
          isWeb: isWeb,
          thumbnailImage: fakeThumbnail,
          onHome: isWeb ? null : () {},
        ),
      ),
    ),
  );
  await tester.pump();
  return cubit;
}

void _clipboard(WidgetTester tester, String? text) {
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async => call.method == 'Clipboard.getData'
        ? <String, dynamic>{'text': text}
        : null,
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
}

bool _enabled(WidgetTester tester, Key key) => tester
    .widget<ButtonStyleButton>(
      find
          .descendant(
            of: find.byKey(key),
            matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
          )
          .first,
    )
    .enabled;

void main() {
  setUp(TestWidgetsFlutterBinding.ensureInitialized);

  group('FT-108 AC-1 — écran decklist de l\'app (W8)', () {
    for (final brightness in Brightness.values) {
      testWidgets('AC-1 - Composition W8, ${brightness.name}', (tester) async {
        await _pump(tester, _idle, brightness: brightness);

        expect(find.text(deckFlowTitle), findsOneWidget);
        for (final key in [
          MobileKeys.webHeroTitle,
          MobileKeys.webStrokes,
          MobileKeys.webSheet,
          MobileKeys.webMention,
          MobileKeys.webChooseFile,
          MobileKeys.pasteButton,
          MobileKeys.previewCardsButton,
          MobileKeys.forgeButton,
        ]) {
          expect(find.byKey(key), findsOneWidget, reason: '$key');
        }
        expect(find.text(pasteLabel), findsOneWidget);
        expect(find.text('Recto seul'), findsNothing);
        expect(find.byKey(MobileKeys.webTryExample), findsNothing);
        expect(find.text(webTryExampleShortLabel), findsNothing);
        expect(find.textContaining('proxyforge Desktop'), findsNothing);
        expect(find.textContaining('745'), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('FT-108 AC-2 — Coller, Effacer, fichier', () {
    testWidgets('AC-2 - Coller replaces the decklist', (tester) async {
      _clipboard(tester, '4 Lightning Bolt (2ED) 162');
      final cubit = await _pump(tester, _idle);

      await tester.tap(find.byKey(MobileKeys.pasteButton));
      await tester.pump();

      verify(() => cubit.pasteText('4 Lightning Bolt (2ED) 162')).called(1);
    });

    testWidgets('AC-2 - An empty clipboard does nothing', (tester) async {
      _clipboard(tester, '  ');
      final cubit = await _pump(tester, _idle);

      await tester.tap(find.byKey(MobileKeys.pasteButton));
      await tester.pump();

      verifyNever(() => cubit.pasteText(any()));
    });

    testWidgets('AC-2 - Effacer clears the decklist', (tester) async {
      final cubit = await _pump(tester, _pasted);

      await tester.tap(find.byKey(MobileKeys.clearButton));
      await tester.pump();

      verify(() => cubit.pasteText('')).called(1);
    });

    testWidgets('AC-2 - Choisir un fichier… calls pickFile', (tester) async {
      final cubit = await _pump(tester, _idle);

      await tester.tap(find.byKey(MobileKeys.webChooseFile));
      await tester.pump();

      verify(cubit.pickFile).called(1);
    });
  });

  group('FT-108 AC-3 — decklist collée', () {
    testWidgets('AC-3 - Count, unrecognized line, enabled buttons', (
      tester,
    ) async {
      await _pump(tester, _pasted);

      expect(find.byKey(MobileKeys.webCountLine), findsOneWidget);
      expect(find.byKey(MobileKeys.unrecognizedLine), findsOneWidget);
      expect(find.text('Ligne 2 non reconnue'), findsOneWidget);
      expect(_enabled(tester, MobileKeys.forgeButton), isTrue);
      expect(_enabled(tester, MobileKeys.previewCardsButton), isTrue);
    });

    testWidgets('AC-3 - No recognized card: buttons disabled', (tester) async {
      await _pump(tester, _unrecognizedOnly);

      expect(_enabled(tester, MobileKeys.forgeButton), isFalse);
      expect(_enabled(tester, MobileKeys.previewCardsButton), isFalse);
    });
  });

  group('FT-108 AC-4 — Erreur', () {
    testWidgets('AC-4 - Error card under the card, actions', (tester) async {
      final cubit = await _pump(tester, _failed);
      when(cubit.retry).thenAnswer((_) async {});

      expect(find.text('Scryfall injoignable'), findsOneWidget);
      expect(find.byKey(MobileKeys.unrecognizedLine), findsNothing);
      expect(find.byKey(MobileKeys.webHeroTitle), findsOneWidget);

      await tester.ensureVisible(find.byKey(MobileKeys.retryButton));
      await tester.tap(find.byKey(MobileKeys.retryButton));
      verify(cubit.retry).called(1);

      await tester.ensureVisible(find.byKey(MobileKeys.editButton));
      await tester.tap(find.byKey(MobileKeys.editButton));
      await tester.pump();
      final editable = tester.widget<EditableText>(find.byType(EditableText));
      expect(editable.focusNode.hasFocus, isTrue);
    });
  });

  group('FT-108 AC-5 — 375 × 667', () {
    for (final (name, state) in [
      ('vide', _idle),
      ('collée', _pasted),
      ('erreur', _failed),
    ]) {
      testWidgets('AC-5 - No overflow, the page scrolls ($name)', (
        tester,
      ) async {
        await _pump(tester, state, size: _small);
        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(
          find.byKey(MobileKeys.webMention),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        expect(find.byKey(MobileKeys.webMention), findsOneWidget);
      });
    }
  });

  group('FT-108 AC-6 — le web étroit ne change pas', () {
    testWidgets('AC-6 - Web keeps « Essayer un exemple », no Coller', (
      tester,
    ) async {
      await _pump(tester, _pasted, isWeb: true);

      expect(find.byKey(MobileKeys.webTryExample), findsOneWidget);
      expect(find.byKey(MobileKeys.pasteButton), findsNothing);
      expect(find.byKey(MobileKeys.unrecognizedLine), findsNothing);
    });
  });
}
