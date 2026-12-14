import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/crop_frame.dart';
import 'package:proxyforge/features/forge/domain/design_library.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/design.dart';
import 'package:proxyforge/features/forge/domain/models/engine_status.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/related_part.dart';
import 'package:proxyforge/features/forge/domain/token_pairer.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/formats.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_keys.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_colors.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/design_tiles.dart';
import 'package:proxyforge/features/forge/presentation/widgets/token_section.dart';

import '../../../support/forge_fakes.dart';
import '../../../support/images.dart';
import '../../../support/web_home_support.dart';

/// FT-113 : designs perso des jetons (écrans).
class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => const {};
}

final _thumb = Uri.parse('https://c/normal/x.jpg');

Design _design(String id, String name, String identity, String cardName) =>
    Design(
      id: id,
      name: name,
      identity: identity,
      cardName: cardName,
      createdAt: DateTime(2026, 12, 10),
      frontPath: '/designs/$id.png',
      size: const ImageSize(744, 1039),
    );

final _gold = _design('t1', 'Or', 'O-tafr-15', 'Treasure');
final _alter = _design('d1', 'Bolt alter', 'O-bolt', 'Lightning Bolt');
final _library = DesignLibrary([_gold, _alter]);

PreviewCard _tokenCard(
  String key,
  String name, {
  String? missing,
  int qty = 2,
}) {
  final parts = key.split('-');
  return PreviewCard(
    key: CardKey(key),
    originalKey: CardKey(key),
    name: name,
    set: parts[0],
    number: parts[1],
    qty: qty,
    dfc: false,
    thumbnailUrl: _thumb,
    identity: 'O-$key',
    missingDesign: missing,
  );
}

PreviewToken _token(PreviewCard card) =>
    PreviewToken(card: card, kind: CardKind.token, enabled: true);

const _tafr = CardKey('tafr-15');
const _tmkc = CardKey('tmkc-3');
const _perso = CardKey('perso-t1');

final _bolt = PreviewCard(
  key: const CardKey('2ed-162'),
  originalKey: const CardKey('2ed-162'),
  name: 'Lightning Bolt',
  set: '2ed',
  number: '162',
  qty: 4,
  dfc: false,
  thumbnailUrl: _thumb,
  identity: 'O-bolt',
);

ForgeState _state(PreviewState Function(PreviewState) edit) =>
    const ForgeState(
      settings: ForgeSettings(outputDir: '/out', model: 'upscayl-standard-4x'),
      engine: readyEngine,
      cache: sampleCache,
    ).copyWith(
      phase: ForgePhase.preview,
      input: const FileDecklist(name: 'deck-test.txt', text: '1 Sol Ring'),
      preview: edit(
        PreviewState(
          summary: const RunSummary(lineCount: 2, cardCount: 6),
          cards: [_bolt],
          designs: _library,
          tokenDuplex: false,
        ),
      ),
    );

