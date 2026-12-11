import 'dart:convert';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/data/deck_archive_codec.dart';
import 'package:proxyforge/features/forge/domain/deck_archive/deck_archive.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/design.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';

import '../../../support/forge_fakes.dart';
import '../../../support/web_home_support.dart';

Uint8List png(int r) => img.encodePng(
  img.Image(width: 126, height: 176)..clear(img.ColorRgb8(r, 0, 0)),
  level: 1,
);

final bolt = ResolvedCard(
  key: const CardKey('2x2-117'),
  name: 'Lightning Bolt',
  faces: [
    CardFace(side: FaceSide.front, imageUrl: Uri.parse('https://c/b.png')),
  ],
  identity: 'OB',
  thumbnailUrl: Uri.parse('https://c/normal/b.jpg'),
  set: '2x2',
  number: '117',
);

const boltOr = '4 Lightning Bolt (2X2) 117 [perso: Or]\n';

Design mine({String identity = 'OB'}) => Design(
  id: 'mine',
  name: 'Or',
  identity: identity,
  cardName: identity == 'OB' ? 'Lightning Bolt' : 'Island',
  createdAt: DateTime(2026, 11, 4),
  frontPath: '/designs/mine-front.png',
  size: const ImageSize(126, 176),
);

Uint8List clientZip({List<String> names = const ['Or']}) => encodeDeckArchive(
  DeckArchive(
    game: GameId.magic,
    decklist: [for (final n in names) '1 Lightning Bolt (2X2) 117 [perso: $n]']
        .join('\n'),
    designs: [
      for (final (i, n) in names.indexed)
        ArchivedDesign(
          name: n,
          identity: 'OB',
          cardName: 'Lightning Bolt',
          front: png(100 + i),
          size: const ImageSize(126, 176),
        ),
    ],
  ),
);

class _Drop extends DropItemFile {
  _Drop(this._name, this._bytes) : super('blob:http://localhost/1');

  final String _name;
  final Uint8List _bytes;

  @override
  String get name => _name;

  @override
  Future<String> readAsString({Encoding encoding = utf8}) async =>
      utf8.decode(_bytes);

  @override
  Future<Uint8List> readAsBytes() async => _bytes;
}

typedef Page = ({ForgeCubit cubit, ForgeHarness h});

Future<Page> pumpPage(
  WidgetTester tester, {
  bool isWeb = false,
  Size? size,
  void Function(ForgeHarness h)? setup,
}) async {
  tester.view.physicalSize =
      size ?? (isWeb ? const Size(1280, 800) : const Size(960, 680));
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  final h = ForgeHarness();
  when(() => h.resolver.resolve(any(), onProgress: any(named: 'onProgress')))
      .thenAnswer(
        (_) async =>
            ResolveResult(resolved: {bolt.key: bolt}, notFound: const []),
      );
  setup?.call(h);
  final cubit = h.build();
  addTearDown(cubit.close);
  await cubit.start();
  await tester.pumpWidget(
    MaterialApp(
      theme: forgeTheme(Brightness.dark)
          .copyWith(platform: TargetPlatform.macOS),
      home: BlocProvider<ForgeCubit>.value(
        value: cubit,
        child: ForgePage(isWeb: isWeb, thumbnailImage: ThumbLog().call),
      ),
    ),
  );
  await tester.pump(Duration.zero);
  return (cubit: cubit, h: h);
}

/// L'Aperçu d'un deck déposé (fichier `deck-test.txt`).
Future<Page> previewOf(
  WidgetTester tester,
  String text, {
  bool isWeb = false,
  void Function(ForgeHarness h)? setup,
}) async {
  final page = await pumpPage(tester, isWeb: isWeb, setup: setup);
  page.cubit.loadFile(name: 'deck-test.txt', text: text);
  await tester.runAsync(page.cubit.openPreview);
  await tester.pump();
  await tester.pump();
  return page;
}

Future<void> drop(WidgetTester tester, String name, Uint8List bytes) async {
  final target = tester.widget<DropTarget>(
    find.descendant(
      of: find.byKey(ForgeKeys.webDropTarget),
      matching: find.byType(DropTarget),
    ),
  );
  await tester.runAsync(() async {
    target.onDragDone!(
      DropDoneDetails(
        files: [_Drop(name, bytes)],
        localPosition: Offset.zero,
        globalPosition: Offset.zero,
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 50));
  });
  await tester.pump();
  await tester.pump();
}

