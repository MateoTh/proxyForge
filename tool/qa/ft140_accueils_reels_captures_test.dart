// FT-140 : l'accueil réel avant la recherche, pour comparer aux écrans RC de
// la maquette (RC11 à RC13 au téléphone, RC1b et RC10 sur grand écran) et
// mesurer la place du champ dans l'en-tête du bloc « Decklist ».
// Hors suite : lancé à la main
// (`flutter test tool/qa/ft140_accueils_reels_captures_test.dart`), il écrit
// dans refs/recherche-carte/qa/avant/.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/cache_stats.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_keys.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/game_scope.dart';

import '../../test/support/forge_fakes.dart';
import '../../test/support/web_home_support.dart';

class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => {};
}

const _out = 'refs/recherche-carte/qa/avant';
const _deck =
    '1 Kambal, Profiteering Mayor (OTJ) 211\n'
    '4 Lightning Bolt (2ED) 162\n'
    '1 Sol Ring (C21) 263';

ForgeState _state(String text) => const ForgeState(
  settings: ForgeSettings(
    outputDir: '/Users/moi/proxies',
    model: 'upscayl-standard-4x',
    gameIntroSeen: true,
  ),
  engine: readyEngine,
  cache: CacheStats(path: '', bytes: 0, imageCount: 0),
).copyWith(input: text.isEmpty ? const NoDecklist() : PastedDecklist(text));

ImageProvider _thumb(Uri url) => MemoryImage(
  File('refs/maquette/agrandir-img/2ed_162.jpg').readAsBytesSync(),
);

final _key = GlobalKey();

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

  for (final (tag, size, narrow, web) in const [
    ('telephone-app-375x844', Size(375, 844), true, false),
    ('telephone-app-360x640', Size(360, 640), true, false),
    ('web-etroit-375x844', Size(375, 844), true, true),
    ('desktop-1280x720', Size(1280, 720), false, false),
    ('desktop-960x720', Size(960, 720), false, false),
    ('web-1280x800', Size(1280, 800), false, true),
  ]) {
    for (final (label, text) in const [('vide', ''), ('remplie', _deck)]) {
      testWidgets('$tag $label', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          (_) async => null,
        );
        final cubit = _MockCubit();
        whenListen(
          cubit,
          const Stream<ForgeState>.empty(),
          initialState: _state(text),
        );
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: forgeTheme(Brightness.dark, game: GameId.magic).copyWith(
              platform: narrow ? TargetPlatform.iOS : TargetPlatform.macOS,
            ),
            builder: (context, child) => GameScope(
              game: GameId.magic,
              games: const [GameId.magic, GameId.pokemon],
              onSelect: (_) {},
              child: child!,
            ),
            home: BlocProvider<ForgeCubit>.value(
              value: cubit,
              child: RepaintBoundary(
                key: _key,
                child: narrow
                    ? MobileForgePage(
                        isWeb: web,
                        thumbnailImage: _thumb,
                        onHome: web ? null : () {},
                      )
                    : ForgePage(isWeb: web, thumbnailImage: _thumb),
              ),
            ),
          ),
        );
        for (var i = 0; i < 3; i++) {
          await tester.pump(const Duration(milliseconds: 300));
        }
        final field = narrow
            ? MobileKeys.decklistField
            : ForgeKeys.decklistField;
        // ignore: avoid_print
        print('$tag $label champ=${tester.getRect(find.byKey(field))}');
        if (!narrow) {
          final header = find.byKey(ForgeKeys.webDecklistHeader);
          // ignore: avoid_print
          print('  en-tête=${tester.getRect(header)}');
          for (final e
              in find
                  .descendant(of: header, matching: find.byType(RichText))
                  .evaluate()) {
            final p = (e.widget as RichText).text;
            final painter = TextPainter(
              text: p,
              textDirection: TextDirection.ltr,
              maxLines: 1,
            )..layout();
            // ignore: avoid_print
            print('  « ${p.toPlainText()} » ${painter.width.round()} px');
          }
        }
        await tester.runAsync(() async {
          final b =
              _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await b.toImage(pixelRatio: 1);
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          File('$_out/$tag-$label.png')
              .writeAsBytesSync(png!.buffer.asUint8List());
        });
      });
    }
  }
}
