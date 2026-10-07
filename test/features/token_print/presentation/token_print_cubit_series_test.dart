import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/token_print/domain/models/token_art.dart';
import 'package:proxyforge/features/token_print/domain/ticket_series.dart';
import 'package:proxyforge/features/token_print/presentation/cubit/token_print_cubit.dart';
import 'package:proxyforge/features/token_print/presentation/cubit/token_print_state.dart';

import '../../../support/token_print_fakes.dart';

/// FT-071 AC-1 à AC-4 : recherche, aperçu, série, bande.
void main() {
  late TokenPrintHarness h;
  late TokenPrintCubit cubit;

  setUp(() {
    h = TokenPrintHarness();
    cubit = h.build();
  });

  tearDown(() => cubit.close());

  Future<TokenArt> searchAndPreview(String query, {int index = 0}) async {
    await cubit.search(query);
    final art = cubit.state.results[index];
    await cubit.openPreview(art);
    return art;
  }

  group('FT-071 AC-1 — recherche', () {
    test('AC-1 - loading then done with Scryfall order, exact first', () async {
      final states = <TokenPrintState>[];
      final sub = cubit.stream.listen(states.add);

      await cubit.search('  goblin ');
      await sub.cancel();

      expect(states.first.searchStatus, TokenSearchStatus.loading);
      expect(states.first.query, 'goblin');
      expect(cubit.state.searchStatus, TokenSearchStatus.done);
      expect(cubit.state.results, hasLength(6));
      expect(cubit.state.results.first.name, 'Goblin');
      expect(cubit.state.isSearching, isTrue);
    });

    test('AC-1 - no result is done with an empty list', () async {
      await cubit.search('zzzz');

      expect(cubit.state.searchStatus, TokenSearchStatus.done);
      expect(cubit.state.results, isEmpty);
    });

    test('AC-1 - Scryfall error fails, retry searches again', () async {
      h.gateway.error = scryfallDown;
      await cubit.search('goblin');
      expect(cubit.state.searchStatus, TokenSearchStatus.failed);

      h.gateway.error = null;
      await cubit.retrySearch();

      expect(cubit.state.searchStatus, TokenSearchStatus.done);
      expect(h.gateway.queries, ['goblin', 'goblin']);
    });

    test('AC-1 - blank query and clearSearch go back to idle', () async {
      await cubit.search('goblin');
      await cubit.search('   ');
      expect(cubit.state.searchStatus, TokenSearchStatus.idle);
      expect(cubit.state.query, '');

      await cubit.search('goblin');
      cubit.clearSearch();
      expect(cubit.state.searchStatus, TokenSearchStatus.idle);
      expect(cubit.state.results, isEmpty);
      expect(cubit.state.isSearching, isFalse);
    });

    test('AC-1 - a late answer for an old query is ignored', () async {
      final slow = Completer<List<Map<String, Object?>>>();
      h.gateway.pending['goblin'] = slow;

      final first = cubit.search('goblin');
      await cubit.search('treasure');
      slow.complete(tokenFixture('search_goblin'));
      await first;

      expect(cubit.state.query, 'treasure');
      expect(cubit.state.results.first.name, 'Treasure');
    });
  });

  group('FT-071 AC-2 — aperçu', () {
    test('AC-2 - loading, then ready with the composed ticket', () async {
      await cubit.search('treasure');
      final art = cubit.state.results.first;
      final opening = cubit.openPreview(art);

      expect(cubit.state.preview!.status, TicketPreviewStatus.loading);
      expect(cubit.state.preview!.quantity, 1);
      await opening;

      final preview = cubit.state.preview!;
      expect(preview.status, TicketPreviewStatus.ready);
      expect(preview.art, art);
      expect(preview.bitmap!.height, 536);
      expect(preview.png, isNotEmpty);
      expect(h.fetcher.fetched, [art.artCropUrl]);
    });

    test('AC-2 - fetch error fails, retry recomposes', () async {
      h.fetcher.error = scryfallDown;
      await searchAndPreview('treasure');
      expect(cubit.state.preview!.status, TicketPreviewStatus.failed);

      h.fetcher.error = null;
      await cubit.retryPreview();

      expect(cubit.state.preview!.status, TicketPreviewStatus.ready);
    });

    test('AC-2 - quantity stays within 1..99, close clears', () async {
      await searchAndPreview('treasure');

      cubit.setPreviewQuantity(0);
      expect(cubit.state.preview!.quantity, 1);
      cubit.setPreviewQuantity(4);
      expect(cubit.state.preview!.quantity, 4);
      cubit.setPreviewQuantity(120);
      expect(cubit.state.preview!.quantity, 99);

      cubit.closePreview();
      expect(cubit.state.preview, isNull);
    });
  });

  group('FT-071 AC-3 — série', () {
    test('AC-3 - add closes the preview and clears the search', () async {
      final art = await searchAndPreview('treasure');
      cubit.setPreviewQuantity(4);

      cubit.addPreviewToSeries();

      expect(cubit.state.preview, isNull);
      expect(cubit.state.searchStatus, TokenSearchStatus.idle);
      expect(cubit.state.series.single.art, art);
      expect(cubit.state.series.single.quantity, 4);
      expect(cubit.state.series.single.bitmap.height, 536);
      expect(cubit.state.tokenCount, 1);
      expect(cubit.state.ticketCount, 4);
    });

    test('AC-3 - the same art adds up, another one is appended', () async {
      await searchAndPreview('treasure');
      cubit.setPreviewQuantity(2);
      cubit.addPreviewToSeries();
      await searchAndPreview('treasure');
      cubit.setPreviewQuantity(3);
      cubit.addPreviewToSeries();
      await searchAndPreview('goblin');
      cubit.addPreviewToSeries();

      expect(cubit.state.series.map((s) => (s.art.name, s.quantity)), [
        ('Treasure', 5),
        ('Goblin', 1),
      ]);
      expect(cubit.state.tokenCount, 2);
      expect(cubit.state.ticketCount, 6);
    });

    test('AC-3 - add is ignored while the ticket is not ready', () async {
      h.fetcher.error = scryfallDown;
      await searchAndPreview('treasure');

      cubit.addPreviewToSeries();

      expect(cubit.state.series, isEmpty);
      expect(cubit.state.preview, isNotNull);
    });

    test('AC-3 - quantities 1..99 and removal', () async {
      final art = await searchAndPreview('treasure');
      cubit.addPreviewToSeries();

      cubit.setSeriesQuantity(art.key, 0);
      expect(cubit.state.series.single.quantity, 1);
      cubit.setSeriesQuantity(art.key, 7);
      expect(cubit.state.ticketCount, 7);
      cubit.setSeriesQuantity(art.key, 500);
      expect(cubit.state.series.single.quantity, 99);

      cubit.removeFromSeries(art.key);
      expect(cubit.state.series, isEmpty);
      expect(cubit.state.ticketCount, 0);
    });

    test('AC-3 - token key separates faces and printings', () {
      TokenArt art(String name, String number) => TokenArt(
        name: name,
        typeLine: 't',
        set: 'tx',
        number: number,
        artCropUrl: Uri.parse('https://cards.scryfall.io/a.jpg'),
      );

      expect(art('Food', '9').key, 'tx-9-Food');
      expect(art('Food', '9').key, isNot(art('Clue', '9').key));
      expect(art('Food', '9').key, isNot(art('Food', '10').key));
    });
  });

  group('FT-071 AC-4 — bande', () {
    test('AC-4 - strip stacks each ticket by its quantity', () async {
      await searchAndPreview('treasure');
      cubit.setPreviewQuantity(2);
      cubit.addPreviewToSeries();
      await searchAndPreview('goblin');
      cubit.addPreviewToSeries();

      await cubit.openStrip();

      expect(cubit.state.stripOpen, isTrue);
      expect(cubit.state.stripPng, isNotNull);
      expect(h.composer.pngInputs.last.height, 3 * 536 + 2 * seriesGap);

      cubit.closeStrip();
      expect(cubit.state.stripOpen, isFalse);
    });

    test('AC-4 - empty series has no strip', () async {
      await cubit.openStrip();

      expect(cubit.state.stripOpen, isFalse);
    });
  });

  group('FT-071 — retour système', () {
    test(
      'back closes preview, then search, then reports nothing to close',
      () async {
        await searchAndPreview('treasure');

        expect(cubit.back(), isTrue);
        expect(cubit.state.preview, isNull);
        expect(cubit.state.isSearching, isTrue);

        expect(cubit.back(), isTrue);
        expect(cubit.state.isSearching, isFalse);

        expect(cubit.back(), isFalse);
      },
    );

    test('back closes the strip', () async {
      await searchAndPreview('treasure');
      cubit.addPreviewToSeries();
      await cubit.openStrip();

      expect(cubit.back(), isTrue);
      expect(cubit.state.stripOpen, isFalse);
    });
  });
}
