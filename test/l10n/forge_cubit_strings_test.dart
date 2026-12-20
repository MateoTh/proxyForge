import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/app/app.dart';
import 'package:proxyforge/features/forge/domain/models/display_language.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/l10n/app_strings_en.dart';

import '../support/forge_fakes.dart';

const _deck = '1 Sol Ring (C21) 263';

/// Les détails d'étape d'En cours, écrits par le cubit pendant la forge.
Future<List<String>> _details(ForgeHarness h, ForgeCubit cubit) async {
  await cubit.start();
  cubit.pasteText(_deck);
  await cubit.forge();
  h.pipeline.emitAll(const [
    ParseCompleted(lineCount: 68, cardCount: 71, unrecognized: []),
    ResolveProgress(uniqueCount: 64, batchIndex: 1, batchCount: 1),
    ResolveCompleted(notFound: []),
    DownloadProgress(done: 41, total: 64, cacheHits: 23),
  ]);
  await Future<void>.delayed(Duration.zero);
  return [for (final s in cubit.state.steps.take(3)) s.detail];
}

void main() {
  group('FT-130 L2 (AC-10) — forging step details follow the language', () {
    test('French by default, as before', () async {
      final h = ForgeHarness();
      final cubit = h.build();
      addTearDown(cubit.close);
      expect(cubit.strings.language, DisplayLanguage.fr);
      expect(await _details(h, cubit), [
        '68 lignes, 71 cartes',
        '64 cartes uniques, lot 1/1',
        '41 / 64 images (23 depuis le cache)',
      ]);
    });

    test('in English once the app is in English', () async {
      final h = ForgeHarness();
      final cubit = h.build()..strings = const AppStringsEn();
      addTearDown(cubit.close);
      expect(await _details(h, cubit), [
        '68 lines, 71 cards',
        '64 unique cards, batch 1/1',
        '41 / 64 images (23 from the cache)',
      ]);
    });

    testWidgets('the app gives the cubit the language shown', (tester) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.localesTestValue = const [Locale('en', 'US')];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      final cubit = ForgeHarness().build();
      addTearDown(cubit.close);
      await tester.pumpWidget(ProxyforgeApp(cubit: cubit));
      await tester.pump();
      expect(cubit.strings.language, DisplayLanguage.en);

      cubit.setDisplayLanguage(DisplayLanguage.fr);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(cubit.strings.language, DisplayLanguage.fr);
      expect(cubit.state.phase, ForgePhase.idle);
    });
  });
}
