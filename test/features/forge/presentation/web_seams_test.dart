import 'dart:typed_data';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/app/web_drop_resolver.dart';
import 'package:proxyforge/app/web_thumbnail.dart';
import 'package:proxyforge/features/forge/data/web/virtual_files.dart';
import 'package:proxyforge/features/forge/domain/models/engine_status.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/decklist_parse_result.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/presentation/widgets/engine_indicator.dart';
import 'package:proxyforge/features/forge/presentation/widgets/warnings_panel.dart';
import 'package:proxyforge/features/forge/domain/models/pdf_document.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/formats.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/brand.dart';
import 'package:proxyforge/features/forge/presentation/widgets/design_tiles.dart';
import 'package:proxyforge/features/forge/presentation/widgets/success_banner.dart';

import '../../../support/forge_fakes.dart';
import '../../../support/images.dart';
import '../../../support/web_fakes.dart';

const _windowSize = Size(960, 680 + BrandBar.height);

/// Fichier déposé tel que le donne un navigateur : un nom et des octets,
/// le chemin n'étant qu'une URL `blob:`. En VM, `XFile` ignore `name` et le
/// déduit du chemin : la doublure rend le comportement du web.
class _BrowserDrop extends DropItemFile {
  _BrowserDrop(this._name, [List<int> bytes = const []])
    : _bytes = Uint8List.fromList(bytes),
      super('blob:http://localhost/1234');

  final String _name;
  final Uint8List _bytes;

  @override
  String get name => _name;

  @override
  Future<Uint8List> readAsBytes() async => _bytes;
}

DropDoneDetails _drop(DropItem file) => DropDoneDetails(
  files: [file],
  localPosition: Offset.zero,
  globalPosition: Offset.zero,
);

