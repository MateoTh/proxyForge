// FT-138 : la section MPC Autofill du choix des arts (maquette
// refs/mpc-autofill, écrans MP1 à MP16), desktop et téléphone, sombre et clair.
// Les images « de la communauté » sont celles de la maquette `agrandir` :
// la capture vérifie le thème et la mise en page, sans aucune requête.
// Hors suite : lancé à la main
// (`flutter test tool/qa/ft138_captures_test.dart`), il écrit dans
// refs/mpc-autofill/qa/app/ (ou dans `--dart-define=OUT=…`).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/card_details.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/domain/models/related_part.dart';
import 'package:proxyforge/features/forge/domain/mpc/mpc_filters.dart';
import 'package:proxyforge/features/forge/domain/mpc/mpc_image.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_keys.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/game_scope.dart';
import 'package:proxyforge/features/forge/presentation/widgets/warnings_bar.dart';

import '../../test/support/forge_fakes.dart';
import '../../test/support/web_home_support.dart';

class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => const {};

  @override
  Future<void> toggleMpc() async {}

  @override
  bool get mpcThumbnailsRefused => false;
}

const _imgDir = 'refs/maquette/agrandir-img';
const _out = String.fromEnvironment(
  'OUT',
  defaultValue: 'refs/mpc-autofill/qa/app',
);

/// Le deck : (nom, édition, numéro, quantité, double face, identité).
const _deck = [
  ('Kambal, Profiteering Mayor', 'otj', '211', 1, false, 'O-kambal'),
  ('Baron Bertram Graywater', 'otj', '195', 1, false, 'O-baron'),
  ('Lightning Bolt', '2ed', '162', 4, false, 'O-bolt'),
  ('Valki, God of Lies', 'khm', '114', 1, true, 'O-valki'),
  ('Adrix and Nev, Twincasters', 'c21', '336', 2, false, 'O-adrix'),
  ('Nadier’s Nightblade', 'cmm', '641', 1, false, 'O-nadier'),
  ('Jeweled Lotus', 'cmr', '319', 1, false, 'O-lotus'),
  ('Arcane Signet', 'cmr', '297', 1, false, 'O-signet'),
];

const _art = [
  'mh3_275',
  'blc_184',
  'avr_86',
  'm21_127',
  'war_204',
  'rna_185',
  'iko_9',
  'war_94',
];

Printing _printing(String name, String set, String number, int year) =>
    Printing(
      set: set,
      setName: set.toUpperCase(),
      number: number,
      lang: 'en',
      name: name,
      printedName: null,
      artist: 'Christopher Rush',
      frameEffects: const [],
      releasedAt: DateTime(year),
      paper: true,
      digital: false,
      thumbnailUrl: Uri.parse('https://c/normal/${set}_$number.jpg'),
      layout: 'normal',
    );

final _catalogs = {
  'O-bolt': [
    _printing('Lightning Bolt', '2ed', '162', 1993),
    _printing('Lightning Bolt', 'sta', '42', 2021),
    _printing('Lightning Bolt', 'cmm', '175', 2022),
    _printing('Lightning Bolt', 'cmr', '41', 2010),
  ],
  'O-valki': [_printing('Valki, God of Lies', 'khm', '114', 2021)],
  'O-kambal': [_printing('Kambal, Profiteering Mayor', 'otj', '211', 2024)],
};

PreviewCard _card((String, String, String, int, bool, String) e, {int? qty}) {
  final (name, set, number, q, dfc, identity) = e;
  final url = Uri.parse('https://c/normal/${set}_$number.jpg');
  return PreviewCard(
    key: CardKey('$set-$number'),
    originalKey: CardKey('$set-$number'),
    name: name,
    set: set,
    number: number,
    qty: qty ?? q,
    dfc: dfc,
    thumbnailUrl: url,
    backThumbnailUrl: dfc ? url : null,
    identity: identity,
    details: CardDetails(
      faceNames: dfc ? [name, 'Tibalt, Cosmic Impostor'] : const [],
    ),
  );
}

const _creators = [
  ('Dom', 1200, false),
  ('Lune', 1210, true),
  ('Okto', 800, false),
  ('Brask', 1200, false),
  ('Vela', 600, true),
  ('Tomte', 800, false),
  ('Quill', 310, false),
  ('Nyx', 1200, false),
];

