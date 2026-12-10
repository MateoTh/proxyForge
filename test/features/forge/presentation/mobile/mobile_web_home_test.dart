import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/forge_failure.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/formats.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_formats.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_keys.dart';
import 'package:proxyforge/features/forge/presentation/mobile/screens/mobile_home_screen.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/mobile/widgets/mobile_buttons.dart';
import 'package:proxyforge/features/forge/presentation/web/web_formats.dart';

import '../../../../support/forge_fakes.dart';
import '../../../../support/web_home_support.dart';

/// FT-089 AC-7 : l'accueil des écrans mobiles quand ils tournent dans un
/// navigateur étroit (A2, A2b, A3 · tél., A4 · tél.) ; natif inchangé.
void main() {
  setUpAll(loadBundledFonts);

  Future<({ForgeCubit cubit, ThumbLog thumbs})> pumpPhone(
    WidgetTester tester, {
    bool isWeb = true,
    String? text,
    double width = 390,
    ForgeState Function(ForgeState)? state,
  }) async {
    tester.view.physicalSize = Size(width, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final cubit = ForgeHarness().build();
    addTearDown(cubit.close);
    await cubit.start();
    final thumbs = ThumbLog();
    await tester.pumpWidget(
      MaterialApp(
        theme: forgeTheme(Brightness.light),
        home: BlocProvider<ForgeCubit>.value(
          value: cubit,
          child: MobileForgePage(thumbnailImage: thumbs.call, isWeb: isWeb),
        ),
      ),
    );
    if (text != null) cubit.pasteText(text);
    if (state != null) cubit.emit(state(cubit.state));
    await tester.pump(Duration.zero);
    return (cubit: cubit, thumbs: thumbs);
  }

  bool fieldInside(WidgetTester tester) {
    final r = tester.getRect(find.byKey(MobileKeys.decklistField));
    return r.top >= 0 && r.bottom <= 844 + 0.5;
  }

  // FT-108 : plus de note upscale, ni sur le web ni dans l'app.
  Finder upscaleNote() => find.textContaining('745', findRichText: true);

  // FT-105 (W8) : accroche, carte decklist, boutons 48, planche en décor ;
  // plus de décor à cartes, de « Comment ça marche » ni de vignettes.
  group('FT-089 AC-7 — accueil téléphone sur le web', () {
    testWidgets('AC-7 - First visit', (tester) async {
      final phone = await pumpPhone(tester);

      final screen = tester.widget<MobileHomeScreen>(
        find.byType(MobileHomeScreen),
      );
      expect(screen.isWeb, isTrue);
      expect(screen.thumbnailImage, isNotNull);

      expect(find.byKey(MobileKeys.webHeroTitle), findsOneWidget);
      expect(find.text(webHeroLine), findsOneWidget);
      expect(find.byKey(MobileKeys.webTryExample), findsOneWidget);
      expect(find.byKey(MobileKeys.webMention), findsOneWidget);
      expect(find.text(webMentionShort), findsOneWidget);
      expect(upscaleNote(), findsNothing);

      expect(
        tester
            .widget<MobilePrimaryButton>(find.byKey(MobileKeys.forgeButton))
            .onPressed,
        isNull,
      );
      // QA : les traits ne captent ni les touches ni la sémantique.
      final strokes = find.byKey(MobileKeys.webStrokes);
      expect(
        find.ancestor(of: strokes, matching: find.byType(IgnorePointer)),
        findsWidgets,
      );
      expect(
        find.ancestor(of: strokes, matching: find.byType(ExcludeSemantics)),
        findsWidgets,
      );
      await tester.tap(find.byKey(MobileKeys.forgeButton), warnIfMissed: false);
      await tester.pump();
      expect(phone.cubit.state.phase, ForgePhase.idle);

      expect(fieldInside(tester), isTrue);
      expect(tester.takeException(), isNull);

      // La planche : images fixes de l'exemple, aucune requête à l'API.
      expect(
        phone.thumbs.urls.toSet(),
        containsAll(webShowcaseSheet.map((c) => c.image).toSet()),
      );
      expect(
        phone.thumbs.urls.where((u) => u.host == 'api.scryfall.com'),
        isEmpty,
      );
    });

    testWidgets('AC-7 - Ready', (tester) async {
      await pumpPhone(tester, text: '4 Lightning Bolt (2ED) 162');
      await tester.pump(const Duration(seconds: 1));

      expect(find.byKey(MobileKeys.webHeroTitle), findsOneWidget);
      expect(find.byKey(MobileKeys.webCountLine), findsOneWidget);
      expect(find.text('1 ligne, 4 cartes reconnues'), findsOneWidget);
      expect(find.byKey(MobileKeys.webMention), findsOneWidget);

      final preview = tester.getRect(find.byKey(MobileKeys.previewCardsButton));
      final forge = tester.getRect(find.byKey(MobileKeys.forgeButton));
      expect(preview.bottom, lessThanOrEqualTo(forge.top));
      expect(preview.height, 48);
      expect(find.text(changeArtworksLabel), findsOneWidget);
      expect(find.text(visualizeCardsLabel), findsNothing);

      expect(fieldInside(tester), isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('AC-7 - Ready with the example fits too', (tester) async {
      await pumpPhone(tester, text: webExampleDecklist);
      await tester.pump(const Duration(seconds: 1));
      expect(fieldInside(tester), isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('AC-7 - Typing the first character keeps the focus', (
      tester,
    ) async {
      await pumpPhone(tester);
      final field = find.descendant(
        of: find.byKey(MobileKeys.decklistField),
        matching: find.byType(EditableText),
      );
      await tester.tap(field);
      await tester.pump();
      final editable = tester.state<EditableTextState>(field);
      expect(editable.widget.focusNode.hasFocus, isTrue);

      await tester.enterText(field, '1');
      await tester.pump();

      expect(find.byKey(MobileKeys.webCountLine), findsOneWidget);
      expect(tester.state<EditableTextState>(field), same(editable));
      expect(editable.widget.focusNode.hasFocus, isTrue);
    });

    testWidgets('AC-7 - Example and « Effacer »', (tester) async {
      final phone = await pumpPhone(tester, text: webExampleDecklist);

      expect(find.byKey(MobileKeys.webExampleStrip), findsOneWidget);
      expect(find.text(webExampleLoadedMobile), findsOneWidget);

      await tester.tap(find.byKey(MobileKeys.webClearExample));
      await tester.pump();

      expect(phone.cubit.state.input.text, isNull);
      expect(find.byKey(MobileKeys.webExampleStrip), findsNothing);
    });

    testWidgets('AC-7 - Failed phase', (tester) async {
      await pumpPhone(
        tester,
        text: 'bonjour',
        state: (s) => s.copyWith(
          phase: ForgePhase.failed,
          failure: const NoCardRecognized(lineCount: 1),
        ),
      );

      expect(find.byKey(MobileKeys.editButton), findsOneWidget);
      expect(upscaleNote(), findsNothing);
      await tester.scrollUntilVisible(
        find.byKey(MobileKeys.webMention),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byKey(MobileKeys.webMention), findsOneWidget);
    });

    testWidgets('AC-7 - A narrow phone does not overflow', (tester) async {
      await pumpPhone(tester, width: 360);
      expect(find.byKey(MobileKeys.webHeroTitle), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('AC-7 - Native mobile: W8 without upscale note', (
      tester,
    ) async {
      await pumpPhone(tester, isWeb: false);

      // FT-108 : W8 dans l'app, sans note upscale ; « Changer les artworks ».
      expect(upscaleNote(), findsNothing);
      final preview = tester.getRect(find.byKey(MobileKeys.previewCardsButton));
      final forge = tester.getRect(find.byKey(MobileKeys.forgeButton));
      expect(preview.bottom, lessThanOrEqualTo(forge.top));
      expect(find.text(changeArtworksLabel), findsOneWidget);

      // FT-108 : la composition W8, avec « Coller » au lieu de l'exemple.
      for (final key in [
        MobileKeys.webHeroTitle,
        MobileKeys.webMention,
        MobileKeys.webSheet,
        MobileKeys.webStrokes,
        MobileKeys.pasteButton,
      ]) {
        expect(find.byKey(key), findsOneWidget, reason: '$key');
      }
      expect(find.byKey(MobileKeys.webTryExample), findsNothing);
      expect(find.byKey(MobileKeys.webCountLine), findsNothing);
      expect(
        tester.widget<MobileHomeScreen>(find.byType(MobileHomeScreen)).isWeb,
        isFalse,
      );
    });

    testWidgets('AC-7 - Native mobile: count line and Effacer with a '
        'decklist', (tester) async {
      await pumpPhone(tester, isWeb: false, text: '1 Sol Ring (C21) 263');

      expect(find.byKey(MobileKeys.webCountLine), findsOneWidget);
      expect(find.byKey(MobileKeys.clearButton), findsOneWidget);
      expect(find.text(changeArtworksLabel), findsOneWidget);
    });
  });
}