/// EN-005 AC-7 / AC-8 : ce que l'interface desktop doit savoir faire pour
/// tourner dans un navigateur (images locales en mémoire, dépôt par octets,
/// polices, libellés).
void main() {
  group('EN-005 AC-7 — images locales', () {
    test(
      'AC-7 - A local design thumbnail is read from virtual files',
      () async {
        final files = await VirtualFiles.open(MemoryBlobs());
        await files.write('/support/designs/a.png', kTransparentImage);
        final thumbnail = webThumbnail(files);

        final local = thumbnail(Uri.file('/support/designs/a.png'));
        expect(local, isA<MemoryImage>());
        expect(
          identical(
            (local as MemoryImage).bytes,
            files.read('/support/designs/a.png'),
          ),
          isTrue,
        );

        final remote = thumbnail(Uri.parse('https://cards.scryfall.io/a.png'));
        expect(remote, isA<NetworkImage>());
      },
    );

    testWidgets('AC-7 - The custom back goes through the page thumbnails', (
      tester,
    ) async {
      tester.view.physicalSize = _windowSize;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final seen = <Uri>[];
      ImageProvider record(Uri url) {
        seen.add(url);
        return MemoryImage(kTransparentImage);
      }

      final h = ForgeHarness();
      when(() => h.pathPicker.pickImage())
          .thenAnswer((_) async => '/support/picked/1-dos.jpg');
      final cubit = h.build();
      await cubit.start();
      await tester.pumpWidget(
        MaterialApp(
          theme: forgeTheme(Brightness.light),
          home: BlocProvider<ForgeCubit>.value(
            value: cubit,
            child: ForgePage(thumbnailImage: record),
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.text('Réglages…'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(ForgeKeys.backImageButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ForgeKeys.backImageButton));
      await tester.pumpAndSettle();

      expect(seen, contains(Uri.file('/support/picked/1-dos.jpg')));
      expect(
        find.byWidgetPredicate((w) => w is Image && w.image is FileImage),
        findsNothing,
      );
    });
  });

  group('EN-005 AC-7 — dépôt d\'une image de design', () {
    Future<List<String>> pumpTarget(
      WidgetTester tester, {
      DroppedFileResolver? resolve,
      required DropItem file,
    }) async {
      final images = <String>[];
      final target = DesignDropTarget(
        dropKey: const Key('drop'),
        onImage: images.add,
        overlay: (_) => const SizedBox(),
        child: const SizedBox(width: 100, height: 100),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: forgeTheme(Brightness.light),
          home: resolve == null
              ? target
              : DroppedFileScope(resolve: resolve, child: target),
        ),
      );
      tester.widget<DropTarget>(find.byKey(const Key('drop'))).onDragDone!(
        _drop(file),
      );
      await tester.pumpAndSettle();
      return images;
    }

    testWidgets('AC-7 - Dropping a design image without a file path', (
      tester,
    ) async {
      final resolved = <DropItem>[];
      final images = await pumpTarget(
        tester,
        resolve: (file) async {
          resolved.add(file);
          return '/support/picked/9-art.jpg';
        },
        file: _BrowserDrop('art.jpg'),
      );
      expect(resolved.single.name, 'art.jpg');
      expect(images, ['/support/picked/9-art.jpg']);
    });

    testWidgets('AC-7 - The extension is read from the file name', (
      tester,
    ) async {
      final images = await pumpTarget(
        tester,
        resolve: (_) async => fail('a .txt is not a design image'),
        file: _BrowserDrop('deck.txt'),
      );
      expect(images, isEmpty);
    });

    testWidgets('AC-7 - Without a scope, the desktop keeps the file path', (
      tester,
    ) async {
      final images = await pumpTarget(
        tester,
        file: DropItemFile('/u/bolt-alter.png'),
      );
      expect(images, ['/u/bolt-alter.png']);
    });

    test('AC-7 - The web resolver writes the dropped bytes', () async {
      final files = await VirtualFiles.open(MemoryBlobs());
      final resolve = webDropResolver(
        files,
        clock: () => DateTime.fromMillisecondsSinceEpoch(1765190000000),
      );
      final path = await resolve(_BrowserDrop('art.jpg', [1, 2, 3]));
      expect(path, '/support/picked/1765190000000/art.jpg');
      expect(files.read(path!), [1, 2, 3]);
    });
  });

  group('EN-005 AC-7 — polices', () {
    test('AC-7 - The web uses the bundled mono font', () {
      // FT-091 : Martian Mono embarquée sur toutes les plateformes
      // (forgeMonoFamilyFor supprimé).
      expect(forgeMonoFamily, 'Martian Mono');
      expect(forgeFontFamily, 'Archivo');
    });
  });

  group('EN-005 AC-8 — libellés', () {
    test('AC-8 - revealLabel reads « Télécharger » on the web', () {
      for (final platform in TargetPlatform.values) {
        expect(revealLabel(platform, isWeb: true), 'Télécharger');
      }
      expect(revealLabel(TargetPlatform.macOS), 'Révéler dans le Finder');
      expect(revealLabel(TargetPlatform.windows), 'Révéler dans l’Explorateur');
    });

    const zip = ZipOutcome(
      path: '/out/deck-test.zip',
      fileCount: 71,
      bytes: 412000000,
    );
    const pdf = PdfOutcome(
      path: '/out/deck-test.pdf',
      pageCount: 8,
      bytes: 52000000,
      paper: 'A3',
      duplexPages: 8,
    );
    const twoPdfs = [
      PdfOutcome(
        path: '/out/deck-test-recto-verso.pdf',
        pageCount: 4,
        bytes: 30000000,
        paper: 'A3',
        duplexPages: 4,
        kind: PdfDocumentKind.duplex,
      ),
      PdfOutcome(
        path: '/out/deck-test-recto.pdf',
        pageCount: 3,
        bytes: 22000000,
        paper: 'A3',
        duplexPages: 0,
        kind: PdfDocumentKind.simplex,
      ),
    ];

    for (final (name, outcome) in [
      ('ZIP + PDF', const ForgeOutcome(zip: zip, pdfs: [pdf])),
      ('ZIP only', const ForgeOutcome(zip: zip)),
      ('PDF only', const ForgeOutcome(pdfs: [pdf])),
      ('two PDFs', const ForgeOutcome(pdfs: twoPdfs)),
      ('ZIP + two PDFs', const ForgeOutcome(zip: zip, pdfs: twoPdfs)),
    ]) {
      testWidgets('AC-8 - Reveal buttons read « Télécharger » on the web '
          '($name)', (tester) async {
        tester.view.physicalSize = _windowSize;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        Future<void> pump({required bool isWeb}) => tester.pumpWidget(
          MaterialApp(
            theme: forgeTheme(Brightness.light),
            home: Scaffold(
              body: SuccessBanner(
                outcome: outcome,
                outputDir: '/out',
                decklist: '1 Bolt',
                onReveal: () {},
                onRevealZip: () {},
                onRevealPdf: () {},
                onOpenPdf: () {},
                onOpenPdfAt: (_) {},
                onNewDecklist: () {},
                isWeb: isWeb,
              ),
            ),
          ),
        );

        await pump(isWeb: false);
        final reveals = find.textContaining('Révéler').evaluate().length;
        expect(find.text('Télécharger'), findsNothing);

        await pump(isWeb: true);
        expect(find.textContaining('Révéler'), findsNothing);
        expect(find.text('Télécharger'), findsNWidgets(reveals));
      });
    }

    // QA EN-005 (constat 3) : à plusieurs PDF (C4), le primaire du web
    // télécharge tous les fichiers ; le desktop révèle toujours le dossier.
    for (final (name, outcome) in [
      ('two PDFs', const ForgeOutcome(pdfs: twoPdfs)),
      ('ZIP + two PDFs', const ForgeOutcome(zip: zip, pdfs: twoPdfs)),
    ]) {
      testWidgets('QA - The C4 primary downloads every file on the web '
          '($name)', (tester) async {
        tester.view.physicalSize = _windowSize;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        var reveals = 0;
        var downloads = 0;
        Future<void> pump({required bool isWeb}) => tester.pumpWidget(
          MaterialApp(
            theme: forgeTheme(Brightness.light),
            home: Scaffold(
              body: SuccessBanner(
                outcome: outcome,
                outputDir: '/out',
                decklist: '1 Bolt',
                onReveal: () => reveals++,
                onDownloadAll: () => downloads++,
                onRevealZip: () {},
                onRevealPdf: () {},
                onOpenPdf: () {},
                onOpenPdfAt: (_) {},
                onNewDecklist: () {},
                isWeb: isWeb,
              ),
            ),
          ),
        );

        await pump(isWeb: true);
        await tester.tap(find.byKey(ForgeKeys.revealAll));
        expect((downloads, reveals), (1, 0));

        await pump(isWeb: false);
        await tester.tap(find.byKey(ForgeKeys.revealAll));
        expect((downloads, reveals), (1, 1));
      });
    }

    testWidgets('QA - ForgePage wires « tout télécharger » to the cubit', (
      tester,
    ) async {
      tester.view.physicalSize = _windowSize;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final h = ForgeHarness();
      final cubit = h.build();
      addTearDown(cubit.close);
      await cubit.start();
      await tester.pumpWidget(
        MaterialApp(
          theme: forgeTheme(Brightness.light),
          home: BlocProvider<ForgeCubit>.value(
            value: cubit,
            child: const ForgePage(),
          ),
        ),
      );
      cubit.emit(
        cubit.state.copyWith(
          phase: ForgePhase.done,
          outcome: const ForgeOutcome(zip: zip, pdfs: twoPdfs),
        ),
      );
      await tester.pump();

      tester.widget<SuccessBanner>(find.byType(SuccessBanner)).onDownloadAll!();
      await tester.pump();

      verifyInOrder([
        () => h.revealer.reveal('/out/deck-test.zip'),
        () => h.revealer.reveal('/out/deck-test-recto-verso.pdf'),
        () => h.revealer.reveal('/out/deck-test-recto.pdf'),
      ]);
    });
  });

  group('FT-088 — plus d\'avertissement d\'upscale sur le web', () {
    Future<ForgeCubit> pumpPage(
      WidgetTester tester, {
      required bool isWeb,
      ForgeState Function(ForgeState)? state,
    }) async {
      tester.view.physicalSize = _windowSize;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final cubit = ForgeHarness().build();
      addTearDown(cubit.close);
      await cubit.start();
      await tester.pumpWidget(
        MaterialApp(
          theme: forgeTheme(Brightness.light),
          home: BlocProvider<ForgeCubit>.value(
            value: cubit,
            child: ForgePage(isWeb: isWeb),
          ),
        ),
      );
      cubit.emit(
        (state ?? (s) => s)(
          cubit.state.copyWith(engine: const EngineUnavailable()),
        ),
      );
      await tester.pump();
      return cubit;
    }

    testWidgets('AC-1 - The engine indicator is hidden on the web', (
      tester,
    ) async {
      await pumpPage(tester, isWeb: true);

      expect(find.byType(EngineIndicator), findsNothing);
      expect(find.text(engineUnavailableLabel), findsNothing);
      expect(find.text('Continuer sans upscale'), findsNothing);
    });

    testWidgets('AC-1 - The desktop keeps the engine indicator', (
      tester,
    ) async {
      await pumpPage(tester, isWeb: false);

      expect(find.text(engineUnavailableLabel), findsOneWidget);
    });

    const pdfOnly = ForgeOutcome(
      pdfs: [
        PdfOutcome(
          path: '/out/deck.pdf',
          pageCount: 2,
          bytes: 1000,
          paper: 'A4',
          duplexPages: 0,
        ),
      ],
    );
    const notFound = NotFoundCard(name: 'Slaughter Specialist');

    for (final isWeb in [true, false]) {
      testWidgets('AC-2 - Only the upscale warning (isWeb: $isWeb)', (
        tester,
      ) async {
        await pumpPage(
          tester,
          isWeb: isWeb,
          state: (s) => s.copyWith(
            phase: ForgePhase.done,
            outcome: pdfOnly,
            warnings: const ForgeWarnings(
              upscaleSkipped: UpscaleSkipReason.skippedByUser,
            ),
          ),
        );

        expect(
          find.byType(WarningsPanel),
          isWeb ? findsNothing : findsOneWidget,
        );
      });
    }

    testWidgets('AC-2 - Other warnings stay, without the upscale one', (
      tester,
    ) async {
      await pumpPage(
        tester,
        isWeb: true,
        state: (s) => s.copyWith(
          phase: ForgePhase.done,
          outcome: pdfOnly,
          warnings: const ForgeWarnings(
            notFound: [notFound],
            upscaleSkipped: UpscaleSkipReason.skippedByUser,
          ),
        ),
      );

      final panel = tester.widget<WarningsPanel>(find.byType(WarningsPanel));
      expect(panel.warnings.count, 1);
      expect(panel.warnings.upscaleSkipped, isNull);
      expect(find.text('Upscale ignoré'), findsNothing);
    });

    test('AC-2 - withoutUpscale keeps everything else', () {
      const w = ForgeWarnings(
        unrecognized: [UnrecognizedLine(lineNumber: 1, raw: 'Deck')],
        notFound: [notFound],
        sheetFill: SheetFill(
          cards: 17,
          perSheet: 18,
          sheets: 1,
          free: 1,
          paper: 'A4',
        ),
        upscaleSkipped: UpscaleSkipReason.failed,
      );

      expect(
        w.withoutUpscale,
        const ForgeWarnings(
          unrecognized: [UnrecognizedLine(lineNumber: 1, raw: 'Deck')],
          notFound: [notFound],
          sheetFill: SheetFill(
            cards: 17,
            perSheet: 18,
            sheets: 1,
            free: 1,
            paper: 'A4',
          ),
        ),
      );
    });
  });
}