void main() {
  setUpAll(loadBundledFonts);

  group('FT-121 AC-8 — menu « Exporter »', () {
    testWidgets('AC-8 - replaces « Copier la decklist » in the Aperçu', (
      tester,
    ) async {
      await previewOf(tester, boltOr);
      expect(find.byKey(ForgeKeys.exportMenu), findsOneWidget);
      expect(find.byKey(ForgeKeys.copyDecklist), findsNothing);
      expect(find.text('Exporter'), findsOneWidget);

      await tester.tap(find.byKey(ForgeKeys.exportMenu));
      await tester.pumpAndSettle();
      expect(find.text('Copier la decklist'), findsOneWidget);
      expect(
        find.text('Dans le presse-papiers, avec vos choix d’artworks.'),
        findsOneWidget,
      );
      expect(find.text('Enregistrer la decklist (.txt)…'), findsOneWidget);
      expect(find.text('Le texte seul, sans les images.'), findsOneWidget);
      expect(find.text('Exporter le deck (.zip)…'), findsOneWidget);
      expect(
        find.text(
          'La decklist et l’image de votre design perso, en un seul fichier '
          'à déposer dans proxyforge.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('AC-8 - web labels', (tester) async {
      await previewOf(tester, boltOr, isWeb: true);
      await tester.tap(find.byKey(ForgeKeys.exportMenu));
      await tester.pumpAndSettle();
      expect(find.text('Télécharger la decklist (.txt)'), findsOneWidget);
      expect(find.text('Exporter le deck (.zip)'), findsOneWidget);
    });

    testWidgets('AC-8 - « Copier la decklist » still copies the decklist', (
      tester,
    ) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      await previewOf(tester, boltOr);
      await tester.tap(find.byKey(ForgeKeys.exportMenu));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ForgeKeys.exportCopy));
      await tester.pump();
      expect(copied, boltOr);
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('AC-8 - export the deck, then reveal it', (tester) async {
      final page = await previewOf(
        tester,
        boltOr,
        setup: (h) {
          h.designs.designs.add(mine());
          h.designs.images['/designs/mine-front.png'] = png(10);
        },
      );
      await tester.tap(find.byKey(ForgeKeys.exportMenu));
      // Un design à l'Aperçu anime sa vignette : pas de pumpAndSettle.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.runAsync(() async {
        await tester.tap(find.byKey(ForgeKeys.exportZip));
        // Le vrai codec ré-encode les images : on attend la fin de l'export.
        for (
          var i = 0;
          i < 100 && page.cubit.state.deckExport is DeckExportRunning?;
          i++
        ) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
      });
      // Un design à l'Aperçu anime sa vignette : pas de pumpAndSettle.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(page.cubit.state.deckExport, isA<DeckExportDone>());
      expect(page.h.deckSaver.saved.single.$1, 'deck-test.zip');
      expect(find.byKey(ForgeKeys.exportDoneBar), findsOneWidget);
      expect(
        find.textContaining(
          'Deck exporté : deck-test.zip · 4 cartes · 1 design perso · ',
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(ForgeKeys.exportReveal));
      await tester.pump();
      verify(() => page.h.revealer.reveal('/saved/deck-test.zip')).called(1);
      expect(find.text('Révéler dans le Finder'), findsOneWidget);
    });

    testWidgets('AC-8 - running export: disabled button', (tester) async {
      final page = await previewOf(tester, boltOr);
      page.cubit.emit(
        page.cubit.state.copyWith(deckExport: const DeckExportRunning()),
      );
      await tester.pump(Duration.zero);
      expect(find.text('Export en cours…'), findsOneWidget);
    });
  });

  group('FT-121 AC-9 — export refused', () {
    testWidgets('AC-9 - names the missing design, « Retirer le design »', (
      tester,
    ) async {
      final page = await previewOf(tester, boltOr);
      await tester.tap(find.byKey(ForgeKeys.exportMenu));
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await tester.tap(find.byKey(ForgeKeys.exportZip));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();
      expect(find.byKey(ForgeKeys.exportRefusedBar), findsOneWidget);
      expect(
        find.text(
          'Export impossible. Le design « Or » n’est plus dans Mes designs : '
          'réimportez son image ou retirez-le de la carte, puis exportez à '
          'nouveau.',
        ),
        findsOneWidget,
      );
      expect(find.text('Importer l’image…'), findsNothing);
      await tester.tap(find.byKey(ForgeKeys.exportRemoveDesigns));
      await tester.pump();
      expect(page.cubit.state.input.text, '4 Lightning Bolt (2X2) 117\n');
      expect(find.byKey(ForgeKeys.exportRefusedBar), findsNothing);
    });
  });

  group('FT-121 AC-10 — dropping a deck', () {
    testWidgets('AC-10 - the card says it takes a deck .zip', (tester) async {
      await pumpPage(tester);
      expect(
        find.textContaining('ou déposez un .txt ou un deck .zip'),
        findsOneWidget,
      );
    });

    testWidgets('AC-10 - a dropped .zip opens the Aperçu with a notice', (
      tester,
    ) async {
      final page = await pumpPage(tester);
      await drop(tester, 'deck-client.zip', clientZip());
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
      expect(page.cubit.state.phase, ForgePhase.preview);
      expect(find.byKey(ForgeKeys.importNoticeBar), findsOneWidget);
      expect(
        find.text('Deck importé : 1 design perso ajouté à Mes designs.'),
        findsOneWidget,
      );
      expect(find.byKey(ForgeKeys.importSeeDesigns), findsOneWidget);
      await tester.tap(find.byKey(ForgeKeys.importNoticeDismiss));
      await tester.pump();
      expect(find.byKey(ForgeKeys.importNoticeBar), findsNothing);
    });

    testWidgets('AC-10 - a dropped .txt is still a decklist', (tester) async {
      final page = await pumpPage(tester);
      await drop(
        tester,
        'deck.txt',
        Uint8List.fromList(utf8.encode('1 Sol Ring (C21) 263')),
      );
      expect(page.cubit.state.input, isA<FileDecklist>());
      expect(page.cubit.state.input.text, '1 Sol Ring (C21) 263');
    });

    testWidgets('AC-10 - reading: file name, « Annuler »', (tester) async {
      final page = await pumpPage(tester);
      page.cubit.emit(
        page.cubit.state.copyWith(
          deckImport: const DeckImportReading('deck-client.zip'),
        ),
      );
      await tester.pump(Duration.zero);
      expect(find.byKey(ForgeKeys.importReading), findsOneWidget);
      expect(find.text('Lecture de deck-client.zip…'), findsOneWidget);
      expect(find.text('Vérification des images'), findsOneWidget);
      await tester.tap(find.byKey(ForgeKeys.importCancel));
      await tester.pump();
      expect(page.cubit.state.deckImport, isNull);
    });
  });

  group('FT-121 AC-11 — conflict dialog', () {
    Future<Page> conflicted(
      WidgetTester tester, {
      String identity = 'OB',
      List<String> names = const ['Or'],
    }) async {
      final page = await pumpPage(
        tester,
        setup: (h) {
          for (final n in names) {
            h.designs.designs.add(mine(identity: identity).renamed(n));
          }
          h.designs.images['/designs/mine-front.png'] = png(10);
        },
      );
      await drop(tester, 'deck-client.zip', clientZip(names: names));
      await tester.pumpAndSettle();
      return page;
    }

    testWidgets('AC-11 - one conflict: rename proposed, then import', (
      tester,
    ) async {
      final page = await conflicted(tester);
      expect(find.byKey(ForgeKeys.conflictDialog), findsOneWidget);
      expect(find.text('Ce nom de design existe déjà'), findsOneWidget);
      expect(
        find.text(
          'Le deck importé contient un design « Or », et Mes designs en a '
          'déjà un du même nom, avec une autre image.',
        ),
        findsOneWidget,
      );
      expect(find.text('Mes designs · créé le 04/11/2026'), findsOneWidget);
      expect(find.text('utilisé dans 2 decks'), findsNothing);
      final field = tester.widget<TextField>(
        find.byKey(ForgeKeys.conflictName('Or')),
      );
      expect(field.controller!.text, 'Or 2');
      expect(
        find.text('La decklist importée suivra : [perso: Or 2]'),
        findsOneWidget,
      );
      await tester.runAsync(() async {
        await tester.tap(find.byKey(ForgeKeys.conflictConfirm));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();
      expect(find.byKey(ForgeKeys.conflictDialog), findsNothing);
      expect(page.cubit.state.phase, ForgePhase.preview);
      expect(page.cubit.state.input.text, contains('[perso: Or 2]'));
    });

    testWidgets('AC-11 - an empty or taken name blocks the import', (
      tester,
    ) async {
      await conflicted(tester);
      await tester.enterText(find.byKey(ForgeKeys.conflictName('Or')), '');
      await tester.pump();
      expect(find.text('Donnez un nom au design.'), findsOneWidget);
      expect(
        tester
            .widget<ButtonStyleButton>(
              find.descendant(
                of: find.byKey(ForgeKeys.conflictConfirm),
                matching: find.bySubtype<ButtonStyleButton>(),
              ),
            )
            .onPressed,
        isNull,
      );
      await tester.enterText(find.byKey(ForgeKeys.conflictName('Or')), 'or');
      await tester.pump();
      expect(find.text('« or » existe déjà dans Mes designs.'), findsOneWidget);
    });

    testWidgets('AC-11 - « Garder le mien » impossible on another card', (
      tester,
    ) async {
      await conflicted(tester, identity: 'OI');
      expect(
        find.text(
          'Impossible : votre design est sur une autre carte (Island).',
        ),
        findsOneWidget,
      );
    });

    testWidgets('AC-11 - cancel writes nothing', (tester) async {
      final page = await conflicted(tester);
      await tester.tap(find.byKey(ForgeKeys.conflictCancel));
      await tester.pumpAndSettle();
      expect(find.byKey(ForgeKeys.conflictDialog), findsNothing);
      expect(page.cubit.state.deckImport, isNull);
      expect(page.cubit.state.phase, ForgePhase.idle);
      expect(page.h.designs.designs.single.id, 'mine');
    });

    testWidgets('AC-11 - several conflicts, « Appliquer à tous »', (
      tester,
    ) async {
      final page = await conflicted(tester, names: const ['Or', 'Argent']);
      expect(find.text('2 noms de designs existent déjà'), findsOneWidget);
      expect(
        find.text('2 conflits · rien n’est écrit avant « Importer le deck ».'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(ForgeKeys.conflictApplyAll('keepMine')));
      await tester.pump();
      await tester.runAsync(() async {
        await tester.tap(find.byKey(ForgeKeys.conflictConfirm));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();
      expect(page.cubit.state.phase, ForgePhase.preview);
      expect(page.h.designs.designs, hasLength(2));
    });
  });

  group('FT-121 AC-12 — import errors', () {
    testWidgets('AC-12 - desktop: title with the file, message', (
      tester,
    ) async {
      final page = await pumpPage(tester);
      page.cubit.emit(
        page.cubit.state.copyWith(
          deckImport: const DeckImportFailed(
            'deck-client.zip',
            error: DeckArchiveError.badImage,
            names: ['Tolvada nuit'],
            back: true,
          ),
        ),
      );
      await tester.pump(Duration.zero);
      expect(find.byKey(ForgeKeys.importError), findsOneWidget);
      expect(find.text('Image manquante — deck-client.zip'), findsOneWidget);
      expect(
        find.textContaining(
          'L’image du design « Tolvada nuit » (verso) est absente ou illisible '
          'dans le ZIP. Demandez un nouvel export à l’auteur du deck.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Rien n’a été modifié.'), findsOneWidget);
    });

    testWidgets('AC-12 - web: reload instead of update', (tester) async {
      final page = await pumpPage(tester, isWeb: true);
      page.cubit.emit(
        page.cubit.state.copyWith(
          deckImport: const DeckImportFailed(
            'deck-client.zip',
            error: DeckArchiveError.tooRecent,
          ),
        ),
      );
      await tester.pump(Duration.zero);
      expect(
        find.textContaining(
          'Ce deck vient d’une version plus récente de proxyforge : rechargez '
          'la page pour la mettre à jour, puis déposez-le à nouveau.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('AC-12 - a real unreadable drop shows the error', (
      tester,
    ) async {
      await pumpPage(tester);
      await drop(
        tester,
        'photo.zip',
        Uint8List.fromList(utf8.encode('pas un zip')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Fichier non reconnu — photo.zip'), findsOneWidget);
    });
  });
}
