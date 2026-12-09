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
import 'package:proxyforge/features/forge/presentation/web/web_card_tile.dart';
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

  Finder upscaleNote() =>
      find.textContaining(mobileUpscaleNoteSize, findRichText: true);

  group('FT-089 AC-7 — accueil téléphone sur le web', () {
    testWidgets('AC-7 - First visit', (tester) async {
      final phone = await pumpPhone(tester);

      final screen = tester.widget<MobileHomeScreen>(
        find.byType(MobileHomeScreen),
      );
      expect(screen.isWeb, isTrue);
      expect(screen.thumbnailImage, isNotNull);

      expect(find.byKey(MobileKeys.webHero), findsOneWidget);
      expect(find.text(webHeroTitle), findsOneWidget);
      expect(find.text(webHeroLineMobile), findsOneWidget);
      expect(find.byKey(MobileKeys.webTryExample), findsOneWidget);
      expect(find.byKey(MobileKeys.webHowRow), findsOneWidget);
      expect(find.text(webHowStepsValue), findsOneWidget);
      expect(find.byKey(MobileKeys.webMention), findsOneWidget);
      expect(find.text(webMentionShort), findsOneWidget);
      expect(upscaleNote(), findsNothing);
      expect(find.byKey(MobileKeys.webThumbs), findsNothing);

      expect(find.byKey(MobileKeys.forgeButton), findsOneWidget);
      expect(find.byKey(MobileKeys.previewCardsButton), findsNothing);
      // QA : désactivé (le Cubit refuserait de toute façon).
      expect(
        tester
            .widget<MobilePrimaryButton>(find.byKey(MobileKeys.forgeButton))
            .onPressed,
        isNull,
      );
      // QA : le décor ne capte ni les touches ni la sémantique.
      final hero = find.byKey(MobileKeys.webHero);
      expect(
        find.ancestor(of: hero, matching: find.byType(IgnorePointer)),
        findsWidgets,
      );
      expect(
        find.ancestor(of: hero, matching: find.byType(ExcludeSemantics)),
        findsWidgets,
      );
      await tester.tap(find.byKey(MobileKeys.forgeButton), warnIfMissed: false);
      await tester.pump();
      expect(phone.cubit.state.phase, ForgePhase.idle);

      expect(fieldInside(tester), isTrue);
      expect(tester.takeException(), isNull);

      // Le décor : images fixes, aucune requête à l'API.
      expect(
        phone.thumbs.urls.toSet(),
        containsAll(webShowcaseMobile.map((c) => c.image)),
      );
      expect(
        phone.thumbs.urls.where((u) => u.host == 'api.scryfall.com'),
        isEmpty,
      );
    });

    testWidgets(
      'AC-7 - « Comment ça marche » opens the sheet, its button loads the '
      'example',
      (tester) async {
        final phone = await pumpPhone(tester);

        await tester.tap(find.byKey(MobileKeys.webHowRow));
        await tester.pumpAndSettle();

        expect(find.byKey(MobileKeys.webHowSheet), findsOneWidget);
        for (final (title, _) in webSteps) {
          expect(find.text(title), findsOneWidget, reason: title);
        }
        expect(find.text(webDeliverablesTitle), findsOneWidget);
        for (final d in webDeliverables) {
          expect(find.text(d), findsOneWidget, reason: d);
        }

        await tester.tap(find.byKey(MobileKeys.webHowSheetTry));
        await tester.pumpAndSettle();

        expect(find.byKey(MobileKeys.webHowSheet), findsNothing);
        expect(phone.cubit.state.input.text, webExampleDecklist);
      },
    );

    testWidgets('AC-7 - Ready', (tester) async {
      await pumpPhone(tester, text: '4 Lightning Bolt (2ED) 162');
      await tester.pump(const Duration(seconds: 1));

      expect(find.byKey(MobileKeys.webHero), findsNothing);
      expect(find.text(webHeroTitle), findsNothing);
      expect(find.byKey(MobileKeys.webTryExample), findsNothing);
      expect(find.byKey(MobileKeys.webHowRow), findsNothing);
      expect(find.byKey(MobileKeys.webCountLine), findsOneWidget);
      expect(find.text('1 ligne, 4 cartes reconnues'), findsOneWidget);
      expect(find.byKey(MobileKeys.webThumbs), findsOneWidget);
      expect(find.text(webYourCardsMobileTitle), findsOneWidget);
      expect(find.text('4 cartes'), findsOneWidget);
      expect(find.byKey(MobileKeys.webMention), findsOneWidget);

      final preview = tester.getRect(find.byKey(MobileKeys.previewCardsButton));
      final forge = tester.getRect(find.byKey(MobileKeys.forgeButton));
      expect(preview.top, moreOrLessEquals(forge.top, epsilon: 0.5));
      expect(preview.right, lessThan(forge.left));
      expect(preview.height, 48);
      expect(find.text(webPreviewCardsLabel), findsOneWidget);
      expect(find.text(visualizeCardsLabel), findsNothing);

      expect(fieldInside(tester), isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('AC-7 - At most 5 thumbnails', (tester) async {
      await pumpPhone(tester, text: webExampleDecklist);
      await tester.pump(const Duration(seconds: 1));
      expect(
        find.descendant(
          of: find.byKey(MobileKeys.webThumbs),
          matching: find.byType(WebCardTile),
        ),
        findsNWidgets(5),
        reason: "l'exemple a 8 entrées",
      );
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

      expect(find.byKey(MobileKeys.webHero), findsNothing);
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
      expect(find.byKey(MobileKeys.webHero), findsOneWidget);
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
      expect(find.byKey(MobileKeys.webHero), findsNothing);
      expect(find.byKey(MobileKeys.webTryExample), findsNothing);
      expect(find.byKey(MobileKeys.webHowRow), findsNothing);
      expect(find.byKey(MobileKeys.webThumbs), findsNothing);
      expect(upscaleNote(), findsNothing);
      expect(find.byKey(MobileKeys.webMention), findsOneWidget);
    });

    testWidgets('AC-7 - A narrow phone shrinks the title', (tester) async {
      await pumpPhone(tester, width: 360);

      final title = tester.getRect(
        find.ancestor(
          of: find.text(webHeroTitle),
          matching: find.byKey(MobileKeys.webHeroTitle),
        ),
      );
      expect(title.width, 198);
      expect(tester.takeException(), isNull);
    });

    testWidgets('AC-7 - Native mobile is unchanged', (tester) async {
      await pumpPhone(tester, isWeb: false);

      // FT-101 (MB2) : note d'un seul tenant, « Changer les artworks ».
      expect(find.text(mobileUpscaleNote), findsOneWidget);
      final preview = tester.getRect(find.byKey(MobileKeys.previewCardsButton));
      final forge = tester.getRect(find.byKey(MobileKeys.forgeButton));
      expect(preview.bottom, lessThanOrEqualTo(forge.top));
      expect(find.text(changeArtworksLabel), findsOneWidget);

      for (final key in [
        MobileKeys.webHero,
        MobileKeys.webTryExample,
        MobileKeys.webHowRow,
        MobileKeys.webMention,
        MobileKeys.webThumbs,
        MobileKeys.webCountLine,
      ]) {
        expect(find.byKey(key), findsNothing, reason: '$key');
      }
      expect(
        tester.widget<MobileHomeScreen>(find.byType(MobileHomeScreen)).isWeb,
        isFalse,
      );
    });

    testWidgets('AC-7 - Native mobile keeps its field and footer with a '
        'decklist', (tester) async {
      await pumpPhone(tester, isWeb: false, text: '1 Sol Ring (C21) 263');

      expect(find.byKey(MobileKeys.webCountLine), findsNothing);
      expect(find.byKey(MobileKeys.webThumbs), findsNothing);
      expect(find.text(changeArtworksLabel), findsOneWidget);
    });
  });
}
