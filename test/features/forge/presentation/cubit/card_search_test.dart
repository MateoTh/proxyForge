import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/game/game_catalog.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/card_suggestion.dart';
import 'package:proxyforge/features/forge/domain/models/forge_failure.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';

import '../../../../support/card_search_fakes.dart';
import '../../../../support/forge_fakes.dart';
import '../../../../support/game_fakes.dart';
import '../../../../support/orchestrator_fakes.dart';

const wait = Duration(milliseconds: 250);

/// FT-140 : la recherche et l'ajout dans le Cubit (AC-6, AC-8 à AC-13).
void main() {
  late ForgeHarness h;
  late FakeCardSearch search;

  setUp(() {
    search = FakeCardSearch();
    h = ForgeHarness()..search = search;
  });

  void run(void Function(ForgeCubit c, FakeAsync async) body) =>
      fakeAsync((async) {
        final c = h.build();
        c.start();
        async.flushMicrotasks();
        body(c, async);
        c.close();
        async.flushMicrotasks();
      });

  List<String> shown(ForgeCubit c) => [
    for (final s in c.state.cardSearch.cards) s.name,
  ];

  group('AC-18 the large image', () {
    test('asked to a source that gives it apart', () async {
      final late = FakeLateCardSearch();
      final c = (h..search = late).build();
      addTearDown(c.close);
      await c.start();
      expect(await c.cardSearchImage(lightCards[1]), late.image);
      expect(late.imagesAsked, ['Lightning Helix']);
    });

    test('none from the other sources', () async {
      final c = h.build();
      addTearDown(c.close);
      await c.start();
      expect(await c.cardSearchImage(lightCards[1]), isNull);
    });
  });

  group('AC-13 pace', () {
    test('fast typing sends one question, for the last text', () {
      run((c, async) {
        c.searchCards('l');
        expect(c.state.cardSearch.open, isFalse);
        async.elapse(const Duration(milliseconds: 100));
        c.searchCards('li');
        expect(c.state.cardSearch.status, CardSearchStatus.loading);
        async.elapse(const Duration(milliseconds: 100));
        c.searchCards('lig');
        async.elapse(const Duration(milliseconds: 249));
        expect(search.asked, isEmpty);
        async.elapse(const Duration(milliseconds: 1));
        expect(search.asked, [('lig', CardLanguage.en)]);
        expect(shown(c), hasLength(5));
        expect(c.state.cardSearch.status, CardSearchStatus.ready);
      });
    });

    test('one question at a time; a late answer is ignored', () {
      run((c, async) {
        search
          ..manual = true
          ..cards = [...lightCards, suggestion('Sol Ring')];
        c.searchCards('lig');
        async.elapse(wait);
        c.searchCards('sol');
        async.elapse(wait);
        expect(search.inFlight, 1);
        expect(search.asked, hasLength(1));
        search.complete();
        async.flushMicrotasks();
        expect(c.state.cardSearch.status, CardSearchStatus.loading);
        expect(shown(c), isEmpty);
        expect(search.asked.last.$1, 'sol');
        search.complete();
        async.flushMicrotasks();
        expect(shown(c), ['Sol Ring']);
      });
    });

    test('previous results do not stay while searching', () {
      run((c, async) {
        c.searchCards('lig');
        async.elapse(wait);
        c.searchCards('ligh');
        expect(shown(c), isEmpty);
      });
    });
  });

  group('AC-4 the field', () {
    test('touching it prepares the source, nothing before', () {
      run((c, async) {
        expect(search.prepared, isEmpty);
        c.openCardSearch();
        expect(search.prepared, [CardLanguage.en]);
        expect(c.state.cardSearch.open, isFalse);
      });
    });

    test('closing keeps the text, touching it opens the list again', () {
      run((c, async) {
        c.searchCards('lig');
        async.elapse(wait);
        c.closeCardSearch();
        expect(c.state.cardSearch.open, isFalse);
        expect(c.state.cardSearch.query, 'lig');
        c.openCardSearch();
        expect(c.state.cardSearch.open, isTrue);
        expect(shown(c), hasLength(5));
        expect(search.asked, hasLength(1));
      });
    });

    test('a game without a search does nothing', () {
      h = ForgeHarness();
      run((c, async) {
        c
          ..openCardSearch()
          ..searchCards('light');
        async.elapse(wait);
        expect(c.state.cardSearch, const CardSearchState());
      });
    });
  });

  test('AC-6 the preferred language is asked', () {
    run((c, async) {
      c.setPreferredLanguage(CardLanguage.fr);
      c.searchCards('foud');
      async.elapse(wait);
      expect(search.asked, [('foud', CardLanguage.fr)]);
      c.addCard(c.state.cardSearch.cards.single);
      expect(c.state.input.text, '1 Lightning Bolt');
    });
  });

  test('a name the parser reads otherwise is not offered', () {
    run((c, async) {
      search.cards = const [
        CardSuggestion(name: 'Lightning [K]'),
        CardSuggestion(name: 'Lightning Bolt'),
      ];
      c.searchCards('lig');
      async.elapse(wait);
      expect(shown(c), ['Lightning Bolt']);
    });
  });

  group('AC-11 failure', () {
    test('then retry', () {
      run((c, async) {
        search.down = true;
        c.searchCards('lig');
        async.elapse(wait);
        expect(c.state.cardSearch.status, CardSearchStatus.failed);
        expect(c.state.phase, ForgePhase.idle);
        search.down = false;
        c.retryCardSearch();
        expect(c.state.cardSearch.status, CardSearchStatus.loading);
        async.flushMicrotasks();
        expect(shown(c), hasLength(5));
      });
    });

    test('nothing found', () {
      run((c, async) {
        c.searchCards('zzqx');
        async.elapse(wait);
        expect(c.state.cardSearch.status, CardSearchStatus.ready);
        expect(shown(c), isEmpty);
      });
    });
  });

  group('AC-8 to AC-10 adding', () {
    test('writes the line, empties the field and closes the list', () {
      run((c, async) {
        c.pasteText('1 Sol Ring\n');
        c.searchCards('lig');
        async.elapse(wait);
        c.addCard(lightCards[1]);
        expect(c.state.input.text, '1 Sol Ring\n1 Lightning Helix\n');
        expect(c.state.cardSearch, const CardSearchState());
        final added = c.state.cardAdded!;
        expect(
          (added.name, added.copies, added.added),
          ('Lightning Helix', 1, true),
        );
        expect(
          c.state.input.text!.substring(added.start, added.end),
          '1 Lightning Helix',
        );
      });
    });

    test('undo gives back the text of before, byte for byte', () {
      run((c, async) {
        const text = '4 Lightning Bolt (2ED) 162\r\n\r\n// Jetons\r\n';
        c.pasteText(text);
        c.addCard(lightCards[0]);
        expect(c.state.input.text, startsWith('5 Lightning Bolt'));
        expect(c.state.cardAdded!.copies, 5);
        c.undoCardAdded();
        expect(c.state.input, const PastedDecklist(text));
        expect(c.state.cardAdded, isNull);
      });
    });

    test('undo in an empty decklist empties it', () {
      run((c, async) {
        c.addCard(lightCards[0]);
        expect(c.state.hasDecklist, isTrue);
        c.undoCardAdded();
        expect(c.state.input, const NoDecklist());
      });
    });

    test('typing removes the message, and undo can no longer erase it', () {
      run((c, async) {
        c.addCard(lightCards[0]);
        c.pasteText('1 Lightning Bolt\n1 Opt');
        expect(c.state.cardAdded, isNull);
        c.undoCardAdded();
        expect(c.state.input.text, '1 Lightning Bolt\n1 Opt');
      });
    });

    test('a new card replaces the message; dismissing keeps the text', () {
      run((c, async) {
        c
          ..addCard(lightCards[0])
          ..addCard(lightCards[1]);
        expect(c.state.cardAdded!.name, 'Lightning Helix');
        c.undoCardAdded();
        expect(c.state.input.text, '1 Lightning Bolt');
        c.addCard(lightCards[1]);
        c.dismissCardAdded();
        expect(c.state.cardAdded, isNull);
        expect(c.state.input.text, '1 Lightning Bolt\n1 Lightning Helix');
      });
    });

    test('a file keeps its name', () {
      run((c, async) {
        c.loadFile(name: 'deck.txt', text: '1 Opt');
        c.addCard(lightCards[1]);
        expect(
          c.state.input,
          const FileDecklist(
            name: 'deck.txt',
            text: '1 Opt\n1 Lightning Helix',
          ),
        );
      });
    });

    test('an error closes, like typing', () {
      run((c, async) {
        c.emit(
          c.state.copyWith(
            phase: ForgePhase.failed,
            failure: const NoCardRecognized(lineCount: 1),
          ),
        );
        c.addCard(lightCards[1]);
        expect(c.state.phase, ForgePhase.idle);
        expect(c.state.failure, isNull);
      });
    });

    test('nothing is added while forging', () {
      run((c, async) {
        c.emit(c.state.copyWith(phase: ForgePhase.running));
        c.addCard(lightCards[1]);
        expect(c.state.input, const NoDecklist());
      });
    });
  });

  test('changing game empties the search and the message', () {
    final games = GameCatalog({
      GameId.magic: () => h.magic,
      GameId.pokemon: () => fakeGame(resolver: FakeResolver()),
    });
    fakeAsync((async) {
      final c = h.build(games: games);
      c.start();
      async.flushMicrotasks();
      c.addCard(lightCards[0]);
      c.searchCards('lig');
      c.selectGame(GameId.pokemon);
      expect(c.state.cardSearch, const CardSearchState());
      expect(c.state.cardAdded, isNull);
      async.elapse(wait);
      expect(search.asked, isEmpty);
      c.close();
      async.flushMicrotasks();
    });
  });
}
