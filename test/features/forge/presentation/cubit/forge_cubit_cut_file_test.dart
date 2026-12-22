import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/custom_layout.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/studio3_writer.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';

import '../../../../support/forge_fakes.dart';
import '../../../../support/studio3_reader.dart';

/// FT-137 L3 (AC-25, H5) : « Exporter le fichier de coupe (.studio3) » —
/// écrit depuis le gabarit embarqué, enregistré (desktop) ou téléchargé
/// (web) par le même port que l'export du deck (FT-121).
void main() {
  late ForgeHarness h;

  setUp(() => h = ForgeHarness());

  final serree = CustomLayout.copyOf(
    CutLayout.silhouette,
    paper: PaperSize.a4,
    bleed: Bleed.mm1,
    id: 's1',
    name: 'Silhouette serrée',
  ).toggleBlank((3, 1));
  final massicot = CustomLayout.copyOf(
    CutLayout.guillotine,
    paper: PaperSize.a4,
    bleed: Bleed.mm1,
    id: 'm1',
    name: 'Massicot — copie',
  );
  final letter = CustomLayout.copyOf(
    CutLayout.silhouette,
    paper: PaperSize.letter,
    bleed: Bleed.mm1,
    id: 'l1',
    name: 'Silhouette US',
  );

  ForgeState seeded() {
    final print = const PrintSettings(paper: PaperSize.a4)
        .saveLayout(serree)
        .saveLayout(massicot)
        .saveLayout(letter);
    final s = h.build().state;
    return s.copyWith(
      settingsOpen: true,
      layoutEditor: 's1',
      settings: s.settings.copyWith(print: print),
    );
  }

  blocTest<ForgeCubit, ForgeState>(
    'enregistre « <nom>.studio3 » : 7 formes ; toast « enregistré »',
    build: () => h.build(),
    seed: seeded,
    act: (c) => c.exportCutFile('s1'),
    expect: () => [
      isA<ForgeState>().having(
        (s) => s.cutFileNotice,
        'notice',
        CutFileNotice.saved,
      ),
    ],
    verify: (c) {
      expect(h.deckSaver.saved, hasLength(1));
      final (name, bytes, mime) = h.deckSaver.saved.single;
      expect(name, 'Silhouette serrée.studio3');
      expect(mime, studio3MimeType);
      expect(Studio3File.parse(bytes).shapes, hasLength(7));
      // L'éditeur reste ouvert.
      expect(c.state.layoutEditor, 's1');
    },
  );

  blocTest<ForgeCubit, ForgeState>(
    'enregistrement annulé : rien',
    build: () => h.build(),
    seed: seeded,
    setUp: () => h.deckSaver.cancel = true,
    act: (c) => c.exportCutFile('s1'),
    expect: () => const <ForgeState>[],
  );

  blocTest<ForgeCubit, ForgeState>(
    'écriture impossible : toast d’erreur (H5)',
    build: () => h.build(),
    seed: seeded,
    setUp: () => h.deckSaver.error = StateError('disque plein'),
    act: (c) => c.exportCutFile('s1'),
    expect: () => [
      isA<ForgeState>().having(
        (s) => s.cutFileNotice,
        'notice',
        CutFileNotice.failed,
      ),
    ],
  );

  blocTest<ForgeCubit, ForgeState>(
    'gabarit illisible : toast d’erreur',
    build: () => h.build(),
    seed: seeded,
    setUp: () => h.cutFileTemplate = () async => Uint8List(2048),
    act: (c) => c.exportCutFile('s1'),
    expect: () => [
      isA<ForgeState>().having(
        (s) => s.cutFileNotice,
        'notice',
        CutFileNotice.failed,
      ),
    ],
    verify: (_) => expect(h.deckSaver.saved, isEmpty),
  );

  for (final id in ['m1', 'l1', 'inconnue']) {
    blocTest<ForgeCubit, ForgeState>(
      'M7 : pas d’export pour « $id »',
      build: () => h.build(),
      seed: seeded,
      act: (c) => c.exportCutFile(id),
      expect: () => const <ForgeState>[],
      verify: (_) => expect(h.deckSaver.saved, isEmpty),
    );
  }

  blocTest<ForgeCubit, ForgeState>(
    'le toast se ferme',
    build: () => h.build(),
    seed: () => seeded().copyWith(cutFileNotice: CutFileNotice.saved),
    act: (c) => c.dismissCutFileNotice(),
    expect: () => [
      isA<ForgeState>().having((s) => s.cutFileNotice, 'notice', isNull),
    ],
  );
}
