import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/deck_archive_codec.dart';
import 'package:proxyforge/features/forge/domain/deck_archive/deck_archive.dart';
import 'package:proxyforge/features/forge/domain/decklist_export.dart';
import 'package:proxyforge/features/forge/domain/decklist_parser.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/models/related_part.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';

/// FT-139 AC-6 : l'exception sort avec le deck et y revient.
ResolvedCard _card(
  String key,
  String name, {
  bool dfc = true,
  CardKind kind = CardKind.card,
}) => ResolvedCard(
  key: CardKey(key),
  name: name,
  faces: [
    CardFace(side: FaceSide.front, imageUrl: Uri.parse('https://c/$key.png')),
    if (dfc)
      CardFace(
        side: FaceSide.back,
        imageUrl: Uri.parse('https://c/$key-b.png'),
      ),
  ],
  identity: name,
  set: key.split('-').first,
  number: key.split('-').last,
  kind: kind,
);

void main() {
  const parser = DecklistParser();

  String export(String text, List<ResolvedCard> cards) => printedDecklist(
    parser.parse(text).entries,
    {for (final c in cards) c.key: c},
  );

  test('the printed decklist: each line with its own sides, read back', () {
    final cards = [_card('khm-114', 'Valki'), _card('khm-286', 'Valki')];
    final out = export(
      '1 Valki (KHM) 114\n'
      '1 Valki (KHM) 286 [côtés: arrière]\n'
      '1 Valki (KHM) 114 [côtés: arrière]\n'
      '1 Valki (KHM) 114\n',
      cards,
    );
    expect(
      out,
      '2 Valki (KHM) 114\n'
      '1 Valki (KHM) 286 [côtés: arrière]\n'
      '1 Valki (KHM) 114 [côtés: arrière]\n',
    );
    expect(parser.parse(out).entries.map((e) => e.sides), [
      null,
      TwoSidedPrint.back,
      TwoSidedPrint.back,
    ]);
  });

  test('a one-sided card and a token carry nothing', () {
    expect(
      export('1 Sol Ring (C21) 263 [côtés: avant]\n', [
        _card('c21-263', 'Sol Ring', dfc: false),
      ]),
      '1 Sol Ring (C21) 263\n',
    );
    expect(
      export('1 Incubator (TMOM) 14 [côtés: avant]\n', [
        _card('tmom-14', 'Incubator', kind: CardKind.token),
      ]),
      isNot(contains('côtés')),
    );
  });

  test('Scenario: aller-retour par le ZIP', () {
    const decklist = '2 Valki, God of Lies (KHM) 114 [côtés: arrière]\n';
    final read = decodeDeckArchive(
      encodeDeckArchive(
        const DeckArchive(game: GameId.magic, decklist: decklist, designs: []),
      ),
      games: const {GameId.magic},
    );
    expect(read.decklist, decklist);
    expect(
      parser.parse(read.decklist).entries.single.sides,
      TwoSidedPrint.back,
    );
  });
}
