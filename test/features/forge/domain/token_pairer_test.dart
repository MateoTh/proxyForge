import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/related_part.dart';
import 'package:proxyforge/features/forge/domain/token_pairer.dart';

const t = CardKey('tafr-15');
const s = CardKey('tmkc-3');
const f = CardKey('tsoc-27');
const e = CardKey('tcmm-80');
const r = CardKey('tltr-H13');

const innkeeper = CardKey('afr-200');
const elspeth = CardKey('mkc-62');
const goose = CardKey('eld-160');

PairableToken token(
  CardKey key,
  int qty, {
  Set<CardKey> creators = const {},
  CardKind kind = CardKind.token,
  bool dfc = false,
}) =>
    PairableToken(key: key, qty: qty, kind: kind, dfc: dfc, creators: creators);

final deck = [
  token(t, 3, creators: {innkeeper}),
  token(s, 2, creators: {elspeth}),
  token(f, 1, creators: {goose}),
  token(e, 1, kind: CardKind.emblem),
  token(r, 1, dfc: true),
];

void main() {
  group('pairTokens (FT-023)', () {
    test('AC-4 - Greedy pairing in order; emblems and DFC stay single', () {
      expect(pairTokens(deck), const [
        TokenPairing(front: t, back: s, qty: 2),
        TokenPairing(front: t, back: f, qty: 1),
        TokenPairing(front: e, back: null, qty: 1),
        TokenPairing(front: r, back: null, qty: 1),
      ]);
    });

    test('AC-4 - A token is never paired with itself', () {
      expect(pairTokens([token(t, 4)]), const [
        TokenPairing(front: t, back: null, qty: 4),
      ]);
    });

    test('AC-4 - Tokens created by the same card are not paired together', () {
      expect(
        pairTokens([
          token(t, 1, creators: {innkeeper}),
          token(f, 1, creators: {innkeeper}),
        ]),
        const [
          TokenPairing(front: t, back: null, qty: 1),
          TokenPairing(front: f, back: null, qty: 1),
        ],
      );
      expect(
        pairTokens([
          token(t, 1, creators: {innkeeper}),
          token(f, 1, creators: {innkeeper, goose}),
          token(s, 1, creators: {elspeth}),
        ]),
        const [
          TokenPairing(front: t, back: s, qty: 1),
          TokenPairing(front: f, back: null, qty: 1),
        ],
        reason: 'Treasure skips Food (shared creator) and takes Soldier',
      );
    });

    test('AC-4 - A pinned back is honoured first, the rest is automatic', () {
      expect(pairTokens(deck, pinned: {t: f}), const [
        TokenPairing(front: t, back: f, qty: 1),
        TokenPairing(front: t, back: s, qty: 2),
        TokenPairing(front: e, back: null, qty: 1),
        TokenPairing(front: r, back: null, qty: 1),
      ]);
    });

    test('AC-4 - A null pin locks a token single-sided', () {
      expect(pairTokens(deck, pinned: {t: null}), const [
        TokenPairing(front: t, back: null, qty: 3),
        TokenPairing(front: s, back: f, qty: 1),
        TokenPairing(front: s, back: null, qty: 1),
        TokenPairing(front: e, back: null, qty: 1),
        TokenPairing(front: r, back: null, qty: 1),
      ]);
    });

    test('AC-4 - Pins to unknown or exhausted tokens are ignored', () {
      expect(
        pairTokens(
          [token(t, 1), token(s, 1)],
          pinned: {t: const CardKey('zz-1')},
        ),
        const [TokenPairing(front: t, back: s, qty: 1)],
      );
      expect(pairTokens(const []), isEmpty);
    });
  });
}
