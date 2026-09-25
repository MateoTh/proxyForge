import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_keys.dart';
import 'package:proxyforge/features/forge/presentation/mobile/widgets/mobile_card_tile.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/card_tile.dart';

final front = Uri.parse('https://c/normal/front/mh3-250.jpg');
final back = Uri.parse('https://c/normal/back/mh3-250.jpg');

PreviewCard card({required bool dfc, Uri? backUrl}) => PreviewCard(
  key: const CardKey('mh3-250'),
  originalKey: const CardKey('mh3-250'),
  name: 'Disciple of Freyalise // Garden of Freyalise',
  set: 'mh3',
  number: '250',
  qty: 1,
  dfc: dfc,
  thumbnailUrl: front,
  backThumbnailUrl: backUrl,
);

Widget _wrap(PreviewCard card, VoidCallback onTap) => MaterialApp(
  theme: forgeTheme(Brightness.light),
  home: Scaffold(
    body: Center(
      child: SizedBox(
        width: 160,
        child: MobileCardTile(
          card: card,
          thumbnailImage: (url) => NetworkImage(url.toString()),
          open: false,
          onTap: onTap,
        ),
      ),
    ),
  ),
);

Finder shows(Uri url) => find.byWidgetPredicate(
  (w) => w is Image && w.image == NetworkImage(url.toString()),
);

void main() {
  testWidgets('FT-064 AC-4 - Tapping the badge flips a mobile DFC tile', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _wrap(card(dfc: true, backUrl: back), () => taps++),
    );
    expect(find.byType(DfcBadge), findsOneWidget);
    expect(shows(front), findsOneWidget);

    final flip = find.byKey(MobileKeys.cardFlip(const CardKey('mh3-250')));
    await tester.tap(flip);
    await tester.pump();
    expect(shows(back), findsOneWidget);
    expect(taps, 0, reason: "le badge n'ouvre pas la feuille des impressions");

    await tester.tap(flip);
    await tester.pump();
    expect(shows(front), findsOneWidget);
  });

  testWidgets('FT-064 AC-4 - A single-faced card has no badge', (tester) async {
    await tester.pumpWidget(_wrap(card(dfc: false), () {}));
    expect(find.byType(DfcBadge), findsNothing);
  });
}
