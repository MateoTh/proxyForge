import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/magic/http_scryfall_gateway.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/card_tile.dart';

final front = Uri.parse('https://c/normal/front/mh3-250.jpg');
final back = Uri.parse('https://c/normal/back/mh3-250.jpg');

PreviewCard dfc({Uri? backUrl, String number = '250'}) => PreviewCard(
  key: CardKey('mh3-$number'),
  originalKey: const CardKey('mh3-250'),
  name: 'Disciple of Freyalise // Garden of Freyalise',
  set: 'mh3',
  number: number,
  qty: 1,
  dfc: true,
  thumbnailUrl: front,
  backThumbnailUrl: backUrl,
  identity: 'O',
);

/// FT-084 : la face montrée vient de l'état (`PreviewState.flipped`, clé
/// de la tuile) ; [flipped] joue ce rôle ici, le badge le bascule comme
/// `ForgeCubit.toggleFace`.
Widget _wrap(PreviewCard card, VoidCallback onTap, {Set<CardKey>? flipped}) {
  final state = flipped ?? <CardKey>{};
  return MaterialApp(
    theme: forgeTheme(Brightness.light),
    home: Scaffold(
      body: Center(
        child: SizedBox(
          width: 180,
          child: StatefulBuilder(
            builder: (context, setState) => CardTile(
              card: card,
              thumbnailImage: (url) => NetworkImage(url.toString()),
              open: false,
              onTap: onTap,
              flipped: state.contains(card.key),
              onFlip: () => setState(() {
                if (!state.remove(card.key)) state.add(card.key);
              }),
            ),
          ),
        ),
      ),
    ),
  );
}

Finder shows(Uri url) => find.byWidgetPredicate(
  (w) => w is Image && w.image == NetworkImage(url.toString()),
);

void main() {
  testWidgets('FT-064 AC-3 - The ⧉ badge flips the tile to the back and back', (
    tester,
  ) async {
    var opened = 0;
    await tester.pumpWidget(_wrap(dfc(backUrl: back), () => opened++));
    expect(shows(front), findsOneWidget);
    expect(find.byTooltip('Voir le verso'), findsOneWidget);

    await tester.tap(find.byKey(ForgeKeys.cardFlip(const CardKey('mh3-250'))));
    await tester.pump();
    expect(shows(back), findsOneWidget);
    expect(shows(front), findsNothing);
    expect(find.byTooltip('Voir le recto'), findsOneWidget);
    expect(opened, 0, reason: "le badge n'ouvre pas les impressions");

    await tester.tap(find.byKey(ForgeKeys.cardFlip(const CardKey('mh3-250'))));
    await tester.pump();
    expect(shows(front), findsOneWidget);

    await tester.tap(find.text('MH3 250'));
    expect(opened, 1, reason: 'le reste de la tuile ouvre toujours');
  });

  testWidgets('FT-064 AC-3 - Without a back thumbnail the badge is inert', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(dfc(), () {}));
    expect(find.byType(DfcBadge), findsOneWidget);
    expect(
      find.byKey(ForgeKeys.cardFlip(const CardKey('mh3-250'))),
      findsNothing,
    );
    expect(find.byTooltip('Voir le verso'), findsNothing);
  });

  testWidgets('FT-064 AC-3 - Another printing resets the tile to the front', (
    tester,
  ) async {
    final flipped = <CardKey>{};
    await tester.pumpWidget(_wrap(dfc(backUrl: back), () {}, flipped: flipped));
    await tester.tap(find.byKey(ForgeKeys.cardFlip(const CardKey('mh3-250'))));
    await tester.pump();
    expect(shows(back), findsOneWidget);

    // Même état retourné, autre impression : sa clé n'y est pas.
    await tester.pumpWidget(
      _wrap(
        dfc(backUrl: back, number: '999'),
        () {},
        flipped: flipped,
      ),
    );
    expect(shows(front), findsOneWidget);
  });

  // Retour de Matéo (2026-12-10) : sur desktop, la planche de l'accueil
  // montrait la première impression au lieu de celle indiquée. L'image
  // `api.scryfall.com/cards/<set>/<n>?format=image` répond 400 sans
  // `Accept` (que `NetworkImage` natif n'envoie pas) ; le repli prenait la
  // main.
  group('FT-105 — images de l\'API Scryfall', () {
    test('An api.scryfall.com image sends Accept and the User-Agent', () {
      final image = cardThumbnail(
        Uri.parse(
          'https://api.scryfall.com/cards/c21/263?format=image&version=normal',
        ),
      ) as NetworkImage;
      expect(image.headers?['Accept'], 'image/*');
      expect(image.headers?['User-Agent'], startsWith('proxyforge/'));
    });

    test('Same User-Agent as the Scryfall gateway', () {
      expect(scryfallImageHeaders['User-Agent'], HttpScryfallGateway.userAgent);
    });

    test('A CDN image sends nothing more', () {
      final image = cardThumbnail(
        Uri.parse('https://cards.scryfall.io/normal/front/a/b.jpg'),
      ) as NetworkImage;
      expect(image.headers, isNull);
    });
  });

  group('FT-077 — vignettes locales', () {
    test('a file URI is read from disk, a Scryfall URL from the network', () {
      final local = cardThumbnail(Uri.file('/designs/a1-front.png'));
      expect(local, isA<FileImage>());
      expect((local as FileImage).file.path, '/designs/a1-front.png');
      expect(
        cardThumbnail(Uri.parse('https://cards.scryfall.io/normal/x.jpg')),
        isA<NetworkImage>(),
      );
    });
  });
}
