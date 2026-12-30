// FT-140 : les écrans RC1 à RC13, à comparer à la maquette
// (refs/recherche-carte). Hors suite : lancé à la main
// (`flutter test tool/qa/ft140_recherche_captures_test.dart`), il écrit dans
// refs/recherche-carte/qa/apres/.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/card_suggestion.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';

import '../../test/support/card_search_fakes.dart';
import '../../test/support/card_search_pump.dart';
import '../../test/support/web_home_support.dart';

const _out = 'refs/recherche-carte/qa/apres';
const _deck =
    '1 Kambal, Profiteering Mayor (OTJ) 211\n'
    '4 Lightning Bolt (2ED) 162\n'
    '1 Sol Ring (C21) 263';
final _long = [
  for (var i = 1; i < 30; i++) '1 Forest $i',
  '1 Sol Ring (C21) 263',
].join('\n');

ImageProvider _thumb(Uri url) => MemoryImage(
  File('refs/maquette/agrandir-img/2ed_162.jpg').readAsBytesSync(),
);

final _key = GlobalKey();

Future<void> _shot(WidgetTester tester, String name) async {
  await tester.runAsync(() async {
    for (final e in find.byType(Image).evaluate()) {
      await precacheImage((e.widget as Image).image, e);
    }
  });
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.runAsync(() async {
    final b = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await b.toImage(pixelRatio: 1);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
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

  for (final (tag, size, phone, web, light) in const [
    ('desktop-1280x720', Size(1280, 720), false, false, false),
    ('desktop-clair-1280x720', Size(1280, 720), false, false, true),
    ('desktop-960x720', Size(960, 720), false, false, false),
    ('web-1280x800', Size(1280, 800), false, true, false),
    ('telephone-375x844', Size(375, 844), true, false, false),
    ('telephone-360x640', Size(360, 640), true, false, false),
    ('web-etroit-375x844', Size(375, 844), true, true, false),
  ]) {
    for (final state in const [
      'repos',
      'liste',
      'recherche',
      'rien',
      'panne',
      'ajoutee',
      'exemplaires',
    ]) {
      testWidgets('$tag $state', (tester) async {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          (_) async => null,
        );
        final search = FakeCardSearch([
          for (final c in lightCards)
            CardSuggestion(
              name: c.name,
              printedName: c.printedName,
              thumbnailUrl: c == lightCards[2]
                  ? null
                  : Uri.parse('https://c/${c.name.length}.jpg'),
              imageUrl: Uri.parse('https://c/${c.name.length}-l.jpg'),
            ),
        ]);
        final cubit = await pumpCardSearch(
          tester,
          search: search,
          size: size,
          phone: phone,
          isWeb: web,
          brightness: light ? Brightness.light : Brightness.dark,
          text: state == 'ajoutee' ? _long : _deck,
          thumbnails: _thumb,
          boundary: _key,
        );
        switch (state) {
          case 'repos':
            break;
          case 'ajoutee':
            cubit.addCard(lightCards[1]);
            await settle(tester);
          case 'exemplaires':
            cubit.addCard(lightCards[0]);
            await settle(tester);
          default:
            if (state == 'recherche') search.manual = true;

            if (state == 'panne') search.down = true;
            if (phone) {
              await tester.showKeyboard(find.byKey(ForgeKeys.cardSearchField));
              tester.view.viewInsets = const FakeViewPadding(bottom: 300);
              await tester.pump();
            }
            await typeSearch(tester, state == 'rien' ? 'lihgtn' : 'light');
            await tester.pump(const Duration(milliseconds: 300));
            await tester.pump();
        }
        await _shot(tester, '$tag-$state');
      });
    }
  }
}
