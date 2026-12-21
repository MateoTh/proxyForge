import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/presentation/widgets/settings_groups.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/formats.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/web/web_formats.dart';
import 'package:proxyforge/features/forge/presentation/widgets/done_view.dart';
import 'package:proxyforge/features/forge/presentation/widgets/preview_view.dart';
import 'package:proxyforge/features/forge/presentation/widgets/running_view.dart';

import '../../../../support/forge_fakes.dart';
import '../../../../support/web_home_support.dart';

/// FT-106 : forge, résultat et réglages web (maquette page 7, W5 à W7) ;
/// l'Aperçu web est celui du desktop.
void main() {
  setUpAll(() async {
    registerFallbackValue(<DeckEntry>[]);
    await loadBundledFonts();
  });

  StepProgress step(ForgeStep s, StepStatus status, [String detail = '']) =>
      StepProgress(step: s, status: status, detail: detail);

  ForgeState running(ForgeState s) => s.copyWith(
    phase: ForgePhase.running,
    input: const PastedDecklist('1 Sol Ring (C21) 263'),
    summary: const RunSummary(lineCount: 19, cardCount: 23),
    warnings: const ForgeWarnings(
      notFound: [NotFoundCard(name: 'Carte absente')],
    ),
    steps: [
      step(ForgeStep.parse, StepStatus.done, '19 lignes, 23 cartes'),
      step(ForgeStep.resolve, StepStatus.done),
      step(ForgeStep.download, StepStatus.active),
      step(ForgeStep.pdf, StepStatus.todo),
    ],
    run: RunProgress(
      images: [
        for (var i = 0; i < 19; i++)
          RunImage(name: 'Carte $i', path: i < 11 ? '/c/$i.jpg' : null),
      ],
      done: 11,
      total: 19,
      fraction: 11 / 19,
      found: 18,
      imageCount: 19,
    ),
  );

  const pdf = PdfOutcome(
    path: '/out/deck-test.pdf',
    pageCount: 3,
    bytes: 8000000,
    paper: 'A4',
    duplexPages: 0,
  );

  ForgeState Function(ForgeState) done({
    List<PdfOutcome> pdfs = const [pdf],
    Duplex duplex = Duplex.longEdge,
  }) =>
      (s) => s.copyWith(
        phase: ForgePhase.done,
        input: const PastedDecklist('1 Sol Ring (C21) 263'),
        summary: const RunSummary(lineCount: 19, cardCount: 23),
        settings: s.settings.copyWith(
          print: s.settings.print.copyWith(duplex: duplex),
        ),
        outcome: ForgeOutcome(pdfs: pdfs),
      );

  ForgeState preview(ForgeState s) => s.copyWith(
    phase: ForgePhase.preview,
    preview: PreviewState(
      summary: const RunSummary(lineCount: 1, cardCount: 1),
      cards: [
        PreviewCard(
          key: const CardKey('c21-263'),
          originalKey: const CardKey('c21-263'),
          name: 'Sol Ring',
          set: 'c21',
          number: '263',
          qty: 1,
          dfc: false,
          thumbnailUrl: Uri.parse('https://c/normal/c21-263.jpg'),
          identity: 'O-c21-263',
          lang: CardLanguage.en,
          large: [
            CardFace(
              side: FaceSide.front,
              imageUrl: Uri.parse('https://cards.scryfall.io/png/c21.png'),
            ),
          ],
        ),
      ],
    ),
  );

  Future<({ForgeCubit cubit, ForgeHarness h})> pumpWeb(
    WidgetTester tester, {
    bool isWeb = true,
    ForgeState Function(ForgeState)? state,
  }) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final h = ForgeHarness();
    final cubit = h.build();
    addTearDown(cubit.close);
    await cubit.start();
    cubit.setPaper(PaperSize.a4);
    await tester.pumpWidget(
      MaterialApp(
        theme: forgeTheme(Brightness.light),
        home: BlocProvider<ForgeCubit>.value(
          value: cubit,
          child: ForgePage(isWeb: isWeb, thumbnailImage: ThumbLog().call),
        ),
      ),
    );
    if (state != null) cubit.emit(state(cubit.state));
    await tester.pump(Duration.zero);
    return (cubit: cubit, h: h);
  }

  Finder inKey(Key key, String text) => find.descendant(
    of: find.byKey(key),
    matching: find.text(text, findRichText: true),
  );

  test('FT-106 — copy', () {
    expect(
      webRunNote,
      'Gardez cet onglet ouvert : tout se passe dans votre navigateur.',
    );
    expect(webDownloadPdfLabel(1), 'Télécharger le PDF');
    expect(webDownloadPdfLabel(2), 'Télécharger les PDF');
    expect(webOpenInTabLabel, 'Ouvrir dans un onglet');
    expect(webPrintReminderLead + webPrintReminderStrong, 'Imprimez à 100 %');
    expect(
      webPrintReminderTail(Duplex.longEdge),
      ', sans mise à l’échelle ; recto-verso sur le bord long. Premier '
      'tirage ? Imprimez d’abord la planche de calibrage (Réglages).',
    );
    expect(
      webPrintReminderTail(Duplex.shortEdge),
      contains('; recto-verso sur le bord court.'),
    );
    expect(
      webPrintReminderTail(Duplex.off),
      ', sans mise à l’échelle. Premier tirage ? Imprimez d’abord la '
      'planche de calibrage (Réglages).',
    );
    expect(webBrowserTabLabel, 'Ce navigateur');
    expect(webImagesTitle, 'Images');
    expect(webImagesKept, 'Gardées le temps de la visite');
    expect(webCacheLine(19, 14000000), '19 images · ${formatBytes(14000000)}');
    expect(webSettingsKeptTitle, 'Réglages');
    expect(
      webSettingsKept,
      'Vos réglages et vos designs perso sont gardés dans ce navigateur. '
      'Rien n’est envoyé ailleurs : seul Scryfall est contacté.',
    );
    expect(webOnWebTitle, 'Sur le web');
    expect(
      webOnWebNote,
      'Pas d’upscale ni de dossier de sortie : les cartes sont imprimées en '
      '745 × 1040 et le PDF se télécharge. L’upscale ×2 à ×4 se fait sur '
      'proxyforge Desktop.',
    );
  });

  group('FT-106 AC-1 — W5 En cours', () {
    testWidgets('AC-1 - Running view, four steps, tab note, strokes', (
      tester,
    ) async {
      await pumpWeb(tester, state: running);

      final view = find.byType(RunningView);
      expect(view, findsOneWidget);
      final r = tester.getRect(view);
      expect(r.width, 1000);
      expect(r.left, 140);
      expect(tester.getRect(find.byKey(ForgeKeys.runLeft)).left, 160);

      expect(inKey(ForgeKeys.runCounter, '11 / 19'), findsOneWidget);
      expect(inKey(ForgeKeys.runCounter, 'images'), findsOneWidget);
      expect(inKey(ForgeKeys.runStep(ForgeStep.parse), '01'), findsOneWidget);
      expect(inKey(ForgeKeys.runStep(ForgeStep.pdf), '04'), findsOneWidget);
      expect(find.text('05'), findsNothing);
      expect(
        inKey(ForgeKeys.runStep(ForgeStep.download), '11 / 19 images'),
        findsOneWidget,
      );
      expect(inKey(ForgeKeys.webRunNote, webRunNote), findsOneWidget);
      expect(find.byKey(ForgeKeys.cancelButton), findsOneWidget);
      expect(find.byKey(ForgeKeys.webStrokes), findsOneWidget);
      expect(find.text('Decklist collée'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('AC-1 - Desktop keeps its numbering and file line', (
      tester,
    ) async {
      await pumpWeb(tester, isWeb: false, state: running);
      expect(inKey(ForgeKeys.runStep(ForgeStep.pdf), '05'), findsOneWidget);
      expect(find.byKey(ForgeKeys.webRunNote), findsNothing);
    });
  });

  group('FT-106 AC-2 — W6 Terminé', () {
    testWidgets('AC-2 - Done view, download, open in a tab, reminder', (
      tester,
    ) async {
      final web = await pumpWeb(tester, state: done());

      final view = find.byType(DoneView);
      expect(view, findsOneWidget);
      final r = tester.getRect(view);
      expect(r.width, 1000);
      expect(r.left, 140);
      expect(find.text(doneStatusLabel), findsOneWidget);
      expect(find.text('3 planches'), findsOneWidget);
      expect(inKey(ForgeKeys.revealAll, 'Télécharger le PDF'), findsOneWidget);
      expect(inKey(ForgeKeys.webOpenInTab, webOpenInTabLabel), findsOneWidget);
      expect(find.byKey(ForgeKeys.newDecklist), findsOneWidget);
      expect(find.textContaining('Révéler'), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(ForgeKeys.webPrintReminder),
          matching: find.textContaining('bord long', findRichText: true),
        ),
        findsOneWidget,
      );
      expect(find.byKey(ForgeKeys.webStrokes), findsOneWidget);

      await tester.tap(find.byKey(ForgeKeys.revealAll));
      await tester.pump();
      verify(() => web.h.revealer.reveal('/out/deck-test.pdf')).called(1);
      await tester.tap(find.byKey(ForgeKeys.webOpenInTab));
      await tester.pump();
      verify(() => web.h.revealer.open('/out/deck-test.pdf')).called(1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('AC-2 - Recto only: no duplex in the reminder', (tester) async {
      await pumpWeb(tester, state: done(duplex: Duplex.off));
      expect(
        find.descendant(
          of: find.byKey(ForgeKeys.webPrintReminder),
          matching: find.textContaining('recto-verso', findRichText: true),
        ),
        findsNothing,
      );
    });

    testWidgets('AC-2 - Two PDFs: « Télécharger les PDF »', (tester) async {
      await pumpWeb(
        tester,
        state: done(
          pdfs: const [
            pdf,
            PdfOutcome(
              path: '/out/deck-test-recto.pdf',
              pageCount: 1,
              bytes: 2000000,
              paper: 'A4',
              duplexPages: 0,
            ),
          ],
        ),
      );
      expect(inKey(ForgeKeys.revealAll, 'Télécharger les PDF'), findsOneWidget);
    });

    testWidgets('AC-2 - Desktop keeps « Révéler »', (tester) async {
      await pumpWeb(tester, isWeb: false, state: done());
      expect(find.byKey(ForgeKeys.webOpenInTab), findsNothing);
      expect(find.byKey(ForgeKeys.webPrintReminder), findsNothing);
      expect(find.textContaining('Révéler'), findsOneWidget);
    });
  });

  group('FT-106 AC-3 — W7 Réglages « Ce navigateur »', () {
    // FT-132 : les groupes remplacent les onglets ; le calibrage passe dans
    // « Recto-verso et dos », les licences dans « À propos » (E4, E12).
    testWidgets('AC-3 - Groups: Cartes without upscale, Ce navigateur', (
      tester,
    ) async {
      final web = await pumpWeb(tester);
      web.cubit.openSettings();
      await tester.pump(Duration.zero);

      expect(
        inKey(ForgeKeys.settingsGroup(SettingsGroup.files), 'Ce navigateur'),
        findsOneWidget,
      );
      expect(find.text('Installation'), findsNothing);
      expect(find.text('Fichiers et moteur'), findsNothing);

      await tester.tap(
        find.byKey(ForgeKeys.settingsGroup(SettingsGroup.cards)),
      );
      await tester.pump(Duration.zero);
      expect(find.byKey(ForgeKeys.illustrationUpscale), findsNothing);

      await tester.tap(
        find.byKey(ForgeKeys.settingsGroup(SettingsGroup.files)),
      );
      await tester.pump(Duration.zero);
      expect(find.text(webImagesTitle), findsOneWidget);
      expect(find.text(webImagesKept), findsOneWidget);
      final cache = web.cubit.state.cache!;
      expect(
        find.text(webCacheLine(cache.imageCount, cache.bytes)),
        findsOneWidget,
      );
      expect(find.text('Vider le cache'), findsOneWidget);
      expect(find.text(webSettingsKept), findsOneWidget);
      expect(find.text(webOnWebTitle), findsOneWidget);
      expect(find.text(webOnWebNote), findsOneWidget);
      expect(find.byKey(ForgeKeys.calibrationButton), findsNothing);
      expect(find.text('Licences'), findsNothing);
      expect(find.text('Dossier de sortie'), findsNothing);
      expect(find.text('Moteur d’upscale'), findsNothing);

      await tester.tap(
        find.byKey(ForgeKeys.settingsGroup(SettingsGroup.duplex)),
      );
      await tester.pump(Duration.zero);
      expect(find.byKey(ForgeKeys.calibrationButton), findsOneWidget);
      await tester.tap(
        find.byKey(ForgeKeys.settingsGroup(SettingsGroup.about)),
      );
      await tester.pump(Duration.zero);
      expect(find.text('Licences'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('AC-3 - Desktop keeps « Fichiers et moteur »', (tester) async {
      final app = await pumpWeb(tester, isWeb: false);
      app.cubit.openSettings();
      await tester.pump(Duration.zero);
      expect(find.text('Fichiers et moteur'), findsOneWidget);
      expect(find.text(webBrowserTabLabel), findsNothing);
    });
  });

  group('FT-106 AC-4 — Aperçu web', () {
    testWidgets('AC-4 - The web preview is the desktop one', (tester) async {
      await pumpWeb(tester, state: preview);
      expect(find.byType(PreviewView), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