Future<_MockCubit> _pump(WidgetTester tester, ForgeState state) async {
  tester.view.physicalSize = const Size(1280, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = _MockCubit();
  whenListen(cubit, const Stream<ForgeState>.empty(), initialState: state);
  when(() => cubit.openCard(any())).thenAnswer((_) async {});
  when(() => cubit.pickDesignImage(fromFiles: any(named: 'fromFiles')))
      .thenAnswer((_) async {});
  await tester.pumpWidget(
    MaterialApp(
      theme: forgeTheme(Brightness.dark)
          .copyWith(platform: TargetPlatform.macOS),
      home: BlocProvider<ForgeCubit>.value(
        value: cubit,
        child: ForgePage(thumbnailImage: ThumbLog().call),
      ),
    ),
  );
  await tester.pump();
  return cubit;
}

Finder _in(Finder of, Finder matching) =>
    find.descendant(of: of, matching: matching);

Finder _tile(CardKey front, [CardKey? back]) =>
    find.byKey(ValueKey('token-${ForgeKeys.tokenTile(front, back)}'));

Future<void> _scrollToTokens(WidgetTester tester) async {
  final scroll = find
      .ancestor(
        of: find.byKey(ForgeKeys.tokenSection),
        matching: find.byType(Scrollable),
      )
      .first;
  await tester.scrollUntilVisible(
    find.byType(TokenTile).first,
    200,
    scrollable: scroll,
  );
}

void main() {
  setUpAll(() {
    registerFallbackValue(const CardKey('x'));
    registerFallbackValue(CropFrame.initial(const ImageSize(10, 10)));
    registerFallbackValue(
      const TokenPairing(front: CardKey('x'), back: null, qty: 1),
    );
    registerFallbackValue(_gold);
  });

  group('FT-113 AC-7 — panneau d\'un jeton (desktop)', () {
    ForgeState open(PreviewCard token) => _state(
      (p) => p.copyWith(
        tokens: [_token(token)],
        open: token.key,
        printings: PrintingsLoad.ready,
        catalogs: {'O-tafr-15': const []},
      ),
    );

    testWidgets('AC-7 - La bande d\'un jeton propose Importer et ses designs', (
      tester,
    ) async {
      final cubit = await _pump(
        tester,
        open(_tokenCard('tafr-15', 'Treasure')),
      );
      expect(find.byKey(ForgeKeys.importDesign), findsOneWidget);
      expect(find.byKey(ForgeKeys.designTile('t1')), findsOneWidget);
      expect(find.byKey(ForgeKeys.designTile('d1')), findsNothing);
      // FT-125 (pivot de FT-113 AC-9) : plus de compteur ; la bande est en
      // catégories, le nombre de designs est celui de « Designs perso ».
      expect(find.byKey(ForgeKeys.applyMinus), findsNothing);
      expect(find.byKey(ForgeKeys.regroupButton), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(ForgeKeys.categoryToggle(ArtCategory.designs)),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(ForgeKeys.designTile('t1')));
      verify(() => cubit.selectDesign(_gold)).called(1);
    });

    testWidgets('A token with one copy has no counter', (tester) async {
      await _pump(tester, open(_tokenCard('tafr-15', 'Treasure', qty: 1)));
      expect(find.byKey(ForgeKeys.importDesign), findsOneWidget);
      expect(find.byKey(ForgeKeys.applyMinus), findsNothing);
    });

    testWidgets('A token wearing a design offers Revenir à Scryfall', (
      tester,
    ) async {
      final cubit = await _pump(
        tester,
        open(_tokenCard('tafr-15', 'Treasure').withDesign(_gold)),
      );
      expect(find.text(revertLabel), findsOneWidget);
      await tester.tap(find.text(revertLabel));
      verify(cubit.revertToScryfall).called(1);
    });
  });

  group('FT-113 AC-7 — tuile de jeton', () {
    testWidgets('AC-7 - La tuile d\'un jeton à design', (tester) async {
      await _pump(
        tester,
        _state(
          (p) => p.copyWith(
            // FT-125 : un exemplaire, une tuile (deux font un éventail).
            tokens: [
              _token(
                _tokenCard('tafr-15', 'Treasure', qty: 1).withDesign(_gold),
              ),
            ],
          ),
        ),
      );
      await _scrollToTokens(tester);
      final tile = _tile(_perso);
      expect(tile, findsOneWidget);
      // La puce Perso sur l'image ; le nom du design à la place du code
      // (une puce ne tient pas à côté du compteur).
      final chip = find.byKey(
        ForgeKeys.tokenPerso(ForgeKeys.tokenTile(_perso, null)),
      );
      expect(_in(tile, chip), findsOneWidget);
      expect(_in(chip, find.text(persoLabel)), findsOneWidget);
      expect(_in(tile, find.text('Or')), findsOneWidget);
      expect(_in(tile, find.text('TAFR 15')), findsNothing);
    });

    testWidgets('A token with a missing image: code in wa, no thumbnail', (
      tester,
    ) async {
      await _pump(
        tester,
        _state(
          (p) => p.copyWith(
            // FT-125 : un exemplaire, une tuile.
            tokens: [
              _token(_tokenCard('tafr-15', 'Treasure', missing: 'X', qty: 1)),
            ],
          ),
        ),
      );
      await _scrollToTokens(tester);
      final tile = _tile(_tafr);
      // Le code reste, en `wa` : « Garder TAFR 15 » le reprend.
      final code = _in(tile, find.text('TAFR 15'));
      expect(code, findsOneWidget);
      expect(
        tester.widget<Text>(code).style?.color,
        ForgeColors.of(tester.element(tile)).wa,
      );
      expect(_in(tile, find.byType(Image)), findsNothing);
    });

    testWidgets(
      'A pair shows the design name and the missing code, one line each',
      (tester) async {
        await _pump(
          tester,
          _state(
            (p) => p.copyWith(
              tokenDuplex: true,
              tokens: [
                _token(_tokenCard('tafr-15', 'Treasure').withDesign(_gold)),
                _token(_tokenCard('tmkc-3', 'Soldier', missing: 'X')),
              ],
              tokenPins: {_perso: _tmkc},
            ),
          ),
        );
        await _scrollToTokens(tester);
        final tile = _tile(_perso, _tmkc);
        expect(_in(tile, find.text('Or')), findsOneWidget);
        expect(_in(tile, find.text('TMKC 3')), findsOneWidget);
        expect(_in(tile, find.text('TAFR 15')), findsNothing);
      },
    );

    testWidgets('A token tile accepts a dropped image (desktop)', (
      tester,
    ) async {
      await _pump(
        tester,
        _state(
          // FT-125 : un exemplaire, une tuile.
          (p) => p.copyWith(
            tokens: [_token(_tokenCard('tafr-15', 'Treasure', qty: 1))],
          ),
        ),
      );
      await _scrollToTokens(tester);
      expect(_in(_tile(_tafr), find.byType(DesignDropTarget)), findsOneWidget);
    });
  });

  group('FT-113 AC-7 — barre image manquante (desktop)', () {
    testWidgets('The bar names a token when no card is missing', (
      tester,
    ) async {
      final cubit = await _pump(
        tester,
        _state(
          (p) => p.copyWith(
            tokens: [_token(_tokenCard('tafr-15', 'Treasure', missing: 'X'))],
          ),
        ),
      );
      final bar = find.byKey(ForgeKeys.missingDesignBar);
      expect(bar, findsOneWidget);
      expect(_in(bar, find.text(missingDesignBarText('X'))), findsOneWidget);
      expect(_in(bar, find.text(keepPrintingLabel('TAFR 15'))), findsOneWidget);
      expect(find.textContaining(missingDesignsCount(1)), findsOneWidget);
      await tester.tap(find.byKey(ForgeKeys.missingDesignKeep));
      verify(() => cubit.keepPrinting(_tafr)).called(1);
    });
  });

  group('FT-113 AC-7 — feuille mobile d\'un jeton', () {
    testWidgets('The sheet of a token starts with Importer and its designs', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(402, 874);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final cubit = _MockCubit();
      final token = _tokenCard('tafr-15', 'Treasure');
      final state = ForgeState(
        settings: const ForgeSettings(
          outputDir: '/docs/proxyforge',
          skipUpscale: true,
        ),
        engine: const EngineUnavailable(),
        cache: sampleCache,
        phase: ForgePhase.preview,
        input: const PastedDecklist('// Jetons\n2 Treasure (TAFR) 15'),
        preview: PreviewState(
          summary: const RunSummary(lineCount: 1, cardCount: 2),
          cards: const [],
          tokens: [_token(token)],
          tokenDuplex: false,
          open: _tafr,
          catalogs: {'O-tafr-15': const []},
          printings: PrintingsLoad.ready,
          designs: _library,
        ),
      );
      whenListen(cubit, const Stream<ForgeState>.empty(), initialState: state);
      await tester.pumpWidget(
        MaterialApp(
          theme: forgeTheme(Brightness.light),
          home: BlocProvider<ForgeCubit>.value(
            value: cubit,
            child: const MobileForgePage(thumbnailImage: fakeThumbnail),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byKey(MobileKeys.importDesign), findsOneWidget);
      expect(find.byKey(MobileKeys.designTile('t1')), findsOneWidget);
      expect(find.byKey(MobileKeys.designTile('d1')), findsNothing);
      // FT-113 AC-9 : la rangée du compteur, sans « Tout regrouper ».
      expect(find.byKey(MobileKeys.applyMinus), findsOneWidget);
      expect(find.byKey(MobileKeys.regroupButton), findsNothing);
    });
  });
}