List<MpcImage> _images(int n) => [
  for (var i = 0; i < n; i++)
    MpcImage(
      id: 'm$i',
      name: 'Lightning Bolt (${_creators[i % 8].$1})',
      creator: _creators[i % 8].$1,
      dpi: _creators[i % 8].$2,
      tags: [if (_creators[i % 8].$3) MpcImage.customArtTag],
    ),
];

MpcSection _ready(
  int n, {
  // L'ordre de la maquette ; celui de l'app au départ a sa capture.
  MpcFilters filters = const MpcFilters(sort: MpcSort.catalog),
  String card = 'Lightning Bolt',
}) => MpcSection(
  open: true,
  load: MpcLoad.ready,
  results: {card: _images(n)},
  filters: filters,
);

/// MP12 : un jeton ouvert, deux exemplaires, le second en image MPC.
ForgeState _token() {
  const treasure = ('Treasure', 'otj', '195', 2, false, 'O-treasure');
  final plain = _card(treasure, qty: 1);
  final dressed = plain.withMpc(front: _images(1).single.art, back: null);
  final base = _state(_ready(204, card: 'Treasure'));
  return base.copyWith(
    preview: base.preview!.copyWith(
      tokens: [
        for (final c in [plain, dressed])
          PreviewToken(card: c, kind: CardKind.token, enabled: true),
      ],
      open: dressed.key,
      openCopy: const CopyRef('O-treasure', 1),
    ),
  );
}

/// [dressed] : exemplaires de Lightning Bolt au premier art MPC.
ForgeState _state(
  MpcSection? mpc, {
  int dressed = 0,
  String open = 'O-bolt',
  int copy = 0,
  Set<ArtCategory> collapsed = const {ArtCategory.printings},
  PreviewUndo? undo,
}) {
  final cards = [
    for (final e in _deck)
      if (e.$6 != 'O-bolt' || dressed < 4)
        _card(e, qty: e.$6 == 'O-bolt' ? 4 - dressed : null),
  ];
  if (dressed > 0) {
    cards.insert(
      dressed == 4 ? 2 : 3,
      _card(
        _deck[2],
        qty: dressed,
      ).withMpc(front: _images(1).single.art, back: null),
    );
  }
  final group = cards.where((c) => c.identity == open).toList();
  final slots = [
    for (final g in group)
      for (var i = 0; i < g.qty; i++) g.key,
  ];
  final total = cards.fold(0, (n, c) => n + c.qty);
  return const ForgeState(
    settings: ForgeSettings(outputDir: '/out', model: 'upscayl-standard-4x'),
    engine: readyEngine,
    cache: sampleCache,
  ).copyWith(
    phase: ForgePhase.preview,
    input: const FileDecklist(name: 'deck-test.txt', text: '…'),
    collapsed: collapsed,
    preview: PreviewState(
      summary: RunSummary(lineCount: cards.length, cardCount: total),
      cards: cards,
      catalogs: _catalogs,
      open: slots[copy],
      openCopy: slots.length > 1 ? CopyRef(open, copy) : null,
      printings: PrintingsLoad.ready,
      mpc: mpc,
      undo: undo,
      fill: SheetFill(
        cards: total,
        perSheet: 9,
        sheets: (total + 8) ~/ 9,
        free: (9 - total % 9) % 9,
        paper: 'A4',
      ),
    ),
  );
}

final _bytes = <String, Uint8List>{};

ThumbnailBuilder _thumb({String? failing}) => (url) {
  final id = url.queryParameters['id'];
  if (id != null && id == failing) return const FailingImage();
  final file = id == null
      ? url.pathSegments.last
      : '${_art[int.parse(id.substring(1)) % 8]}.jpg';
  return MemoryImage(
    _bytes.putIfAbsent(file, () => File('$_imgDir/$file').readAsBytesSync()),
  );
};

typedef ThumbnailBuilder = ImageProvider Function(Uri url);

final _key = GlobalKey();

