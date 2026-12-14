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
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_keys.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';

import '../../../../support/forge_fakes.dart';
import '../../../../support/images.dart';

class MockForgeCubit extends MockCubit<ForgeState> implements ForgeCubit {
  // FT-105, FT-107 : la planche de l'accueil demande ses premières
  // impressions ; le cubit simulé n'en trouve aucune.
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => const {};
}

const _phone = Size(402, 874);
const _m11 = CardKey('m11-149');

Design _design(String id, String name, {int day = 1}) => Design(
  id: id,
  name: name,
  identity: 'OB',
  cardName: 'Lightning Bolt',
  createdAt: DateTime.utc(2026, 11, day),
  frontPath: '/designs/$id-front.png',
  size: const ImageSize(1200, 900),
);

final _alter = _design('a1', 'Bolt alter', day: 1);
final _foil = _design('a2', 'Bolt foil-look', day: 2);

PreviewCard _bolt({Design? design}) => PreviewCard(
  key: design == null ? _m11 : CardKey('perso-${design.id}'),
  originalKey: _m11,
  decklistKey: _m11,
  name: 'Lightning Bolt',
  set: 'm11',
  number: '149',
  qty: 4,
  dfc: false,
  thumbnailUrl: Uri.parse('https://c/normal/m11-149.jpg'),
  identity: 'OB',
  design: design,
);

Printing _printing(String set, String number) => Printing(
  set: set,
  setName: set.toUpperCase(),
  number: number,
  lang: 'en',
  name: 'Lightning Bolt',
  printedName: null,
  artist: 'Christopher Moeller',
  frameEffects: const [],
  releasedAt: DateTime(2010),
  paper: true,
  digital: false,
  thumbnailUrl: Uri.parse('https://c/normal/$set-$number.jpg'),
  layout: 'normal',
);

ForgeState _state({
  List<PreviewCard>? cards,
  CardKey? open,
  List<Design> library = const [],
  CropSession? crop,
}) => ForgeState(
  settings: const ForgeSettings(
    outputDir: '/docs/proxyforge',
    skipUpscale: true,
  ),
  engine: const EngineUnavailable(),
  cache: sampleCache,
  phase: ForgePhase.preview,
  input: const PastedDecklist('4 Lightning Bolt (M11) 149'),
  preview: PreviewState(
    summary: const RunSummary(lineCount: 1, cardCount: 4),
    cards: cards ?? [_bolt()],
    open: open,
    catalogs: {
      'OB': [_printing('slc', '83'), _printing('m11', '149')],
    },
    printings: open == null ? PrintingsLoad.idle : PrintingsLoad.ready,
    designs: DesignLibrary(library),
    crop: crop,
  ),
);

Future<MockForgeCubit> _pump(WidgetTester tester, ForgeState state) async {
  tester.view.physicalSize = _phone;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = MockForgeCubit();
  whenListen(cubit, const Stream<ForgeState>.empty(), initialState: state);
  when(() => cubit.pickDesignImage(fromFiles: any(named: 'fromFiles')))
      .thenAnswer((_) async {});
  when(() => cubit.confirmCrop(any())).thenAnswer((_) async => null);
  await tester.pumpWidget(
    MaterialApp(
      theme: forgeTheme(Brightness.light),
      home: BlocProvider<ForgeCubit>.value(
        value: cubit,
        child: const MobileForgePage(thumbnailImage: fakeThumbnail),
      ),
    ),
  );
  return cubit;
}

/// La feuille ouverte anime ses squelettes sans fin : on avance le temps
/// d'une transition de feuille plutôt que `pumpAndSettle`.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  setUpAll(() => registerFallbackValue(_alter));
  setUp(TestWidgetsFlutterBinding.ensureInitialized);

  group('FT-077 AC-10 — mobile', () {
    testWidgets('The sheet starts with Importer, then the saved designs', (
      tester,
    ) async {
      final cubit = await _pump(
        tester,
        _state(open: _m11, library: [_alter, _foil]),
      );
      // FT-126 (maquette JB) : le bouton « Importer une image » à côté de
      // « Cet exemplaire », puis la catégorie Designs perso dessous.
      expect(find.text('Importer une image'), findsOneWidget);
      expect(find.text('Photos ou fichiers'), findsNothing);
      final import = tester.getTopLeft(find.byKey(MobileKeys.importDesign));
      final foil = tester.getTopLeft(find.byKey(MobileKeys.designTile('a2')));
      final alter = tester.getTopLeft(find.byKey(MobileKeys.designTile('a1')));
      expect(import.dy < foil.dy && foil.dx < alter.dx, isTrue);

      await tester.tap(find.byKey(MobileKeys.designTile('a1')));
      verify(() => cubit.selectDesign(_alter)).called(1);
    });

    testWidgets('Importer offers Photos, Files and Mes designs', (
      tester,
    ) async {
      final cubit = await _pump(tester, _state(open: _m11));
      await tester.tap(find.byKey(MobileKeys.importDesign));
      await settle(tester);
      // FT-102 (MB10) : feuille « Importer une image ».
      expect(find.text('Importer une image'), findsWidgets);
      expect(find.text('Aucun design pour Lightning Bolt'), findsOneWidget);
      expect(find.text('Mes designs'), findsWidgets);
      await tester.tap(find.text('Photothèque'));
      await settle(tester);
      verify(() => cubit.pickDesignImage()).called(1);

      await tester.tap(find.byKey(MobileKeys.importDesign));
      await settle(tester);
      await tester.tap(find.text('Fichiers'));
      await settle(tester);
      verify(() => cubit.pickDesignImage(fromFiles: true)).called(1);
    });

    testWidgets('The crop sheet warns without upscale and confirms', (
      tester,
    ) async {
      final cubit = await _pump(
        tester,
        _state(
          open: _m11,
          crop: CropSession(
            sourcePath: '/u/fan.jpg',
            frame: CropFrame.initial(const ImageSize(500, 700)),
            cardName: 'Lightning Bolt',
            code: 'M11 149',
            suggestedName: 'fan',
            applyTo: 4,
          ),
        ),
      );
      expect(find.text("Cadrer l'image"), findsOneWidget);
      expect(
        find.text('Pincez pour zoomer · glissez pour déplacer'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Sans upscale sur mobile, elle sera floue'),
        findsOneWidget,
      );
      await tester.tap(find.text('Utiliser'));
      verify(() => cubit.confirmCrop('fan')).called(1);
    });

    testWidgets('The grid shows the indicator, or Perso once applied', (
      tester,
    ) async {
      await _pump(tester, _state(library: [_alter, _foil]));
      // FT-126 : Lightning Bolt ×4 est un éventail ; l'indicateur est le sien.
      expect(find.byKey(ForgeKeys.designCount(_m11)), findsOneWidget);

      await _pump(
        tester,
        _state(
          cards: [_bolt(design: _alter)],
          library: [_alter, _foil],
        ),
      );
      expect(find.text('Perso'), findsOneWidget);
      expect(find.text('Bolt alter'), findsOneWidget);
      expect(
        find.byKey(MobileKeys.designCount(const CardKey('perso-a1'))),
        findsNothing,
      );
    });

    testWidgets('The bar opens the Mes designs sheet', (tester) async {
      await _pump(tester, _state(library: [_alter]));
      await tester.tap(find.byKey(MobileKeys.designsButton));
      await tester.pumpAndSettle();
      expect(find.text('Images de cartes'), findsOneWidget);
      expect(find.text('Bolt alter'), findsOneWidget);
    });
  });
}
