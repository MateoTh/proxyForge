import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/crop_frame.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/design.dart';
import 'package:proxyforge/features/forge/domain/models/forge_failure.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';

import '../../../../support/forge_fakes.dart';

/// FT-129 : `ForgeCubit.goHome` — le logo de la barre ramène à l'accueil.
void main() {
  const deck = '1 Sol Ring (C21) 263\n1 Lightning Bolt (2X2) 117';
  // Decklist déjà réécrite par un choix d'art dans l'Aperçu.
  const rewritten = '1 Sol Ring (CMM) 400\n1 Lightning Bolt (2X2) 117';

  final card = PreviewCard(
    key: const CardKey('cmm-400'),
    originalKey: const CardKey('c21-263'),
    name: 'Sol Ring',
    set: 'cmm',
    number: '400',
    qty: 1,
    dfc: false,
    thumbnailUrl: Uri.parse('https://c/normal/cmm-400.jpg'),
    identity: 'O-cmm-400',
    lang: CardLanguage.en,
    large: [
      CardFace(
        side: FaceSide.front,
        imageUrl: Uri.parse('https://cards.scryfall.io/png/cmm.png'),
      ),
    ],
  );

  ForgeState preview(ForgeState s, {ZoomSession? zoom, CropSession? crop}) =>
      s.copyWith(
        phase: ForgePhase.preview,
        input: const PastedDecklist(rewritten),
        preview: PreviewState(
          summary: const RunSummary(lineCount: 2, cardCount: 2),
          cards: [card],
        ).copyWith(zoom: zoom, crop: crop),
      );

  ForgeState done(ForgeState s) => s.copyWith(
    phase: ForgePhase.done,
    input: const PastedDecklist(deck),
    summary: const RunSummary(lineCount: 2, cardCount: 2),
    outcome: const ForgeOutcome(
      pdfs: [
        PdfOutcome(
          path: '/out/deck.pdf',
          pageCount: 1,
          bytes: 1000,
          paper: 'A4',
          duplexPages: 0,
        ),
      ],
    ),
  );

  final crop = CropSession(
    sourcePath: '/u/bolt-alter.png',
    frame: CropFrame.initial(const ImageSize(1200, 900)),
    cardName: 'Sol Ring',
    code: 'CMM 400',
    suggestedName: 'bolt-alter',
    applyTo: 1,
  );

  /// Un Cubit démarré, placé dans l'état [to].
  Future<ForgeCubit> at(ForgeState Function(ForgeState) to) async {
    final c = ForgeHarness().build();
    addTearDown(c.close);
    await c.start();
    c.emit(to(c.state));
    return c;
  }

  /// Les états émis pendant [act].
  Future<List<ForgeState>> emitted(ForgeCubit c, void Function() act) async {
    final seen = <ForgeState>[];
    final sub = c.stream.listen(seen.add);
    act();
    await Future<void>.delayed(Duration.zero);
    await sub.cancel();
    return seen;
  }

  group('FT-129 — canGoHome', () {
    test('AC-3, AC-4 - True in Aperçu and Terminé', () async {
      expect((await at(preview)).state.canGoHome, isTrue);
      expect((await at(done)).state.canGoHome, isTrue);
    });

    test('AC-5, AC-6, AC-8 - False on the home, during a run, under the '
        'zoom or the crop', () async {
      expect((await at((s) => s)).state.canGoHome, isFalse);
      expect(
        (await at(
          (s) => s.copyWith(
            phase: ForgePhase.failed,
            failure: const NoCardRecognized(lineCount: 1),
          ),
        )).state.canGoHome,
        isFalse,
      );
      expect(
        (await at(
          (s) => s.copyWith(
            phase: ForgePhase.running,
            input: const PastedDecklist(deck),
          ),
        )).state.canGoHome,
        isFalse,
      );
      expect(
        (await at(
          (s) => preview(
            s,
            zoom: ZoomSession(mode: ZoomMode.cards, card: card.key),
          ),
        )).state.canGoHome,
        isFalse,
      );
      expect(
        (await at((s) => preview(s, crop: crop))).state.canGoHome,
        isFalse,
      );
    });
  });

  group('FT-129 — goHome', () {
    test('AC-3 - From Aperçu: same state as « Retour », rewritten decklist '
        'kept', () async {
      final viaLogo = await at(preview);
      final viaBack = await at(preview);

      viaLogo.goHome();
      viaBack.closePreview();

      expect(viaLogo.state.phase, ForgePhase.idle);
      expect(viaLogo.state.preview, isNull);
      expect(viaLogo.state.input.text, rewritten);
      expect(viaLogo.state, viaBack.state);
    });

    test(
      'AC-4 - From Terminé: same state as « Modifier la decklist »',
      () async {
        final viaLogo = await at(done);
        final viaEdit = await at(done);

        viaLogo.goHome();
        viaEdit.editDecklist();

        expect(viaLogo.state.phase, ForgePhase.idle);
        expect(viaLogo.state.outcome, isNull);
        expect(viaLogo.state.input.text, deck);
        expect(viaLogo.state, viaEdit.state);
      },
    );

    test('AC-7 - Réglages open: closed, then back home', () async {
      for (final to in [preview, done]) {
        final c = await at((s) => to(s).copyWith(settingsOpen: true));
        c.goHome();
        expect(c.state.settingsOpen, isFalse);
        expect(c.state.phase, ForgePhase.idle);
      }
    });

    final inert = <String, ForgeState Function(ForgeState)>{
      'AC-5 Repos': (s) => s.copyWith(input: const PastedDecklist(deck)),
      'AC-5 Repos, Réglages open': (s) =>
          s.copyWith(input: const PastedDecklist(deck), settingsOpen: true),
      'AC-5 Erreur': (s) => s.copyWith(
        phase: ForgePhase.failed,
        failure: const NoCardRecognized(lineCount: 1),
      ),
      'AC-6 En cours': (s) => s.copyWith(
        phase: ForgePhase.running,
        input: const PastedDecklist(deck),
      ),
      'AC-8 grande carte': (s) => preview(
        s,
        zoom: ZoomSession(mode: ZoomMode.cards, card: card.key),
      ),
      'AC-8 cadrage': (s) => preview(s, crop: crop),
    };
    for (final MapEntry(key: name, value: to) in inert.entries) {
      test('$name - goHome emits nothing', () async {
        final c = await at(to);
        final before = c.state;
        expect(await emitted(c, c.goHome), isEmpty);
        expect(c.state, same(before));
      });
    }
  });
}
