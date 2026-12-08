import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/models/pdf_document.dart';
import 'package:proxyforge/features/forge/domain/models/pdf_result.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';

import '../../../../support/forge_fakes.dart';

/// FT-086 AC-3 : `downloadPdfs` remet chaque PDF qui a des pages au
/// révélateur (téléchargement sur le web), dans l'ordre du résultat ; il ne
/// passe jamais par le partageur.
void main() {
  const deck = '1 Sol Ring (C21) 263';
  late ForgeHarness h;

  setUp(() {
    h = ForgeHarness();
    when(() => h.sharer.shareFiles(any())).thenAnswer((_) async {});
  });

  Future<void> finishWith(ForgeCubit c, List<PdfResult> documents) async {
    await c.start();
    c.pasteText(deck);
    c.setOutput(OutputKind.pdf);
    await c.forge();
    h.pipeline.emit(PdfCompleted(documents: documents));
  }

  group('FT-086 AC-3 — downloadPdfs', () {
    blocTest<ForgeCubit, ForgeState>(
      'AC-3 - Each PDF with pages is revealed, in order',
      build: () => h.build(),
      act: (c) async {
        await finishWith(c, const [
          PdfResult(
            path: '/out/decklist-recto-verso.pdf',
            pageCount: 2,
            bytes: 1000,
            duplexPages: 2,
            kind: PdfDocumentKind.duplex,
          ),
          PdfResult(
            path: '/out/decklist-recto.pdf',
            pageCount: 5,
            bytes: 800,
            duplexPages: 0,
            kind: PdfDocumentKind.simplex,
          ),
        ]);
        await c.downloadPdfs();
      },
      verify: (_) {
        verifyInOrder([
          () => h.revealer.reveal('/out/decklist-recto-verso.pdf'),
          () => h.revealer.reveal('/out/decklist-recto.pdf'),
        ]);
        verifyNever(() => h.revealer.open(any()));
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-3 - Empty PDFs are skipped',
      build: () => h.build(),
      act: (c) async {
        await finishWith(c, const [
          PdfResult(
            path: '/out/decklist-recto-verso.pdf',
            pageCount: 0,
            bytes: 0,
            duplexPages: 0,
            kind: PdfDocumentKind.duplex,
          ),
          PdfResult(
            path: '/out/decklist-recto.pdf',
            pageCount: 4,
            bytes: 800,
            duplexPages: 0,
            kind: PdfDocumentKind.simplex,
          ),
        ]);
        await c.downloadPdfs();
      },
      verify: (_) {
        verify(() => h.revealer.reveal('/out/decklist-recto.pdf')).called(1);
        verifyNever(() => h.revealer.reveal('/out/decklist-recto-verso.pdf'));
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-3 - Nothing to download',
      build: () => h.build(),
      act: (c) async {
        await c.start();
        await c.downloadPdfs();
      },
      verify: (_) {
        verifyNever(() => h.revealer.reveal(any()));
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-3 - A sharer is ignored: downloading never shares',
      build: () => h.build(sharer: h.sharer),
      act: (c) async {
        await finishWith(c, const [
          PdfResult(
            path: '/out/decklist.pdf',
            pageCount: 1,
            bytes: 1000,
            duplexPages: 0,
          ),
        ]);
        await c.downloadPdfs();
      },
      verify: (_) {
        verify(() => h.revealer.reveal('/out/decklist.pdf')).called(1);
        verifyNever(() => h.sharer.shareFiles(any()));
      },
    );
  });

  group('QA EN-005 (constat 3) — downloadOutputs', () {
    blocTest<ForgeCubit, ForgeState>(
      'QA - The ZIP, then each PDF with pages, are revealed in order',
      build: () => h.build(),
      act: (c) async {
        await c.start();
        c.pasteText(deck);
        c.setOutput(OutputKind.both);
        await c.forge();
        h.pipeline
          ..emit(
            const ZipCompleted(
              path: '/out/decklist.zip',
              fileCount: 3,
              bytes: 3000,
            ),
          )
          ..emit(
            const PdfCompleted(
              documents: [
                PdfResult(
                  path: '/out/decklist-recto-verso.pdf',
                  pageCount: 0,
                  bytes: 0,
                  duplexPages: 0,
                  kind: PdfDocumentKind.duplex,
                ),
                PdfResult(
                  path: '/out/decklist-recto.pdf',
                  pageCount: 2,
                  bytes: 800,
                  duplexPages: 0,
                  kind: PdfDocumentKind.simplex,
                ),
              ],
            ),
          );
        await c.downloadOutputs();
      },
      verify: (_) {
        verifyInOrder([
          () => h.revealer.reveal('/out/decklist.zip'),
          () => h.revealer.reveal('/out/decklist-recto.pdf'),
        ]);
        verifyNever(() => h.revealer.reveal('/out/decklist-recto-verso.pdf'));
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'QA - Nothing produced, nothing revealed',
      build: () => h.build(),
      act: (c) async {
        await c.start();
        await c.downloadOutputs();
      },
      verify: (_) => verifyNever(() => h.revealer.reveal(any())),
    );
  });
}