Future<void> _shoot(
  WidgetTester tester,
  String name, {
  double pixelRatio = 1,
}) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(() async {
      for (final e in find.byType(Image).evaluate()) {
        await precacheImage((e.widget as Image).image, e, onError: (_, _) {});
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pump(const Duration(milliseconds: 300));
  }
  await tester.runAsync(() async {
    final boundary =
        _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: pixelRatio);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
}

Future<void> _desktop(
  WidgetTester tester, {
  required String name,
  required ForgeState state,
  Brightness brightness = Brightness.dark,
  Size size = const Size(1280, 720),
  String? failing,
  Future<void> Function()? before,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (_) async => null,
  );
  final cubit = _MockCubit();
  whenListen(cubit, const Stream<ForgeState>.empty(), initialState: state);
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: forgeTheme(brightness).copyWith(platform: TargetPlatform.macOS),
      builder: (context, child) => GameScope(
        game: GameId.magic,
        games: const [GameId.magic],
        onSelect: (_) {},
        child: RepaintBoundary(key: _key, child: child),
      ),
      home: BlocProvider<ForgeCubit>.value(
        value: cubit,
        child: ForgePage(
          thumbnailImage: _thumb(failing: failing),
          isWeb: false,
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
  await before?.call();
  await _shoot(tester, name);
  expect(tester.takeException(), isNull);
  await tester.pump(const Duration(seconds: 7));
}

Finder _tile(String id) => find.byKey(ForgeKeys.mpcTile(id));

/// La même carte là où le jeu n'a pas le catalogue : son impression, et
/// l'art gardé sur la ligne.
PreviewCard _kept(PreviewCard c) {
  final plain = _card(_deck[2]);
  return PreviewCard(
    key: c.key,
    decklistKey: plain.key,
    originalKey: plain.originalKey,
    name: plain.name,
    set: plain.set,
    number: plain.number,
    qty: c.qty,
    dfc: false,
    thumbnailUrl: plain.thumbnailUrl,
    identity: plain.identity,
    keptMpc: (front: c.mpc, back: c.mpcBack),
  );
}

Future<void> _phone(
  WidgetTester tester, {
  required String name,
  required ForgeState state,
  Brightness brightness = Brightness.dark,
  Size size = const Size(390, 844),
  String? failing,
  Finder? scrollTo,
  Future<void> Function()? before,
}) async {
  tester.view.physicalSize = size * 2;
  tester.view.devicePixelRatio = 2;
  tester.view.padding = const FakeViewPadding(top: 94, bottom: 68);
  tester.view.viewPadding = const FakeViewPadding(top: 94, bottom: 68);
  addTearDown(tester.view.reset);
  final cubit = _MockCubit();
  whenListen(cubit, const Stream<ForgeState>.empty(), initialState: state);
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: forgeTheme(brightness).copyWith(platform: TargetPlatform.iOS),
      builder: (context, child) => GameScope(
        game: GameId.magic,
        games: const [GameId.magic],
        onSelect: (_) {},
        child: RepaintBoundary(key: _key, child: child),
      ),
      home: BlocProvider<ForgeCubit>.value(
        value: cubit,
        child: MobileForgePage(
          thumbnailImage: _thumb(failing: failing),
          isWeb: false,
          onHome: () {},
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
  if (scrollTo != null) {
    await tester.scrollUntilVisible(
      scrollTo,
      120,
      scrollable: find
          .descendant(
            of: find.byKey(MobileKeys.sheetBody),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pump();
  }
  await before?.call();
  await _shoot(tester, name, pixelRatio: 1.5);
  expect(tester.takeException(), isNull);
  await tester.pump(const Duration(seconds: 7));
  await tester.pumpWidget(const SizedBox.shrink());
}

void main() {
  setUpAll(() async {
    await loadBundledFonts();
    final icons = File(
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
    await (FontLoader(
          'MaterialIcons',
        )..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync()))))
        .load();
    Directory(_out).createSync(recursive: true);
  });

  const filtered = MpcFilters(
    minimumDpi: 800,
    withoutCustomArt: true,
    sort: MpcSort.resolution,
  );
  final screens = <String, ForgeState>{
    'mp1-repliee': _state(const MpcSection(), collapsed: const {}),
    'mp2-recherche': _state(
      const MpcSection(open: true, load: MpcLoad.loading),
    ),
    'mp3-resultats': _state(_ready(412)),
    'mp3-tri-de-depart': _state(_ready(412, filters: MpcFilters.none)),
    'mp4-filtres': _state(_ready(412, filters: filtered)),
    'mp6-choisi': _state(_ready(412), dressed: 1, copy: 3),
    'mp7-deja-applique': _state(_ready(412), dressed: 1),
    'mp8-vide': _state(
      _ready(0, card: 'Kambal, Profiteering Mayor'),
      open: 'O-kambal',
    ),
    'mp9-vide-filtre': _state(
      _ready(
        412,
        filters: const MpcFilters(minimumDpi: 1200, creator: 'Quill'),
      ),
    ),
    'mp10-panne': _state(const MpcSection(open: true, load: MpcLoad.failed)),
    'h3-refus': _state(const MpcSection(open: true, load: MpcLoad.refused)),
    'h4-deux-faces': _state(
      _ready(96, card: 'Valki, God of Lies'),
      open: 'O-valki',
    ),
    'mp12-jeton': _token(),
    'mp16-aux-n': _state(_ready(412), dressed: 4),
  };
  for (final MapEntry(key: name, value: state) in screens.entries) {
    testWidgets('1280x720 $name', (tester) async {
      for (final b in Brightness.values) {
        await _desktop(
          tester,
          name: '1280x720-$name-${b.name}',
          state: state,
          brightness: b,
        );
        await tester.pumpWidget(const SizedBox.shrink());
      }
    });
  }

  // Le téléphone : la section est sous les impressions, repliées comme sur
  // la maquette.
  final head = find.byKey(MobileKeys.sheetCategory(ArtCategory.mpc));
  final phone = <String, (ForgeState, Finder?)>{
    'mp13-repliee': (_state(const MpcSection()), null),
    'mp14-resultats': (_state(_ready(412)), head),
    'mp14-grille': (_state(_ready(412), dressed: 1), _tile('m4')),
    'mp14-choisi': (_state(_ready(412), dressed: 1, copy: 3), null),
    'mp14-afficher-plus': (_state(_ready(1426)), find.byKey(ForgeKeys.mpcMore)),
    'mp14-deux-faces': (
      _state(_ready(96, card: 'Valki, God of Lies'), open: 'O-valki'),
      head,
    ),
    'mp14-jeton': (_token(), head),
    'mp15-recherche': (
      _state(const MpcSection(open: true, load: MpcLoad.loading)),
      head,
    ),
    'mp15-panne': (
      _state(const MpcSection(open: true, load: MpcLoad.failed)),
      find.byKey(ForgeKeys.mpcRetry),
    ),
    'mp15-refus': (
      _state(const MpcSection(open: true, load: MpcLoad.refused)),
      head,
    ),
    'mp15-vide': (
      _state(_ready(0, card: 'Kambal, Profiteering Mayor'), open: 'O-kambal'),
      head,
    ),
    'mp15-vide-filtre': (screens['mp9-vide-filtre']!, head),
  };
  for (final MapEntry(key: name, value: (state, to)) in phone.entries) {
    testWidgets('390x844 $name', (tester) async {
      for (final b in Brightness.values) {
        await _phone(
          tester,
          name: '390x844-$name-${b.name}',
          state: state,
          brightness: b,
          scrollTo: to,
        );
      }
    });
  }

  testWidgets('390x844 loupe, menu, image en panne', (tester) async {
    final base = _state(_ready(412), dressed: 1, copy: 3);
    final zoomed = base.copyWith(
      preview: base.preview!.copyWith(
        zoom: ZoomSession(
          mode: ZoomMode.mpc,
          card: base.preview!.open!,
          image: base.preview!.zoomMpcImages[1].id,
        ),
      ),
    );
    for (final b in Brightness.values) {
      await _phone(
        tester,
        name: '390x844-loupe-${b.name}',
        state: zoomed,
        brightness: b,
      );
    }
    await _phone(
      tester,
      name: '360x640-loupe-dark',
      state: zoomed,
      size: const Size(360, 640),
    );
    await _phone(
      tester,
      name: '390x844-menu-createur-dark',
      state: _state(_ready(412)),
      scrollTo: find.byKey(ForgeKeys.mpcCreator),
      before: () async {
        await tester.tap(find.byKey(ForgeKeys.mpcCreator));
        await tester.pump();
      },
    );
    await _phone(
      tester,
      name: '390x844-image-en-panne-dark',
      state: _state(_ready(412)),
      failing: 'm2',
      scrollTo: _tile('m2'),
    );
    for (final n in ['mp14-resultats', 'mp15-panne']) {
      await _phone(
        tester,
        name: '360x640-$n-dark',
        state: phone[n]!.$1,
        scrollTo: phone[n]!.$2,
        size: const Size(360, 640),
      );
    }
  });

  // H2 : le site et la version de store.
  testWidgets('1280x720 h2 — arts indisponibles', (tester) async {
    final base = _state(null, dressed: 3);
    final preview = base.preview!;
    final here = base.copyWith(
      preview: preview.copyWith(
        open: null,
        openCopy: null,
        cards: [for (final c in preview.cards) c.hasMpc ? _kept(c) : c],
      ),
    );
    for (final b in Brightness.values) {
      await _desktop(
        tester,
        name: '1280x720-h2-indisponible-${b.name}',
        state: here,
        brightness: b,
        before: () async {
          await tester.tap(find.byType(WarningsBar));
          await tester.pump();
        },
      );
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('mp5 — Afficher plus', (tester) async {
    await _desktop(
      tester,
      name: '1280x720-mp5-afficher-plus-dark',
      state: _state(_ready(1426)),
      before: () async {
        await tester.dragUntilVisible(
          find.byKey(ForgeKeys.mpcMore),
          find.byKey(ForgeKeys.mpcStrip),
          const Offset(-500, 0),
        );
        await tester.drag(
          find.byKey(ForgeKeys.mpcStrip),
          const Offset(-600, 0),
        );
        await tester.pump();
      },
    );
  });

  testWidgets('loupe — une image agrandie', (tester) async {
    final base = _state(_ready(412), dressed: 1, copy: 3);
    final preview = base.preview!;
    await _desktop(
      tester,
      name: '1280x720-loupe-dark',
      state: base.copyWith(
        preview: preview.copyWith(
          zoom: ZoomSession(
            mode: ZoomMode.mpc,
            card: preview.open!,
            image: preview.zoomMpcImages[1].id,
          ),
        ),
      ),
    );
  });

  testWidgets('mp6 — « Aux 4 » au survol', (tester) async {
    await _desktop(
      tester,
      name: '1280x720-mp6-survol-dark',
      state: _state(_ready(412), dressed: 1, copy: 3),
      before: () async {
        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        await mouse.addPointer(location: Offset.zero);
        addTearDown(mouse.removePointer);
        await mouse.moveTo(
          tester.getCenter(find.byKey(ForgeKeys.mpcTile('m2'))),
        );
        await tester.pump();
      },
    );
  });

  testWidgets('mp11 — une image en panne', (tester) async {
    await _desktop(
      tester,
      name: '1280x720-mp11-image-en-panne-dark',
      state: _state(_ready(412)),
      failing: 'm2',
    );
  });

  testWidgets('menus ouverts', (tester) async {
    for (final (key, name) in [
      (ForgeKeys.mpcResolution, 'menu-definition'),
      (ForgeKeys.mpcCreator, 'menu-createur'),
      (ForgeKeys.mpcSort, 'menu-tri'),
    ]) {
      await _desktop(
        tester,
        name: '1280x720-$name-dark',
        state: _state(_ready(412)),
        before: () async {
          await tester.tap(find.byKey(key));
          await tester.pump();
        },
      );
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('clair et petites fenêtres', (tester) async {
    await _desktop(
      tester,
      name: '1280x720-mp4-filtres-light',
      state: _state(_ready(412, filters: filtered)),
      brightness: Brightness.light,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    for (final size in const [Size(960, 680), Size(800, 600)]) {
      final tag = '${size.width.toInt()}x${size.height.toInt()}';
      for (final n in ['mp1-repliee', 'mp3-resultats', 'mp10-panne']) {
        await _desktop(
          tester,
          name: '$tag-$n-dark',
          state: screens[n]!,
          size: size,
        );
        await tester.pumpWidget(const SizedBox.shrink());
      }
    }
  });
}
